/// Legacy Meal model kept for the MealHistory and Profile screens
/// that still render sample/historical data.
///
/// For real logged meals, use [NutritionResult] from nutrition_result.dart.
class Meal {
  final int    id;
  final String emoji;
  final String name;
  final String time;
  final int    calories;
  final int    protein;
  final int    carbs;
  final int    fat;

  const Meal({
    required this.id,
    required this.emoji,
    required this.name,
    required this.time,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });
}

class DayGroup {
  final String     date;
  final int        total;
  final List<Meal> meals;

  const DayGroup({
    required this.date,
    required this.total,
    required this.meals,
  });
}

// ── Sample / demo data (used only in MealHistory for week/month display) ──────

const sampleTodayMeals = <Meal>[
  Meal(id: 1, emoji: '🥣', name: 'Oats with Banana',       time: '8:30 AM · Breakfast', calories: 340, protein: 12, carbs: 56, fat: 8),
  Meal(id: 2, emoji: '🥗', name: 'Chicken Caesar Salad',   time: '1:00 PM · Lunch',     calories: 480, protein: 38, carbs: 22, fat: 24),
  Meal(id: 3, emoji: '☕', name: 'Masala Chai + Biscuits', time: '4:15 PM · Snack',     calories: 180, protein: 4,  carbs: 28, fat: 6),
  Meal(id: 4, emoji: '🍗', name: 'Grilled Chicken + Rice', time: '7:30 PM · Dinner',    calories: 240, protein: 28, carbs: 30, fat: 4),
];

const sampleWeekGroups = <DayGroup>[
  DayGroup(date: 'Wednesday, Mar 18', total: 1920, meals: [
    Meal(id: 5,  emoji: '🍳', name: 'Scrambled Eggs + Toast',    time: '9:00 AM', calories: 390, protein: 22, carbs: 34, fat: 18),
    Meal(id: 6,  emoji: '🍱', name: 'Chicken Biryani',            time: '1:30 PM', calories: 486, protein: 22, carbs: 58, fat: 16),
    Meal(id: 7,  emoji: '🍌', name: 'Banana + Peanut Butter',     time: '4:00 PM', calories: 260, protein: 8,  carbs: 30, fat: 12),
    Meal(id: 8,  emoji: '🥘', name: 'Dal Makhani + Roti',         time: '8:00 PM', calories: 480, protein: 18, carbs: 65, fat: 16),
  ]),
  DayGroup(date: 'Tuesday, Mar 17', total: 1850, meals: [
    Meal(id: 9,  emoji: '🥤', name: 'Protein Smoothie',           time: '8:00 AM', calories: 320, protein: 30, carbs: 38, fat: 6),
    Meal(id: 10, emoji: '🥗', name: 'Greek Salad + Feta',         time: '1:00 PM', calories: 310, protein: 14, carbs: 22, fat: 18),
    Meal(id: 11, emoji: '🍕', name: 'Margherita Pizza (2 slices)', time: '7:30 PM', calories: 580, protein: 22, carbs: 72, fat: 22),
  ]),
];