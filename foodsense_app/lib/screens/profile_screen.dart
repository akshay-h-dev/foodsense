import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../navigation.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../services/prefs_service.dart';
import '../theme/app_theme.dart';
import '../widgets/bottom_nav.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {

  Future<void> _signOut() async {
    await AuthService.instance.signOut();
    goToOnboarding();
  }

  Future<void> _editCalorieTarget(UserProfile currentProfile) async {
    final ctrl = TextEditingController(text: currentProfile.calorieTarget.toString());
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _CalorieTargetSheet(
        controller: ctrl,
        currentProfile: currentProfile,
      ),
    );
  }

  Future<void> _editMealReminders() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => const _MealReminderSheet(),
    );
  }

  static String _fmtMin(int m) {
    final h = (m ~/ 60).toString().padLeft(2, '0');
    final mm = (m % 60).toString().padLeft(2, '0');
    return '$h:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<UserProfile?>(
                stream: FirestoreService.instance.streamProfile(),
                builder: (context, profileSnap) {
                  final profile = profileSnap.data;

                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),

                        // Header
                        const Row(children: [
                          Expanded(
                            child: Text('Profile',
                                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textDark)),
                          ),
                        ]),
                        const SizedBox(height: 16),

                        // Profile card
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.primary, AppColors.primaryDark],
                              begin: Alignment.topLeft, end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                            boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.35), blurRadius: 32)],
                          ),
                          child: Row(children: [
                            _Avatar(user: user, profile: profile),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(
                                  profile?.name.isNotEmpty == true ? profile!.name : user?.displayName ?? 'User',
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
                                ),
                                const SizedBox(height: 2),
                                Text(user?.email ?? '',
                                    style: const TextStyle(fontSize: 13, color: Colors.white70)),
                                if (profile != null) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    height: 24,
                                    padding: const EdgeInsets.symmetric(horizontal: 10),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(100),
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${_goalLabel(profile.goal)} · ${_activityLabel(profile.activity)}',
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ],
                              ]),
                            ),
                          ]),
                        ),
                        const SizedBox(height: 16),

                        // Stats
                        _StatsRow(profile: profile),
                        const SizedBox(height: 16),

                        // Body metrics
                        if (profile != null) ...[
                          _BodyMetricsCard(profile: profile),
                          const SizedBox(height: 16),
                        ],

                        // Calorie Target menu item
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppColors.borderLight),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 16)],
                          ),
                          child: GestureDetector(
                            onTap: profile != null ? () => _editCalorieTarget(profile) : null,
                            child: Container(
                              height: 56,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              child: Row(children: [
                                Container(
                                  width: 36, height: 36,
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryLight,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(Icons.local_fire_department_rounded,
                                      size: 18, color: AppColors.primary),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Text('Calorie Target',
                                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textDark)),
                                ),
                                if (profile != null)
                                  Text('${profile.calorieTarget} kcal',
                                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.primary)),
                                const SizedBox(width: 6),
                                const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFFD1D5DB)),
                              ]),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Meal reminders
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: AppColors.borderLight),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 16)],
                          ),
                          child: GestureDetector(
                            onTap: _editMealReminders,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36, height: 36,
                                    decoration: BoxDecoration(
                                      color: AppColors.blueBg,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(Icons.alarm_rounded,
                                        size: 18, color: AppColors.blue),
                                  ),
                                  const SizedBox(width: 12),
                                  const Expanded(
                                    child: Text('Meal Reminders',
                                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textDark)),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        PrefsService.mealRemindersEnabled ? 'On' : 'Off',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: PrefsService.mealRemindersEnabled ? AppColors.primary : AppColors.textLight,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${_fmtMin(PrefsService.breakfastTimeMin)} · ${_fmtMin(PrefsService.lunchTimeMin)} · ${_fmtMin(PrefsService.dinnerTimeMin)}',
                                        style: const TextStyle(fontSize: 11, color: AppColors.textLight, fontWeight: FontWeight.w500),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.chevron_right_rounded, size: 18, color: Color(0xFFD1D5DB)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Sign out
                        GestureDetector(
                          onTap: _signOut,
                          child: Container(
                            height: 52, width: double.infinity,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF5F3),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFFECDC7), width: 1.5),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.logout_rounded, size: 18, color: AppColors.orange),
                                SizedBox(width: 8),
                                Text('Sign Out', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.orange)),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                      ],
                    ),
                  );
                },
              ),
            ),
            const BottomNav(currentIndex: 3),
          ],
        ),
      ),
    );
  }

  static String _goalLabel(String goal) => switch (goal) {
    'lose' => 'Lose Weight', 'gain' => 'Gain Muscle', _ => 'Maintain Weight',
  };

  static String _activityLabel(String a) => switch (a) {
    'active' => 'Active', 'moderate' => 'Moderate', _ => 'Sedentary',
  };
}

// ── Calorie Target bottom sheet ───────────────────────────────────────────────

