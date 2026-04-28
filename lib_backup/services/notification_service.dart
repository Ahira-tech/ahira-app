import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();

    const android = AndroidInitializationSettings('@drawable/ic_notification');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );

    // Create channels
    await _createChannel(
      'ahira_water',
      'Water Reminders',
      Importance.defaultImportance,
    );
    await _createChannel(
      'ahira_medicine',
      'Medicine Reminders',
      Importance.high,
    );
    await _createChannel('ahira_wellness', 'Wellness Tips', Importance.low);
    await _createChannel(
      'ahira_reminder',
      'Task Reminders',
      Importance.defaultImportance,
    );

    await scheduleAll();
  }

  static Future<void> _createChannel(
    String id,
    String name,
    Importance importance,
  ) async {
    final channel = AndroidNotificationChannel(
      id,
      name,
      importance: importance,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
  }

  static Future<void> scheduleAll() async {
    await _scheduleDaily(
      id: 1,
      hour: 8,
      min: 0,
      channel: 'ahira_water',
      title: '💧 Good morning! Time to hydrate',
      body: 'Start your day with a full glass of water 💜',
    );
    await _scheduleDaily(
      id: 2,
      hour: 9,
      min: 0,
      channel: 'ahira_medicine',
      title: '💊 Medicine reminder',
      body: "Don't forget your medication today 💜",
    );
    await _scheduleDaily(
      id: 3,
      hour: 13,
      min: 0,
      channel: 'ahira_water',
      title: '💧 Midday hydration check',
      body: 'Have you had enough water today? 🌿',
    );
    await _scheduleDaily(
      id: 4,
      hour: 18,
      min: 0,
      channel: 'ahira_water',
      title: '💧 Evening water reminder',
      body: 'Drink a glass of water before dinner ✨',
    );
    await _scheduleDaily(
      id: 5,
      hour: 19,
      min: 0,
      channel: 'ahira_wellness',
      title: '🌸 Evening check-in from Ahira',
      body: 'How are you feeling today? Open Ahira 💜',
    );
  }

  static Future<void> _scheduleDaily({
    required int id,
    required int hour,
    required int min,
    required String channel,
    required String title,
    required String body,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var sched = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      min,
    );
    if (sched.isBefore(now)) sched = sched.add(const Duration(days: 1));

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      sched,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel,
          channel,
          importance: channel == 'ahira_medicine'
              ? Importance.high
              : Importance.defaultImportance,
          icon: '@drawable/ic_notification',
          color: const Color(0xFF6C3FCE),
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> showImmediate({
    required String title,
    required String body,
    String channel = 'ahira_reminder',
  }) async {
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel,
          channel,
          icon: '@drawable/ic_notification',
          color: const Color(0xFF6C3FCE),
        ),
      ),
    );
  }

  static Future<void> cancelAll() => _plugin.cancelAll();
}
