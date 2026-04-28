import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../core/constants.dart';
import '../models/reminder.dart';
import '../models/wellness_models.dart';

enum NotificationIntentType {
  openTab,
  reminderDone,
  reminderRepeated,
  waterLogged,
  medicineUpdated,
  groceryUpdated,
}

class NotificationIntent {
  final NotificationIntentType type;
  final int? tabIndex;
  final int? reminderId;

  const NotificationIntent({
    required this.type,
    this.tabIndex,
    this.reminderId,
  });
}

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  NotificationService.handleNotificationResponse(response);
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static final StreamController<NotificationIntent> _intentController =
      StreamController<NotificationIntent>.broadcast();

  static const _pendingIntentKey = 'notification_pending_intent_v1';
  static const _draftReminderBaseId = 13000;
  static const _payloadTab = 'tab';
  static const _payloadReminderId = 'reminder_id';
  static const _payloadTask = 'task';
  static const _payloadDate = 'date';
  static const _payloadTime = 'time';
  static const _payloadPriority = 'priority';
  static const _payloadChannel = 'channel';
  static const _payloadCategory = 'category';
  static const _payloadItemId = 'item_id';
  static const _payloadItemName = 'item_name';
  static const _payloadStage = 'stage';
  static const _payloadTimeExplicit = 'time_explicit';

  static const _reminderBaseId = 5000;
  static const _waterBaseId = 7000;
  static const _medicineBaseId = 8000;
  static const _groceryBaseId = 9000;
  static const _periodBaseId = 10000;
  static const _feedBaseId = 11000;

  static const _silentStartHour = 22;
  static const _silentEndHour = 7;
  static const _scheduleHorizonDays = 7;

  static Stream<NotificationIntent> get intentsStream =>
      _intentController.stream;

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
      onDidReceiveNotificationResponse: handleNotificationResponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final launchDetails = await _plugin.getNotificationAppLaunchDetails();
    final launchedResponse = launchDetails?.notificationResponse;
    if (launchDetails?.didNotificationLaunchApp == true &&
        launchedResponse != null) {
      await _storePendingIntentFromResponse(launchedResponse);
    }

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    await _createChannel(
      'ahira_water',
      'Water Reminders',
      'Hydration progress and drink actions',
      Importance.defaultImportance,
    );
    await _createChannel(
      'ahira_medicine',
      'Medicine Reminders',
      'Medicine schedule, low-stock, and missed reminders',
      Importance.high,
    );
    await _createChannel(
      'ahira_reminder',
      'Planner Reminders',
      'Planner due reminders and follow-ups',
      Importance.high,
    );
    await _createChannel(
      'ahira_grocery',
      'Grocery Reminders',
      'Grocery cadence and low-stock reminders',
      Importance.defaultImportance,
    );
    await _createChannel(
      'ahira_feed',
      'Feed Updates',
      'General Ahira feed prompts',
      Importance.low,
    );
    await _createChannel(
      'ahira_period',
      'Period Reminders',
      'Cycle update reminders',
      Importance.high,
    );

    await scheduleAll();
  }

  static Future<NotificationIntent?> consumePendingIntent() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_pendingIntentKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    await prefs.remove(_pendingIntentKey);
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return _intentFromMap(decoded);
    } catch (_) {
      return null;
    }
  }

  static Future<void> handleNotificationResponse(
    NotificationResponse response,
  ) async {
    final payload = response.payload == null || response.payload!.isEmpty
        ? <String, dynamic>{}
        : jsonDecode(response.payload!) as Map<String, dynamic>;
    final responseId = response.id ?? 0;

    switch (response.actionId) {
      case 'drink_water':
        await _handleDrinkWater();
        _emitIntent(
          const NotificationIntent(
            type: NotificationIntentType.waterLogged,
            tabIndex: 3,
          ),
        );
        break;
      case 'snooze_planner':
        await _snooze(
          id: responseId == 0 ? _reminderBaseId : responseId,
          title: payload['title']?.toString() ?? 'Planner reminder',
          body: payload['body']?.toString() ?? 'Planner item reminder',
          channel: 'ahira_reminder',
          duration: const Duration(minutes: 15),
          extraPayload: payload,
          allowSilentHours: true,
        );
        break;
      case 'complete_planner':
        await _markReminderDone(
          payload[_payloadReminderId] is int
              ? payload[_payloadReminderId] as int
              : int.tryParse(payload[_payloadReminderId]?.toString() ?? ''),
        );
        await syncReminderNotifications(await _loadLocalReminders());
        _emitIntent(
          NotificationIntent(
            type: NotificationIntentType.reminderDone,
            reminderId: payload[_payloadReminderId] is int
                ? payload[_payloadReminderId] as int
                : int.tryParse(payload[_payloadReminderId]?.toString() ?? ''),
            tabIndex: 2,
          ),
        );
        break;
      case 'open_planner_item':
        await _storePendingIntentFromPayload(payload);
        _emitIntent(
          const NotificationIntent(
            type: NotificationIntentType.openTab,
            tabIndex: 2,
          ),
        );
        break;
      case 'taken_medicine':
        await _handleTakenMedicine(payload[_payloadItemId]?.toString());
        _emitIntent(
          const NotificationIntent(
            type: NotificationIntentType.medicineUpdated,
            tabIndex: 3,
          ),
        );
        break;
      case 'snooze_medicine':
        await _snooze(
          id: responseId == 0 ? _medicineBaseId : responseId,
          title: payload['title']?.toString() ?? 'Medicine reminder',
          body: payload['body']?.toString() ?? 'Time for your medicine.',
          channel: 'ahira_medicine',
          duration: const Duration(minutes: 15),
          extraPayload: payload,
          allowSilentHours: true,
        );
        break;
      case 'skip_medicine_today':
        await _skipMedicineForToday(payload[_payloadItemId]?.toString());
        _emitIntent(
          const NotificationIntent(
            type: NotificationIntentType.medicineUpdated,
            tabIndex: 3,
          ),
        );
        break;
      case 'purchase_grocery':
        await _markGroceryPurchased(payload[_payloadItemId]?.toString());
        _emitIntent(
          const NotificationIntent(
            type: NotificationIntentType.groceryUpdated,
            tabIndex: 3,
          ),
        );
        break;
      case 'remind_grocery_later':
        await _snooze(
          id: responseId == 0 ? _groceryBaseId : responseId,
          title: payload['title']?.toString() ?? 'Grocery reminder',
          body: payload['body']?.toString() ?? 'Grocery reminder',
          channel: 'ahira_grocery',
          duration: const Duration(hours: 4),
          extraPayload: payload,
          allowSilentHours: false,
        );
        break;
      case 'open_grocery_item':
        await _storePendingIntentFromPayload(payload);
        _emitIntent(
          const NotificationIntent(
            type: NotificationIntentType.openTab,
            tabIndex: 3,
          ),
        );
        break;
      default:
        await _storePendingIntentFromResponse(response);
        final intent = _intentFromPayload(payload);
        if (intent != null) {
          _emitIntent(intent);
        }
        break;
    }
  }

  static Future<void> _createChannel(
    String id,
    String name,
    String description,
    Importance importance,
  ) async {
    final channel = AndroidNotificationChannel(
      id,
      name,
      description: description,
      importance: importance,
      showBadge: true,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  static Future<void> scheduleAll() async {
    await _scheduleFeedPrompts();
  }

  static Future<void> syncReminderNotifications(
      List<Reminder> reminders) async {
    try {
      await clearReminderNotifications();
      for (final reminder in reminders) {
        if (reminder.isDone || reminder.date == null || reminder.time == null) {
          continue;
        }
        final scheduled =
            _parseReminderDateTime(reminder.date!, reminder.time!);
        if (scheduled == null || !scheduled.isAfter(DateTime.now())) {
          continue;
        }
        final adjusted = _applySilentHours(
          scheduled,
          explicitUserTime: true,
        );
        if (adjusted == null) {
          continue;
        }
        await _scheduleOneShot(
          id: _reminderBaseId + reminder.id,
          when: adjusted,
          channel: 'ahira_reminder',
          title: 'Planner reminder',
          body: 'It is time for ${_plannerTitle(reminder.task)}.',
          actions: const [
            AndroidNotificationAction(
              'snooze_planner',
              'Snooze',
              showsUserInterface: false,
            ),
            AndroidNotificationAction(
              'complete_planner',
              'Mark Complete',
              showsUserInterface: false,
            ),
            AndroidNotificationAction(
              'open_planner_item',
              'Open Item',
              showsUserInterface: true,
            ),
          ],
          payload: {
            'id': _reminderBaseId + reminder.id,
            'title': 'Planner reminder',
            'body': 'It is time for ${_plannerTitle(reminder.task)}.',
            _payloadReminderId: reminder.id,
            _payloadTask: reminder.task,
            _payloadDate: reminder.date,
            _payloadTime: reminder.time,
            _payloadPriority: reminder.priority,
            _payloadChannel: 'ahira_reminder',
            _payloadCategory: 'planner',
            _payloadTab: 2,
            _payloadTimeExplicit: true,
          },
        );
      }
    } catch (_) {}
  }

  static Future<void> clearReminderNotifications() async {
    await _cancelRange(_reminderBaseId, _waterBaseId);
    await _cancelRange(_draftReminderBaseId, _draftReminderBaseId + 10000);
  }

  static Future<void> scheduleReminderDraft({
    required String task,
    required String date,
    required String time,
    String priority = 'normal',
  }) async {
    final scheduled = _parseReminderDateTime(date, time);
    if (scheduled == null || !scheduled.isAfter(DateTime.now())) {
      return;
    }
    final adjusted = _applySilentHours(
      scheduled,
      explicitUserTime: true,
    );
    if (adjusted == null) {
      return;
    }
    final id =
        _draftReminderBaseId + (DateTime.now().millisecondsSinceEpoch % 10000);
    await _scheduleOneShot(
      id: id,
      when: adjusted,
      channel: 'ahira_reminder',
      title: 'Planner reminder',
      body: 'Gentle nudge: $task is ready when you are.',
      actions: const [
        AndroidNotificationAction(
          'snooze_planner',
          'Snooze',
          showsUserInterface: false,
        ),
        AndroidNotificationAction(
          'complete_planner',
          'Mark Complete',
          showsUserInterface: false,
        ),
        AndroidNotificationAction(
          'open_planner_item',
          'Open Item',
          showsUserInterface: true,
        ),
      ],
      payload: {
        'id': id,
        'title': 'Planner reminder',
        'body': 'Gentle nudge: $task is ready when you are.',
        _payloadTask: task,
        _payloadDate: date,
        _payloadTime: time,
        _payloadPriority: priority,
        _payloadChannel: 'ahira_reminder',
        _payloadCategory: 'planner',
        _payloadTab: 2,
        _payloadTimeExplicit: true,
      },
    );
  }

  static Future<void> syncWaterNotifications({
    required int currentGlasses,
    required int targetGlasses,
  }) async {
    await clearWaterNotifications();
    if (currentGlasses >= targetGlasses) {
      return;
    }

    final now = DateTime.now();
    final slots = <DateTime>[
      DateTime(now.year, now.month, now.day, 9),
      DateTime(now.year, now.month, now.day, 11),
      DateTime(now.year, now.month, now.day, 13),
      DateTime(now.year, now.month, now.day, 15),
      DateTime(now.year, now.month, now.day, 17),
      DateTime(now.year, now.month, now.day, 19),
      DateTime(now.year, now.month, now.day, 21),
    ];

    var index = 0;
    for (final slot in slots) {
      if (!slot.isAfter(now)) {
        index++;
        continue;
      }
      await _scheduleOneShot(
        id: _waterBaseId + index,
        when: slot,
        channel: 'ahira_water',
        title: 'Hydration check',
        body:
            'You are at $currentGlasses of $targetGlasses glasses. Ready for one more sip?',
        actions: const [
          AndroidNotificationAction(
            'drink_water',
            'Done',
            showsUserInterface: false,
          ),
        ],
        payload: const {
          _payloadTab: 3,
          _payloadChannel: 'ahira_water',
          _payloadCategory: 'water',
        },
      );
      index++;
    }
  }

  static Future<void> syncWellnessNotifications({
    required List<MedicationEntry> medications,
    required List<GroceryEntry> groceries,
    bool includeMedicineAlerts = true,
  }) async {
    try {
      await _cancelRange(_medicineBaseId, _groceryBaseId);
      await _cancelRange(_groceryBaseId, _periodBaseId);

      if (includeMedicineAlerts) {
        for (var index = 0; index < medications.length; index++) {
          await _scheduleMedicationNotifications(medications[index], index);
        }
      }

      for (var index = 0; index < groceries.length; index++) {
        await _scheduleGroceryNotifications(groceries[index], index);
      }
    } catch (_) {}
  }

  static Future<void> clearWaterNotifications() async {
    await _cancelRange(_waterBaseId, _medicineBaseId);
  }

  static Future<void> clearPeriodNotifications() async {
    await _cancelRange(_periodBaseId, _feedBaseId);
  }

  static Future<void> syncPeriodNotifications({
    required String? lastPeriodDate,
    required int cycleLength,
  }) async {
    await clearPeriodNotifications();

    if (lastPeriodDate == null || lastPeriodDate.isEmpty) {
      return;
    }
    final start = DateTime.tryParse(lastPeriodDate);
    if (start == null) {
      return;
    }
    final today = DateTime.now();
    final daysSince = today.difference(start).inDays;
    final dayInCycle = daysSince % cycleLength;
    final remaining = cycleLength - dayInCycle;
    final expected = today.add(Duration(days: remaining));
    for (var offset = 3; offset >= 1; offset--) {
      final scheduled = DateTime(
        expected.year,
        expected.month,
        expected.day - offset,
        10,
      );
      if (!scheduled.isAfter(today)) {
        continue;
      }
      final adjusted = _applySilentHours(scheduled);
      if (adjusted == null) {
        continue;
      }
      await _scheduleOneShot(
        id: _periodBaseId + offset,
        when: adjusted,
        channel: 'ahira_period',
        title: 'Cycle update',
        body: 'Your period may begin in $offset day${offset == 1 ? '' : 's'}.',
        payload: const {
          _payloadTab: 3,
          _payloadChannel: 'ahira_period',
          _payloadCategory: 'period',
        },
      );
    }
  }

  static Future<void> showImmediate({
    required String title,
    required String body,
    String channel = 'ahira_reminder',
  }) async {
    final scheduledNow = _applySilentHours(DateTime.now());
    if (scheduledNow == null || scheduledNow.isAfter(DateTime.now())) {
      return;
    }
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      _notificationDetails(
        channel: channel,
        title: title,
        body: body,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
  }

  static Future<void> cancelAll() => _plugin.cancelAll();

  static Future<void> _scheduleMedicationNotifications(
    MedicationEntry item,
    int index,
  ) async {
    final now = DateTime.now();
    final todayKey = _dateKey(now);
    if (item.lastSkippedOn == todayKey || item.lastTakenOn == todayKey) {
      return;
    }

    final times = _resolveMedicationTimes(item, now);
    if (times.isEmpty) {
      return;
    }

    for (var slotIndex = 0; slotIndex < times.length; slotIndex++) {
      final scheduled = times[slotIndex];
      final pre = _applySilentHours(
        scheduled.subtract(const Duration(hours: 1)),
      );
      if (pre != null && pre.isAfter(now)) {
        await _scheduleOneShot(
          id: _medicineBaseId + (index * 20) + (slotIndex * 3),
          when: pre,
          channel: 'ahira_medicine',
          title: 'Medicine in 1 hour',
          body: '${item.name} is coming up in about one hour.',
          actions: const [
            AndroidNotificationAction(
              'taken_medicine',
              'Taken',
              showsUserInterface: false,
            ),
            AndroidNotificationAction(
              'snooze_medicine',
              'Snooze 15m',
              showsUserInterface: false,
            ),
            AndroidNotificationAction(
              'skip_medicine_today',
              'Skip Today',
              showsUserInterface: false,
            ),
          ],
          payload: _wellnessPayload(
            channel: 'ahira_medicine',
            category: 'medicine',
            itemId: item.id,
            itemName: item.name,
            title: 'Medicine in 1 hour',
            body: '${item.name} is coming up in about one hour.',
            stage: 'pre',
          ),
        );
      }

      final atTime = _applySilentHours(
        scheduled,
        explicitUserTime: true,
      );
      if (atTime != null && atTime.isAfter(now)) {
        await _scheduleOneShot(
          id: _medicineBaseId + (index * 20) + (slotIndex * 3) + 1,
          when: atTime,
          channel: 'ahira_medicine',
          title: 'Medicine time',
          body: 'Time to take ${item.name}.',
          actions: const [
            AndroidNotificationAction(
              'taken_medicine',
              'Taken',
              showsUserInterface: false,
            ),
            AndroidNotificationAction(
              'snooze_medicine',
              'Snooze 15m',
              showsUserInterface: false,
            ),
            AndroidNotificationAction(
              'skip_medicine_today',
              'Skip Today',
              showsUserInterface: false,
            ),
          ],
          payload: _wellnessPayload(
            channel: 'ahira_medicine',
            category: 'medicine',
            itemId: item.id,
            itemName: item.name,
            title: 'Medicine time',
            body: 'Time to take ${item.name}.',
            stage: 'due',
            explicitUserTime: true,
          ),
        );
      }

      final missed = _applySilentHours(
        scheduled.add(const Duration(minutes: 45)),
      );
      if (missed != null && missed.isAfter(now)) {
        await _scheduleOneShot(
          id: _medicineBaseId + (index * 20) + (slotIndex * 3) + 2,
          when: missed,
          channel: 'ahira_medicine',
          title: 'Medicine missed?',
          body: 'You may have missed ${item.name}. Want to handle it now?',
          actions: const [
            AndroidNotificationAction(
              'taken_medicine',
              'Taken',
              showsUserInterface: false,
            ),
            AndroidNotificationAction(
              'snooze_medicine',
              'Snooze 15m',
              showsUserInterface: false,
            ),
            AndroidNotificationAction(
              'skip_medicine_today',
              'Skip Today',
              showsUserInterface: false,
            ),
          ],
          payload: _wellnessPayload(
            channel: 'ahira_medicine',
            category: 'medicine',
            itemId: item.id,
            itemName: item.name,
            title: 'Medicine missed?',
            body: 'You may have missed ${item.name}. Want to handle it now?',
            stage: 'missed',
          ),
        );
      }
    }

    if (item.stock <= 5) {
      final lowStockWhen = _applySilentHours(
        DateTime(now.year, now.month, now.day, 11),
      );
      if (lowStockWhen != null && lowStockWhen.isAfter(now)) {
        await _scheduleOneShot(
          id: _medicineBaseId + (index * 20) + 19,
          when: lowStockWhen,
          channel: 'ahira_medicine',
          title: 'Medicine low stock',
          body: '${item.name} is running low with ${item.stock} left.',
          actions: const [
            AndroidNotificationAction(
              'open_grocery_item',
              'Open Item',
              showsUserInterface: true,
            ),
          ],
          payload: _wellnessPayload(
            channel: 'ahira_medicine',
            category: 'medicine',
            itemId: item.id,
            itemName: item.name,
            title: 'Medicine low stock',
            body: '${item.name} is running low with ${item.stock} left.',
            stage: 'low_stock',
          ),
        );
      }
    }
  }

  static Future<void> _scheduleGroceryNotifications(
    GroceryEntry item,
    int index,
  ) async {
    if (item.checked) {
      return;
    }
    final now = DateTime.now();
    final cadenceSlots = _resolveGroceryCadence(item, now);
    for (var slotIndex = 0; slotIndex < cadenceSlots.length; slotIndex++) {
      final slot = cadenceSlots[slotIndex];
      if (!slot.isAfter(now)) {
        continue;
      }
      await _scheduleOneShot(
        id: _groceryBaseId + (index * 20) + slotIndex,
        when: slot,
        channel: 'ahira_grocery',
        title: 'Grocery reminder',
        body: '${item.name} is still on your list.',
        actions: const [
          AndroidNotificationAction(
            'purchase_grocery',
            'Mark Purchased',
            showsUserInterface: false,
          ),
          AndroidNotificationAction(
            'remind_grocery_later',
            'Remind Later',
            showsUserInterface: false,
          ),
          AndroidNotificationAction(
            'open_grocery_item',
            'Open Item',
            showsUserInterface: true,
          ),
        ],
        payload: _wellnessPayload(
          channel: 'ahira_grocery',
          category: 'grocery',
          itemId: item.id,
          itemName: item.name,
          title: 'Grocery reminder',
          body: '${item.name} is still on your list.',
          stage: 'cadence',
        ),
      );
    }

    if (item.quantity <= 1 || item.urgency == 'urgent') {
      final lowStockTime = _applySilentHours(
        DateTime(now.year, now.month, now.day, 12, 30),
      );
      if (lowStockTime != null && lowStockTime.isAfter(now)) {
        await _scheduleOneShot(
          id: _groceryBaseId + (index * 20) + 18,
          when: lowStockTime,
          channel: 'ahira_grocery',
          title: 'Low stock grocery',
          body: '${item.name} looks low. You may want to restock soon.',
          actions: const [
            AndroidNotificationAction(
              'purchase_grocery',
              'Mark Purchased',
              showsUserInterface: false,
            ),
            AndroidNotificationAction(
              'remind_grocery_later',
              'Remind Later',
              showsUserInterface: false,
            ),
            AndroidNotificationAction(
              'open_grocery_item',
              'Open Item',
              showsUserInterface: true,
            ),
          ],
          payload: _wellnessPayload(
            channel: 'ahira_grocery',
            category: 'grocery',
            itemId: item.id,
            itemName: item.name,
            title: 'Low stock grocery',
            body: '${item.name} looks low. You may want to restock soon.',
            stage: 'low_stock',
          ),
        );
      }
    }

    if (item.deadline != null && item.deadline!.isNotEmpty) {
      final deadline = DateTime.tryParse(item.deadline!);
      if (deadline != null) {
        final reminderAt =
            _applySilentHours(deadline.subtract(const Duration(hours: 1)));
        if (reminderAt != null && reminderAt.isAfter(now)) {
          await _scheduleOneShot(
            id: _groceryBaseId + (index * 20) + 19,
            when: reminderAt,
            channel: 'ahira_grocery',
            title: 'Grocery deadline',
            body: '${item.name} is due within the next hour.',
            actions: const [
              AndroidNotificationAction(
                'purchase_grocery',
                'Mark Purchased',
                showsUserInterface: false,
              ),
              AndroidNotificationAction(
                'remind_grocery_later',
                'Remind Later',
                showsUserInterface: false,
              ),
              AndroidNotificationAction(
                'open_grocery_item',
                'Open Item',
                showsUserInterface: true,
              ),
            ],
            payload: _wellnessPayload(
              channel: 'ahira_grocery',
              category: 'grocery',
              itemId: item.id,
              itemName: item.name,
              title: 'Grocery deadline',
              body: '${item.name} is due within the next hour.',
              stage: 'deadline',
            ),
          );
        }
      }
    }
  }

  static Future<void> _scheduleFeedPrompts() async {
    await _cancelRange(_feedBaseId, _feedBaseId + _scheduleHorizonDays + 5);
    final now = DateTime.now();
    for (var offset = 0; offset < _scheduleHorizonDays; offset++) {
      final slot = _applySilentHours(
        DateTime(now.year, now.month, now.day + offset, 18, 30),
      );
      if (slot == null || !slot.isAfter(now)) {
        continue;
      }
      await _scheduleOneShot(
        id: _feedBaseId + offset,
        when: slot,
        channel: 'ahira_feed',
        title: 'Fresh Ahira feed',
        body: 'New wellness ideas are waiting for you.',
        payload: const {
          _payloadTab: 4,
          _payloadChannel: 'ahira_feed',
          _payloadCategory: 'feed',
        },
      );
    }
  }

  static Future<void> _scheduleOneShot({
    required int id,
    required DateTime when,
    required String channel,
    required String title,
    required String body,
    List<AndroidNotificationAction> actions = const [],
    Map<String, dynamic>? payload,
  }) async {
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(when, tz.local),
      _notificationDetails(
        channel: channel,
        title: title,
        body: body,
        importance: channel == 'ahira_feed'
            ? Importance.defaultImportance
            : Importance.high,
        priority:
            channel == 'ahira_feed' ? Priority.defaultPriority : Priority.high,
        actions: actions,
      ),
      payload: payload == null ? null : jsonEncode(payload),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> _handleDrinkWater() async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getInt('water') ?? 0;
    final target = prefs.getInt('waterTarget') ?? 8;
    final next = current + 1 > target ? target : current + 1;
    await prefs.setInt('water', next);
    if (next >= target) {
      await showImmediate(
        title: 'Water goal complete',
        body: 'Nice work. You reached your hydration goal today.',
        channel: 'ahira_water',
      );
    }
    await syncWaterNotifications(currentGlasses: next, targetGlasses: target);
  }

  static Future<void> _handleTakenMedicine(String? id) async {
    if (id == null || id.isEmpty) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final medications = await _loadMedications(prefs);
    final todayKey = _dateKey(DateTime.now());
    final updated = medications.map((item) {
      if (item.id != id) {
        return item;
      }
      final alreadyTaken = item.lastTakenOn == todayKey && item.taken;
      return item.copyWith(
        taken: true,
        stock:
            alreadyTaken ? item.stock : (item.stock > 0 ? item.stock - 1 : 0),
        lastTakenOn: todayKey,
        lastSkippedOn: null,
      );
    }).toList();
    await _saveMedications(updated, prefs);
    await syncWellnessNotifications(
      medications: updated,
      groceries: await _loadGroceries(prefs),
    );
  }

  static Future<void> _skipMedicineForToday(String? id) async {
    if (id == null || id.isEmpty) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final medications = await _loadMedications(prefs);
    final todayKey = _dateKey(DateTime.now());
    final updated = medications
        .map(
          (item) => item.id == id
              ? item.copyWith(
                  taken: false,
                  lastSkippedOn: todayKey,
                )
              : item,
        )
        .toList();
    await _saveMedications(updated, prefs);
    await syncWellnessNotifications(
      medications: updated,
      groceries: await _loadGroceries(prefs),
    );
  }

  static Future<void> _markGroceryPurchased(String? id) async {
    if (id == null || id.isEmpty) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final groceries = await _loadGroceries(prefs);
    final updated = groceries
        .map((item) => item.id == id ? item.copyWith(checked: true) : item)
        .toList();
    await _saveGroceries(updated, prefs);
    await syncWellnessNotifications(
      medications: await _loadMedications(prefs),
      groceries: updated,
    );
  }

  static Future<void> _snooze({
    required int id,
    required String title,
    required String body,
    required String channel,
    Duration duration = const Duration(minutes: 10),
    Map<String, dynamic>? extraPayload,
    bool allowSilentHours = false,
  }) async {
    final target = DateTime.now().add(duration);
    final adjusted = allowSilentHours
        ? target
        : _applySilentHours(target, explicitUserTime: false);
    if (adjusted == null) {
      return;
    }
    await _scheduleOneShot(
      id: id + 30000,
      when: adjusted,
      channel: channel,
      title: title,
      body: body,
      payload: extraPayload,
    );
  }

  static Future<void> _markReminderDone(int? reminderId) async {
    if (reminderId == null) {
      return;
    }
    final reminders = await _loadLocalReminders();
    final updated = reminders.map((item) {
      if (item.id != reminderId) {
        return item;
      }
      return item.copyWith(completed: 1);
    }).toList();
    await _saveLocalReminders(updated);
  }

  static Future<List<Reminder>> _loadLocalReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.localRemindersKey);
    if (raw == null || raw.isEmpty) {
      return <Reminder>[];
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Reminder.fromJson)
          .toList();
    } catch (_) {
      return <Reminder>[];
    }
  }

  static Future<void> _saveLocalReminders(List<Reminder> reminders) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.localRemindersKey,
      jsonEncode(
        reminders
            .map((item) => {
                  'id': item.id,
                  'task': item.task,
                  'date': item.date,
                  'time': item.time,
                  'priority': item.priority,
                  'completed': item.completed,
                })
            .toList(),
      ),
    );
  }

  static Future<List<MedicationEntry>> _loadMedications(
    SharedPreferences prefs,
  ) async {
    final raw = prefs.getString('medications_json');
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final todayKey = _dateKey(DateTime.now());
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(MedicationEntry.fromJson)
          .map((item) => item.copyWith(taken: item.lastTakenOn == todayKey))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _saveMedications(
    List<MedicationEntry> items,
    SharedPreferences prefs,
  ) async {
    await prefs.setString(
      'medications_json',
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }

  static Future<List<GroceryEntry>> _loadGroceries(
    SharedPreferences prefs,
  ) async {
    final raw = prefs.getString('groceries_json');
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(GroceryEntry.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _saveGroceries(
    List<GroceryEntry> items,
    SharedPreferences prefs,
  ) async {
    await prefs.setString(
      'groceries_json',
      jsonEncode(items.map((item) => item.toJson()).toList()),
    );
  }

  static void _emitIntent(NotificationIntent intent) {
    if (_intentController.isClosed) {
      return;
    }
    _intentController.add(intent);
  }

  static NotificationIntent? _intentFromPayload(Map<String, dynamic> payload) {
    final tabIndex = payload[_payloadTab] is int
        ? payload[_payloadTab] as int
        : int.tryParse(payload[_payloadTab]?.toString() ?? '');
    if (tabIndex != null) {
      return NotificationIntent(
        type: NotificationIntentType.openTab,
        tabIndex: tabIndex,
      );
    }
    return null;
  }

  static NotificationIntent? _intentFromMap(Map<String, dynamic> map) {
    final typeRaw = map['type']?.toString() ?? '';
    final type = NotificationIntentType.values.firstWhere(
      (value) => value.name == typeRaw,
      orElse: () => NotificationIntentType.openTab,
    );
    final tabIndex = map['tab'] is int
        ? map['tab'] as int
        : int.tryParse(map['tab']?.toString() ?? '');
    final reminderId = map['reminder_id'] is int
        ? map['reminder_id'] as int
        : int.tryParse(map['reminder_id']?.toString() ?? '');
    if (tabIndex == null && reminderId == null) {
      return null;
    }
    return NotificationIntent(
      type: type,
      tabIndex: tabIndex,
      reminderId: reminderId,
    );
  }

  static Future<void> _storePendingIntentFromResponse(
    NotificationResponse response,
  ) async {
    try {
      final payload = response.payload == null || response.payload!.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(response.payload!) as Map<String, dynamic>;
      await _storePendingIntentFromPayload(payload);
    } catch (_) {}
  }

  static Future<void> _storePendingIntentFromPayload(
    Map<String, dynamic> payload,
  ) async {
    final intent = _intentFromPayload(payload);
    if (intent == null) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _pendingIntentKey,
      jsonEncode({
        'type': intent.type.name,
        'tab': intent.tabIndex,
        'reminder_id': intent.reminderId,
      }),
    );
  }

  static DateTime? _parseReminderDateTime(String date, String time) {
    final dateParts = date.split('-');
    final timeParts = time.split(':');
    if (dateParts.length != 3 || timeParts.length != 2) {
      return null;
    }
    final year = int.tryParse(dateParts[0]);
    final month = int.tryParse(dateParts[1]);
    final day = int.tryParse(dateParts[2]);
    final hour = int.tryParse(timeParts[0]);
    final minute = int.tryParse(timeParts[1]);
    if ([year, month, day, hour, minute].contains(null)) {
      return null;
    }
    return DateTime(year!, month!, day!, hour!, minute!);
  }

  static (int, int)? _parseClockTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) {
      return null;
    }
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) {
      return null;
    }
    return (hour, minute);
  }

  static List<DateTime> _resolveMedicationTimes(
    MedicationEntry item,
    DateTime now,
  ) {
    final frequencies =
        item.frequencies.isEmpty ? [item.frequency] : item.frequencies;
    final results = <DateTime>[];
    for (var dayOffset = 0; dayOffset < _scheduleHorizonDays; dayOffset++) {
      final day = DateTime(now.year, now.month, now.day + dayOffset);
      for (final frequency in frequencies) {
        DateTime? slot;
        switch (frequency) {
          case 'morning':
            slot = _slotForDay(day, item.time, fallbackHour: 9);
            break;
          case 'afternoon':
            slot = _slotForDay(day, item.time, fallbackHour: 14);
            break;
          case 'evening':
            slot = _slotForDay(day, item.time, fallbackHour: 20);
            break;
          case 'weekly':
            final targetWeekday =
                DateTime.tryParse(item.addedDate)?.weekday ?? now.weekday;
            if (day.weekday == targetWeekday) {
              slot = _slotForDay(day, item.time, fallbackHour: 9);
            }
            break;
        }
        if (slot != null) {
          results.add(slot);
        }
      }
    }
    results.sort();
    return results;
  }

  static DateTime _slotForDay(DateTime day, String? time,
      {required int fallbackHour}) {
    final parsed = time == null || time.isEmpty ? null : _parseClockTime(time);
    return DateTime(
      day.year,
      day.month,
      day.day,
      parsed?.$1 ?? fallbackHour,
      parsed?.$2 ?? 0,
    );
  }

  static List<DateTime> _resolveGroceryCadence(
    GroceryEntry item,
    DateTime now,
  ) {
    final results = <DateTime>[];
    for (var dayOffset = 0; dayOffset < _scheduleHorizonDays; dayOffset++) {
      final day = DateTime(now.year, now.month, now.day + dayOffset);
      final slots = switch (item.reminderCadence) {
        'daily_twice' => [10, 18],
        'daily_three' => [9, 14, 19],
        'custom' => _customCadenceHours(item.customIntervalHours),
        _ => [11],
      };
      for (final hour in slots) {
        final adjusted = _applySilentHours(
          DateTime(day.year, day.month, day.day, hour),
        );
        if (adjusted != null) {
          results.add(adjusted);
        }
      }
    }
    results.sort();
    return results;
  }

  static List<int> _customCadenceHours(int? customIntervalHours) {
    final interval = (customIntervalHours ?? 6).clamp(1, 12);
    final hours = <int>[];
    for (var hour = 7; hour <= 21; hour += interval) {
      hours.add(hour);
    }
    return hours;
  }

  static DateTime? _applySilentHours(
    DateTime when, {
    bool explicitUserTime = false,
  }) {
    if (explicitUserTime) {
      return when;
    }
    if (_isWithinAllowedHours(when)) {
      return when;
    }
    if (when.hour >= _silentStartHour) {
      return DateTime(when.year, when.month, when.day + 1, _silentEndHour);
    }
    return DateTime(when.year, when.month, when.day, _silentEndHour);
  }

  static bool _isWithinAllowedHours(DateTime value) {
    return value.hour >= _silentEndHour && value.hour < _silentStartHour;
  }

  static Future<void> _cancelRange(int startInclusive, int endExclusive) async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final item in pending) {
      if (item.id >= startInclusive && item.id < endExclusive) {
        await _plugin.cancel(item.id);
      }
    }
  }

  static String _plannerTitle(String task) {
    final match =
        RegExp(r'^\[(REMINDER|TASK|EVENT)\]\s*(.+)$').firstMatch(task);
    return match?.group(2)?.trim() ?? task;
  }

  static String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  static Map<String, dynamic> _wellnessPayload({
    required String channel,
    required String category,
    required String itemId,
    required String itemName,
    required String title,
    required String body,
    required String stage,
    bool explicitUserTime = false,
  }) {
    return {
      _payloadTab: 3,
      _payloadChannel: channel,
      _payloadCategory: category,
      _payloadItemId: itemId,
      _payloadItemName: itemName,
      'title': title,
      'body': body,
      _payloadStage: stage,
      _payloadTimeExplicit: explicitUserTime,
    };
  }

  static NotificationDetails _notificationDetails({
    required String channel,
    required String title,
    required String body,
    required Importance importance,
    required Priority priority,
    List<AndroidNotificationAction> actions = const [],
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channel,
        channel,
        channelDescription: channel,
        importance: importance,
        priority: priority,
        groupKey: channel,
        channelShowBadge: true,
        icon: '@drawable/ic_notification',
        color: const Color(0xFF6C3FCE),
        styleInformation: BigTextStyleInformation(
          body,
          contentTitle: title,
          summaryText: 'Ahira',
        ),
        category: switch (channel) {
          'ahira_water' => AndroidNotificationCategory.progress,
          'ahira_feed' => AndroidNotificationCategory.recommendation,
          _ => AndroidNotificationCategory.reminder,
        },
        actions: actions,
      ),
      iOS: const DarwinNotificationDetails(
        interruptionLevel: InterruptionLevel.active,
      ),
    );
  }
}
