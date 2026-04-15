import 'package:shared_preferences/shared_preferences.dart';

class PrefsService {
  static late SharedPreferences _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ── Calorie target ─────────────────────────────────────────────────────────
  static int get calorieTarget => _prefs.getInt('calorie_target') ?? 2000;
  static Future<void> setCalorieTarget(int v) => _prefs.setInt('calorie_target', v);

  // ── User name ──────────────────────────────────────────────────────────────
  static String get userName => _prefs.getString('user_name') ?? '';
  static Future<void> setUserName(String v) => _prefs.setString('user_name', v);

  // ── Onboarding seen ────────────────────────────────────────────────────────
  static bool get onboardingSeen => _prefs.getBool('onboarding_seen') ?? false;
  static Future<void> setOnboardingSeen() => _prefs.setBool('onboarding_seen', true);

  // ── Notifications ──────────────────────────────────────────────────────────
  // Store times as "minutes since midnight" to keep it timezone-agnostic.

  static bool get mealRemindersEnabled =>
      _prefs.getBool('meal_reminders_enabled') ?? true;
  static Future<void> setMealRemindersEnabled(bool v) =>
      _prefs.setBool('meal_reminders_enabled', v);

  static int get breakfastTimeMin => _prefs.getInt('breakfast_time_min') ?? (8 * 60 + 30); // 08:30
  static int get lunchTimeMin => _prefs.getInt('lunch_time_min') ?? (13 * 60); // 13:00
  static int get dinnerTimeMin => _prefs.getInt('dinner_time_min') ?? (20 * 60); // 20:00

  static Future<void> setBreakfastTimeMin(int v) => _prefs.setInt('breakfast_time_min', v);
  static Future<void> setLunchTimeMin(int v) => _prefs.setInt('lunch_time_min', v);
  static Future<void> setDinnerTimeMin(int v) => _prefs.setInt('dinner_time_min', v);

  static bool get brandNotificationsEnabled =>
      _prefs.getBool('brand_notifications_enabled') ?? true;
  static Future<void> setBrandNotificationsEnabled(bool v) =>
      _prefs.setBool('brand_notifications_enabled', v);
}