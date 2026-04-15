import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'prefs_service.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  final _rand = Random();

  static const int _mealBreakfastId = 1001;
  static const int _mealLunchId = 1002;
  static const int _mealDinnerId = 1003;
  static const int _brandBaseId = 2000; // + day offset

  Future<void> init() async {
    tz.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: iosInit,
      macOS: iosInit,
    );

    await _plugin.initialize(initSettings);

    // Android 13+ permission.
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();

    // iOS permission.
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    await ios?.requestPermissions(alert: true, badge: true, sound: true);

    if (kDebugMode) {
      debugPrint('[notifications] initialized');
    }
  }

  Future<void> rescheduleAll() async {
    await cancelAll();
    await scheduleMealReminders();
    await scheduleRandomBrandNotifications(daysAhead: 7);
  }

  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  Future<void> scheduleMealReminders() async {
    if (!PrefsService.mealRemindersEnabled) return;

    await _scheduleDaily(
      id: _mealBreakfastId,
      minutesSinceMidnight: PrefsService.breakfastTimeMin,
      title: 'Breakfast time',
      body: 'Log your breakfast in FoodSense.',
    );
    await _scheduleDaily(
      id: _mealLunchId,
      minutesSinceMidnight: PrefsService.lunchTimeMin,
      title: 'Lunch time',
      body: 'Log your lunch in FoodSense.',
    );
    await _scheduleDaily(
      id: _mealDinnerId,
      minutesSinceMidnight: PrefsService.dinnerTimeMin,
      title: 'Dinner time',
      body: 'Log your dinner in FoodSense.',
    );
  }

  Future<void> scheduleRandomBrandNotifications({int daysAhead = 7}) async {
    if (!PrefsService.brandNotificationsEnabled) return;

    final offers = <Map<String, String>>[
      {
        'title': 'Today’s pick: Protein boost',
        'body': 'Try adding a bowl of dal or eggs to hit your protein goal.',
      },
      {
        'title': 'Hydration check',
        'body': 'A glass of water now can help appetite control later.',
      },
      {
        'title': 'Smart snack idea',
        'body': 'Fruit + yogurt is a quick, balanced snack.',
      },
      {
        'title': 'FoodSense tip',
        'body': 'Scan your meal before you eat for faster logging.',
      },
    ];

    // Schedule one “brand” notification per day at a random time window.
    // (Local-only; good enough for development.)
    final now = tz.TZDateTime.now(tz.local);
    for (var i = 0; i < daysAhead; i++) {
      final day = tz.TZDateTime(tz.local, now.year, now.month, now.day)
          .add(Duration(days: i));

      // Random time between 10:00 and 20:00
      final hour = 10 + _rand.nextInt(11); // 10..20
      final minute = _rand.nextInt(60);
      final when = tz.TZDateTime(tz.local, day.year, day.month, day.day, hour, minute);

      // If it accidentally lands in the past (day=0), push it forward.
      final scheduled = when.isBefore(now) ? when.add(const Duration(hours: 2)) : when;

      final offer = offers[_rand.nextInt(offers.length)];
      await _zonedSchedule(
        id: _brandBaseId + i,
        when: scheduled,
        title: offer['title']!,
        body: offer['body']!,
      );
    }
  }

  Future<void> _scheduleDaily({
    required int id,
    required int minutesSinceMidnight,
    required String title,
    required String body,
  }) async {
    final hour = minutesSinceMidnight ~/ 60;
    final minute = minutesSinceMidnight % 60;

    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (when.isBefore(now)) {
      when = when.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'foodsense_meal_reminders',
          'Meal reminders',
          channelDescription: 'Breakfast/lunch/dinner reminder notifications',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // repeat daily
    );
  }

  Future<void> _zonedSchedule({
    required int id,
    required tz.TZDateTime when,
    required String title,
    required String body,
  }) async {
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      when,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'foodsense_brand',
          'FoodSense notifications',
          channelDescription: 'Random brand/tip notifications',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }
}

