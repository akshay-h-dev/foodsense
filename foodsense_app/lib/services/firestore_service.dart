import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../constants.dart';
import '../models/nutrition_result.dart';

class FirestoreService {
  FirestoreService._();
  static final FirestoreService instance = FirestoreService._();

  final _db   = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  // ── USER ─────────────────────────────────────────────────────────────

  String get _uid {
    final user = _auth.currentUser;
    if (user == null) throw StateError('No signed-in user.');
    return user.uid;
  }

  DocumentReference get _userDoc =>
      _db.collection(AppConstants.kUsersCollection).doc(_uid);

  CollectionReference get _mealsCol =>
      _userDoc.collection(AppConstants.kMealsCollection);

  CollectionReference get _notifCol =>
      _userDoc.collection('notifications'); // 🔔 NEW

  // ─────────────────────────────────────────────────────────────────────
  // 🟢 MEALS
  // ─────────────────────────────────────────────────────────────────────

  Future<String> logMeal(NutritionResult result) async {
    final doc = await _mealsCol.add(result.toFirestore());
    return doc.id;
  }

  Future<List<NutritionResult>> getMealsForDay([DateTime? date]) async {
    final day = date ?? DateTime.now();
    final start = DateTime(day.year, day.month, day.day);
    final end   = start.add(const Duration(days: 1));

    final snapshot = await _mealsCol
        .where('loggedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('loggedAt', isLessThan: Timestamp.fromDate(end))
        .get();

    final meals = snapshot.docs
        .map((d) => NutritionResult.fromFirestore(d.data() as Map<String, dynamic>))
        .toList();

    meals.sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
    return meals;
  }

  Stream<List<NutritionResult>> streamTodayMeals() {
    final now      = DateTime.now();
    final dayStart = DateTime(now.year, now.month, now.day);
    final dayEnd   = dayStart.add(const Duration(days: 1));

    return _mealsCol
        .where('loggedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(dayStart))
        .where('loggedAt', isLessThan: Timestamp.fromDate(dayEnd))
        .snapshots()
        .map((snap) {
          final meals = snap.docs
              .map((d) => NutritionResult.fromFirestore(d.data() as Map<String, dynamic>))
              .toList();

          meals.sort((a, b) => a.loggedAt.compareTo(b.loggedAt));
          return meals;
        });
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🟣 PROFILE
  // ─────────────────────────────────────────────────────────────────────

  Future<void> saveProfile(UserProfile profile) async {
    await _userDoc.set(profile.toMap(), SetOptions(merge: true));
  }

  Future<UserProfile?> getProfile() async {
    final snap = await _userDoc.get();
    if (!snap.exists) return null;
    return UserProfile.fromMap(snap.data() as Map<String, dynamic>);
  }

  Stream<UserProfile?> streamProfile() {
    return _userDoc.snapshots().map((snap) {
      if (!snap.exists) return null;
      return UserProfile.fromMap(snap.data() as Map<String, dynamic>);
    });
  }

  // ─────────────────────────────────────────────────────────────────────
  // ⭐ POINTS SYSTEM (NEW)
  // ─────────────────────────────────────────────────────────────────────

  Future<int> getPoints() async {
    final doc = await _userDoc.get();
    return (doc.data() as Map<String, dynamic>?)?['points'] ?? 0;
  }

  Stream<int> streamPoints() {
    return _userDoc.snapshots().map((doc) {
      return (doc.data() as Map<String, dynamic>?)?['points'] ?? 0;
    });
  }

  Future<void> addPoints(int value) async {
    await _userDoc.set({
      'points': FieldValue.increment(value),
    }, SetOptions(merge: true));
  }

  Future<void> deductPoints(int value) async {
    await _userDoc.set({
      'points': FieldValue.increment(-value),
    }, SetOptions(merge: true));
  }

  // ─────────────────────────────────────────────────────────────────────
  // 🔔 NOTIFICATIONS SYSTEM (NEW)
  // ─────────────────────────────────────────────────────────────────────

  Future<void> addNotification(String title, String body) async {
    await _notifCol.add({
      'title': title,
      'body': body,
      'time': FieldValue.serverTimestamp(),
      'read': false,
    });
  }

  Stream<bool> hasUnreadNotifications() {
    return _notifCol
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.isNotEmpty);
  }

  Future<void> markAllNotificationsRead() async {
    final snap = await _notifCol.get();
    for (var doc in snap.docs) {
      await doc.reference.update({'read': true});
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 👤 USER PROFILE MODEL (UNCHANGED)
// ─────────────────────────────────────────────────────────────────────────────

class UserProfile {
  final String name;
  final int age;
  final double weightKg;
  final double heightCm;
  final String goal;
  final String activity;
  final int calorieTarget;

  const UserProfile({
    required this.name,
    required this.age,
    required this.weightKg,
    required this.heightCm,
    required this.goal,
    required this.activity,
    required this.calorieTarget,
  });

  static int calculateTarget({
    required double weightKg,
    required double heightCm,
    required int age,
    required String goal,
    required String activity,
  }) {
    final bmr = (10 * weightKg) + (6.25 * heightCm) - (5 * age) + 5;

    final actMult = switch (activity) {
      'active'    => 1.55,
      'moderate'  => 1.375,
      _           => 1.2,
    };

    final tdee = bmr * actMult;

    final adjusted = switch (goal) {
      'lose' => tdee - 500,
      'gain' => tdee + 300,
      _      => tdee,
    };

    return adjusted.round().clamp(1200, 4000);
  }

  Map<String, dynamic> toMap() => {
    'name':          name,
    'age':           age,
    'weightKg':      weightKg,
    'heightCm':      heightCm,
    'goal':          goal,
    'activity':      activity,
    'calorieTarget': calorieTarget,
  };

  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(
    name:          m['name']          as String? ?? '',
    age:           (m['age']          as num? ?? 25).toInt(),
    weightKg:      (m['weightKg']     as num? ?? 70).toDouble(),
    heightCm:      (m['heightCm']     as num? ?? 170).toDouble(),
    goal:          m['goal']          as String? ?? 'maintain',
    activity:      m['activity']      as String? ?? 'moderate',
    calorieTarget: (m['calorieTarget'] as num? ?? 2000).toInt(),
  );
}