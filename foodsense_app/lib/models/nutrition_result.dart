import 'package:cloud_firestore/cloud_firestore.dart';

/// Matches the JSON returned by both  POST /predict  and  POST /voice:
/// {"food":"biryani","calories":450,"protein":18,"carbs":60,"fat":14}
///
/// [fibre] is optional — the backend may or may not include it.
/// [source] is added client-side: 'scan' | 'voice'.
class NutritionResult {
  final String food;
  final int calories;
  final int protein;
  final int carbs;
  final int fat;
  final int fibre;
  final String source; // 'scan' | 'voice'
  final String per; // "100g", "200g", or "1 serving"
  final DateTime loggedAt;

  NutritionResult({
    required this.food,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.fibre = 0,
    required this.source,
    this.per = '100g',
    DateTime? loggedAt,
  }) : loggedAt = loggedAt ?? DateTime.now();

  // ── JSON from Flask API ────────────────────────────────────────────────────

  /// Parse the raw JSON body returned by the Flask backend.
  factory NutritionResult.fromApi(
      Map<String, dynamic> json, {required String source}) {
    return NutritionResult(
      food:     (json['food']     as String? ?? 'Unknown food').trim(),
      calories: (json['calories'] as num).toInt(),
      protein:  (json['protein']  as num).toInt(),
      carbs:    (json['carbs']    as num).toInt(),
      fat:      (json['fat']      as num).toInt(),
      fibre:    (json['fibre']    as num? ?? 0).toInt(),
      source:   source,
      per:      (json['per']      as String? ?? '100g').trim(),
    );
  }

  // ── Firestore ──────────────────────────────────────────────────────────────

  Map<String, dynamic> toFirestore() => {
    'food':      food,
    'calories':  calories,
    'protein':   protein,
    'carbs':     carbs,
    'fat':       fat,
    'fibre':     fibre,
    'source':    source,
    'per':       per,
    'loggedAt':  Timestamp.fromDate(loggedAt),
  };

  factory NutritionResult.fromFirestore(Map<String, dynamic> data) {
    return NutritionResult(
      food:      data['food']     as String? ?? '',
      calories:  (data['calories'] as num? ?? 0).toInt(),
      protein:   (data['protein']  as num? ?? 0).toInt(),
      carbs:     (data['carbs']    as num? ?? 0).toInt(),
      fat:       (data['fat']      as num? ?? 0).toInt(),
      fibre:     (data['fibre']    as num? ?? 0).toInt(),
      source:    data['source']   as String? ?? 'scan',
      per:       data['per']      as String? ?? '100g',
      loggedAt:  (data['loggedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  /// Scale a per-100g result to a different gram serving size.
  /// Only applies when current [per] is "100g" (scan results).
  NutritionResult scaledToGrams(int grams) {
    if (per != '100g') return this;
    final g = grams == 200 ? 200 : 100;
    final factor = g / 100.0;
    int sc(int v) => (v * factor).round();
    return NutritionResult(
      food: food,
      calories: sc(calories),
      protein: sc(protein),
      carbs: sc(carbs),
      fat: sc(fat),
      fibre: sc(fibre),
      source: source,
      per: '${g}g',
      loggedAt: loggedAt,
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  /// Macro total for percentage calculations.
  int get macroTotal => protein + carbs + fat + fibre;

  int get proteinPct => macroTotal == 0 ? 0 : ((protein / macroTotal) * 100).round();
  int get carbsPct   => macroTotal == 0 ? 0 : ((carbs   / macroTotal) * 100).round();
  int get fatPct     => macroTotal == 0 ? 0 : ((fat     / macroTotal) * 100).round();
  int get fibrePct   => macroTotal == 0 ? 0 : ((fibre   / macroTotal) * 100).round();

  /// Capitalises the food name for display.
  String get displayName {
    if (food.isEmpty) return 'Unknown food';
    return food[0].toUpperCase() + food.substring(1);
  }

  /// TTS string read aloud after logging.
  String get ttsString =>
      'Your meal, ${displayName}, contains approximately $calories calories, '
          '$protein grams of protein, $carbs grams of carbohydrates, '
          'and $fat grams of fat.';

  @override
  String toString() =>
      'NutritionResult(food: $food, cal: $calories, p: ${protein}g, '
          'c: ${carbs}g, f: ${fat}g)';
}