class _CalorieTargetSheet extends StatefulWidget {
  final TextEditingController controller;
  final UserProfile            currentProfile;
  const _CalorieTargetSheet({required this.controller, required this.currentProfile});

  @override
  State<_CalorieTargetSheet> createState() => _CalorieTargetSheetState();
}

class _CalorieTargetSheetState extends State<_CalorieTargetSheet> {
  bool    _saving = false;
  String? _error;

  static const _presets = [1500, 1800, 2000, 2200, 2500];

  Future<void> _save() async {
    final raw = int.tryParse(widget.controller.text.trim());
    if (raw == null || raw < 800 || raw > 6000) {
      setState(() => _error = 'Enter a value between 800 and 6000 kcal.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      final updated = UserProfile(
        name:          widget.currentProfile.name,
        age:           widget.currentProfile.age,
        weightKg:      widget.currentProfile.weightKg,
        heightCm:      widget.currentProfile.heightCm,
        goal:          widget.currentProfile.goal,
        activity:      widget.currentProfile.activity,
        calorieTarget: raw,
      );
      await FirestoreService.instance.saveProfile(updated);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() { _saving = false; _error = 'Failed to save. Check your connection.'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottom),
      child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(child: Container(width: 40, height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 20),

          // Title
          const Text('Edit Calorie Target',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textDark)),
          const SizedBox(height: 4),
          const Text('Set your daily calorie goal. Updates your dashboard instantly.',
              style: TextStyle(fontSize: 13, color: AppColors.textMid, height: 1.5)),
          const SizedBox(height: 20),

          // Input
          Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border, width: 1.5),
            ),
            child: Row(children: [
              const SizedBox(width: 16),
              const Icon(Icons.local_fire_department_rounded, color: AppColors.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: widget.controller,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textDark),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '2000',
                    hintStyle: TextStyle(color: AppColors.textLight),
                    contentPadding: EdgeInsets.symmetric(vertical: 16),
                  ),
                  onChanged: (_) => setState(() => _error = null),
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(right: 16),
                child: Text('kcal', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textMid)),
              ),
            ]),
          ),
          const SizedBox(height: 12),

          // Preset chips
          Wrap(
            spacing: 8, runSpacing: 8,
            children: _presets.map((v) {
              final selected = widget.controller.text == v.toString();
              return GestureDetector(
                onTap: () { widget.controller.text = v.toString(); setState(() => _error = null); },
                child: Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color:  selected ? AppColors.primaryLight : AppColors.surfaceAlt,
                    borderRadius: BorderRadius.circular(100),
                    border: Border.all(color: selected ? AppColors.primary : AppColors.border),
                  ),
                  child: Center(child: Text('$v',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                          color: selected ? AppColors.primary : AppColors.textMid))),
                ),
              );
            }).toList(),
          ),

          // Error
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFECACA), width: 1.5),
              ),
              child: Text(_error!, style: const TextStyle(fontSize: 13, color: Color(0xFFDC2626))),
            ),
          ],
          const SizedBox(height: 20),

          // Buttons
          Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(color: AppColors.surfaceAlt, borderRadius: BorderRadius.circular(16)),
                  child: const Center(child: Text('Cancel',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textMid))),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: _saving ? null : _save,
                child: Container(
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                      begin: Alignment.topLeft, end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.35), blurRadius: 12)],
                  ),
                  child: Center(
                    child: _saving
                        ? const SizedBox(width: 22, height: 22,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                        : const Text('Save',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white)),
                  ),
                ),
              ),
            ),
          ]),
        ],
      ),
      ),
    );
  }
}

// ── Avatar ────────────────────────────────────────────────────────────────────
class _Avatar extends StatelessWidget {
  final User? user; final UserProfile? profile;
  const _Avatar({required this.user, required this.profile});

  @override
  Widget build(BuildContext context) {
    final url = user?.photoURL;
    if (url != null && url.isNotEmpty) {
      return CircleAvatar(radius: 32, backgroundImage: NetworkImage(url),
          backgroundColor: Colors.white.withOpacity(0.2));
    }
    final name = profile?.name.isNotEmpty == true ? profile!.name : user?.displayName ?? 'U';
    final initials = name.trim().split(' ').take(2).map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').join();
    return Container(
      width: 64, height: 64,
      decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
      child: Center(child: Text(initials,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white))),
    );
  }
}

