import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Offline-first local notification scheduler for workouts, meals, and hydration.
class NotificationService {
  NotificationService();

  static const int workoutBaseId = 1000;
  static const int mealBreakfastId = 2001;
  static const int mealLunchId = 2002;
  static const int mealDinnerId = 2003;
  static const int hydrationBaseId = 3000;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    _initialized = true;

    tz_data.initializeTimeZones();
    try {
      final localZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(localZone));
    } catch (error) {
      debugPrint('Timezone lookup fallback to UTC: $error');
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    try {
      await _plugin.initialize(initSettings);
    } catch (error) {
      debugPrint('Notification initialization failed: $error');
    }
  }

  Future<bool> requestPermissions() async {
    if (kIsWeb) return false;
    await initialize();

    try {
      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final iosImpl = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();

      final androidGranted =
          await androidImpl?.requestNotificationsPermission() ?? true;
      await androidImpl?.requestExactAlarmsPermission();
      final iosGranted = await iosImpl?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          true;

      return androidGranted && iosGranted;
    } catch (error) {
      debugPrint('Notification permission request failed: $error');
      return false;
    }
  }

  Future<void> showTestNotification() async {
    if (kIsWeb) return;
    await initialize();
    try {
      await _plugin.show(
        9999,
        'InShape AI Ready',
        'Smart workout, nutrition, and hydration reminders are active.',
        _details(
          channelId: 'inshape_general',
          channelName: 'Coach Alerts',
          channelDescription: 'InShape AI fitness coaching reminders',
        ),
      );
    } catch (error) {
      debugPrint('Test notification skipped: $error');
    }
  }

  Future<void> syncSchedule({
    required bool workoutsEnabled,
    required int workoutHour,
    required int workoutMinute,
    required List<int> activeWeekdays,
    required bool mealsEnabled,
    required bool hydrationEnabled,
    required int hydrationIntervalHours,
  }) async {
    if (kIsWeb) return;
    await initialize();

    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('Unable to cancel existing notifications: $error');
      return;
    }

    if (workoutsEnabled) {
      final weekdays = activeWeekdays.isEmpty
          ? const [1, 2, 3, 4, 5]
          : activeWeekdays.where((d) => d >= 1 && d <= 7).toList();
      for (final weekday in weekdays) {
        final next = _nextInstanceOfWeekdayTime(
          weekday: weekday,
          hour: workoutHour,
          minute: workoutMinute,
        );
        await _zonedScheduleResilient(
          id: workoutBaseId + weekday,
          title: 'Training Session Ready',
          body:
              'Your AI Coach has today\'s split queued up. Open Pose Trainer to track reps.',
          scheduledDate: next,
          details: _details(
            channelId: 'inshape_workouts',
            channelName: 'Workout Reminders',
            channelDescription: 'Daily scheduled training reminders',
          ),
          matchComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
    }

    if (mealsEnabled) {
      final mealSlots = <(int, int, int, String, String)>[
        (
          mealBreakfastId,
          8,
          30,
          'Log Breakfast Macros',
          'Snap a quick meal photo to track your morning protein & calories.',
        ),
        (
          mealLunchId,
          13,
          0,
          'Lunch Check-In',
          'Keep your daily calorie ring on target with AI Food Vision.',
        ),
        (
          mealDinnerId,
          19,
          30,
          'Dinner Nutrition Scan',
          'Log dinner to close out your macro split for the day.',
        ),
      ];
      for (final slot in mealSlots) {
        await _zonedScheduleResilient(
          id: slot.$1,
          title: slot.$4,
          body: slot.$5,
          scheduledDate: _nextInstanceOfTime(hour: slot.$2, minute: slot.$3),
          details: _details(
            channelId: 'inshape_meals',
            channelName: 'Meal Logging',
            channelDescription: 'Breakfast, lunch, and dinner logging nudges',
          ),
          matchComponents: DateTimeComponents.time,
        );
      }
    }

    if (hydrationEnabled) {
      final step = hydrationIntervalHours.clamp(1, 4);
      var index = 0;
      for (var hour = 8; hour <= 20; hour += step) {
        index++;
        await _zonedScheduleResilient(
          id: hydrationBaseId + index,
          title: 'Hydration Check',
          body: 'Drink 250 ml of water to support recovery and muscle performance.',
          scheduledDate: _nextInstanceOfTime(hour: hour, minute: 0),
          details: _details(
            channelId: 'inshape_hydration',
            channelName: 'Hydration Nudges',
            channelDescription: 'Periodic daytime hydration reminders',
          ),
          matchComponents: DateTimeComponents.time,
        );
      }
    }
  }

  Future<void> _zonedScheduleResilient({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    required DateTimeComponents matchComponents,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        details,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: matchComponents,
      );
    } catch (_) {
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduledDate,
          details,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: matchComponents,
        );
      } catch (error) {
        debugPrint('Notification scheduling failed for id=$id: $error');
      }
    }
  }

  tz.TZDateTime _nextInstanceOfTime({required int hour, required int minute}) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextInstanceOfWeekdayTime({
    required int weekday,
    required int hour,
    required int minute,
  }) {
    var scheduled = _nextInstanceOfTime(hour: hour, minute: minute);
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  NotificationDetails _details({
    required String channelId,
    required String channelName,
    required String channelDescription,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }
}