// ── Stats row ─────────────────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final UserProfile? profile;
  const _StatsRow({required this.profile});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([FirestoreService.instance.getMealsForDay()]),
      builder: (context, snap) {
        final todayCount = (snap.data?[0] as List?)?.length ?? 0;
        final target     = profile?.calorieTarget ?? 2000;
        final stats = [
          _Stat('Meals Logged', '$todayCount', 'today', '🍽️', AppColors.primary, AppColors.primaryLight),
          _Stat('Daily Target', '$target',     'kcal',  '🎯', AppColors.blue,    AppColors.blueBg),
        ];
        return Row(
          children: stats.asMap().entries.map((e) {
            final i = e.key; final s = e.value;
            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: i < stats.length - 1 ? 10 : 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: s.bg, borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: s.color.withOpacity(0.13)),
                  ),
                  child: Column(children: [
                    Text(s.icon, style: const TextStyle(fontSize: 22)),
                    const SizedBox(height: 4),
                    RichText(text: TextSpan(
                      text: s.value,
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: s.color),
                      children: [TextSpan(text: s.unit, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: s.color))],
                    )),
                    const SizedBox(height: 2),
                    Text(s.label, style: const TextStyle(fontSize: 11, color: AppColors.textLight, fontWeight: FontWeight.w500)),
                  ]),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}

class _Stat {
  final String label, value, unit, icon; final Color color, bg;
  const _Stat(this.label, this.value, this.unit, this.icon, this.color, this.bg);
}

// ── Body metrics ──────────────────────────────────────────────────────────────
class _BodyMetricsCard extends StatelessWidget {
  final UserProfile profile;
  const _BodyMetricsCard({required this.profile});

  double get _bmi { final hM = profile.heightCm / 100; return profile.weightKg / (hM * hM); }

  @override
  Widget build(BuildContext context) {
    final metrics = [
      ('Age',    '${profile.age} years'),
      ('Weight', '${profile.weightKg.toStringAsFixed(1)} kg'),
      ('Height', '${profile.heightCm.toStringAsFixed(0)} cm'),
      ('BMI',    _bmi.toStringAsFixed(1)),
    ];
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.surface, borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 16)],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Body Metrics',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textDark)),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2, shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 2.4,
          children: metrics.map((m) {
            final (label, value) = m;
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(14)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textLight, fontWeight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark)),
              ]),
            );
          }).toList(),
        ),
      ]),
    );
  }
}

// ── Meal reminder bottom sheet ────────────────────────────────────────────────

class _MealReminderSheet extends StatefulWidget {
  const _MealReminderSheet();

  @override
  State<_MealReminderSheet> createState() => _MealReminderSheetState();
}

class _MealReminderSheetState extends State<_MealReminderSheet> {
  bool _enabled = PrefsService.mealRemindersEnabled;
  int _breakfast = PrefsService.breakfastTimeMin;
  int _lunch = PrefsService.lunchTimeMin;
  int _dinner = PrefsService.dinnerTimeMin;

  static String _fmt(int m) {
    final h = (m ~/ 60).toString().padLeft(2, '0');
    final mm = (m % 60).toString().padLeft(2, '0');
    return '$h:$mm';
  }

  Future<void> _pickTime(String label, int current, ValueChanged<int> onPicked) async {
    final initial = TimeOfDay(hour: current ~/ 60, minute: current % 60);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    onPicked(picked.hour * 60 + picked.minute);
  }

  Future<void> _save() async {
    await PrefsService.setMealRemindersEnabled(_enabled);
    await PrefsService.setBreakfastTimeMin(_breakfast);
    await PrefsService.setLunchTimeMin(_lunch);
    await PrefsService.setDinnerTimeMin(_dinner);
    await NotificationService.instance.rescheduleAll();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Meal Reminders',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textDark),
            ),
            const SizedBox(height: 4),
            const Text(
              'Set breakfast, lunch, and dinner reminder times.',
              style: TextStyle(fontSize: 13, color: AppColors.textMid, height: 1.5),
            ),
            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border, width: 1.5),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Enable reminders',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                    ),
                  ),
                  Switch(
                    value: _enabled,
                    activeColor: AppColors.primary,
                    onChanged: (v) => setState(() => _enabled = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            _TimeRow(
              label: 'Breakfast',
              value: _fmt(_breakfast),
              onTap: _enabled
                  ? () => _pickTime('Breakfast', _breakfast, (m) => setState(() => _breakfast = m))
                  : null,
            ),
            const SizedBox(height: 10),
            _TimeRow(
              label: 'Lunch',
              value: _fmt(_lunch),
              onTap: _enabled
                  ? () => _pickTime('Lunch', _lunch, (m) => setState(() => _lunch = m))
                  : null,
            ),
            const SizedBox(height: 10),
            _TimeRow(
              label: 'Dinner',
              value: _fmt(_dinner),
              onTap: _enabled
                  ? () => _pickTime('Dinner', _dinner, (m) => setState(() => _dinner = m))
                  : null,
            ),

            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Center(
                        child: Text(
                          'Cancel',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textMid),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: _save,
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryDark],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.35), blurRadius: 12)],
                      ),
                      child: const Center(
                        child: Text(
                          'Save',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _TimeRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback? onTap;
  const _TimeRow({required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.55 : 1.0,
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textDark),
                ),
              ),
              Text(
                value,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.access_time_rounded, size: 18, color: Color(0xFF9CA3AF)),
            ],
          ),
        ),
      ),
    );
  }
}