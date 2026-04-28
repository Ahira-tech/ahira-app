import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../models/feed_item.dart';
import '../models/reminder.dart';
import '../models/user.dart';
import '../models/wellness_models.dart';
import '../services/api_service.dart';
import '../services/chat_service.dart';
import '../services/notification_service.dart';

class AppProvider extends ChangeNotifier {
  static const _sessionWelcomeIndexKey = 'session_welcome_index_v1';
  static const _prefReminderAlerts = 'settings_reminder_alerts';
  static const _prefWaterReminders = 'settings_water_reminders';
  static const _prefMedicineReminders = 'settings_medicine_reminders';
  static const _prefPeriodAlerts = 'settings_period_alerts';
  static const _prefDailyQuotesEnabled = 'settings_daily_quotes_enabled';
  static const _prefQuoteRotation = 'settings_quote_rotation';
  static const _actionAddReminder = 'add_reminder';
  static const _actionLogout = 'logout';
  static const _actionDeleteMyData = 'delete_my_data';
  static const _actionDeleteAccount = 'delete_account';
  static const _actionUpdateProfile = 'update_profile';
  static const _actionWaterGoal = 'water_goal';
  static const _actionPeriodSettings = 'period_settings';
  static const _actionAddMedication = 'add_medication';
  static const _actionAddGrocery = 'add_grocery';

  final Random _random = Random();

  UserModel? _user;
  bool _loading = true;
  bool _isLoggedIn = false;
  String? _startupIssue;
  bool _startingUp = false;
  bool _startupHydrated = false;

  List<Reminder> _reminders = [];
  List<Reminder> _pendingTasksCache = const [];
  List<Reminder> _completedTasksCache = const [];
  List<Reminder> _missedTasksCache = const [];
  int _overdueCountCache = 0;
  int _todayCountCache = 0;
  int _upcomingCountCache = 0;
  bool _loadingRems = false;
  final Set<String> _activeActions = <String>{};
  final Set<int> _busyReminderIds = <int>{};
  StreamSubscription<NotificationIntent>? _notificationIntentSubscription;
  int? _pendingNotificationTab;

  final List<ChatMessage> _messages = [];
  List<ChatMessage> _persistedChatSnapshot = const [];
  bool _chatLoading = false;
  bool _secretChatEnabled = false;
  bool _isOnline = true;
  bool _chatUsesBackupOnline = false;
  String? _chatReminderNotice;
  String? _lastChatError;
  bool _reminderAlertsEnabled = true;
  bool _waterRemindersEnabled = true;
  bool _medicineRemindersEnabled = true;
  bool _periodAlertsEnabled = true;
  bool _dailyQuotesEnabled = true;
  String _quoteRotation = 'daily';
  Locale _locale = const Locale('en');
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  String _sessionQuote = AppConstants.quotes.first;
  String _sessionWelcome = AppConstants.welcomeLines.first;
  List<String> _sessionPeriodTips = const [];
  List<String> _sessionCycleInsights = const [];
  List<String> _sessionWaterTips = const [];

  int _waterGlasses = 0;
  int _waterTarget = 8;
  List<WaterLogEntry> _waterLog = [];
  Map<String, int> _waterWeekly = {};

  String? _lastPeriodDate;
  int _cycleLength = 28;
  Map<String, dynamic> _periodInfoCache = const {'set': false};

  List<MedicationEntry> _medications = [];
  int _medicationLowStockCountCache = 0;
  int _medicationOutOfStockCountCache = 0;
  int _medicationTakenTodayCountCache = 0;
  List<GroceryEntry> _groceries = [];
  int _groceryUrgentCountCache = 0;
  int _groceryCollectedCountCache = 0;

  List<FeedItem> _feeds = [];
  bool _loadingFeeds = false;

  UserModel? get user => _user;
  bool get loading => _loading;
  bool get isLoggedIn => _isLoggedIn;
  String? get startupIssue => _startupIssue;
  List<Reminder> get reminders => _reminders;
  bool get loadingRems => _loadingRems;
  bool get savingReminder => _activeActions.contains(_actionAddReminder);
  List<Reminder> get pendingTasks => _pendingTasksCache;
  List<Reminder> get completedTasks => _completedTasksCache;
  List<Reminder> get missedTasks => _missedTasksCache;
  List<ChatMessage> get messages => List.unmodifiable(_messages);
  bool get chatLoading => _chatLoading;
  bool get secretChatEnabled => _secretChatEnabled;
  bool get isOnline => _isOnline;
  bool get chatUsesBackupOnline => _chatUsesBackupOnline;
  String? get chatReminderNotice => _chatReminderNotice;
  String? get lastChatError => _lastChatError;
  bool get reminderAlertsEnabled => _reminderAlertsEnabled;
  bool get waterRemindersEnabled => _waterRemindersEnabled;
  bool get medicineRemindersEnabled => _medicineRemindersEnabled;
  bool get periodAlertsEnabled => _periodAlertsEnabled;
  bool get dailyQuotesEnabled => _dailyQuotesEnabled;
  String get quoteRotation => _quoteRotation;
  Locale get locale => _locale;
  String get sessionQuote => _sessionQuote;
  String get sessionWelcome => _sessionWelcome;

  int get waterGlasses => _waterGlasses;
  int get waterTarget => _waterTarget;
  double get waterConsumedLiters => _waterGlasses * 0.25;
  double get waterTargetLiters => _waterTarget * 0.25;
  List<WaterLogEntry> get waterLog => List.unmodifiable(_waterLog);
  Map<String, int> get waterWeekly => Map.unmodifiable(_waterWeekly);

  String? get lastPeriodDate => _lastPeriodDate;
  int get cycleLength => _cycleLength;

  List<MedicationEntry> get medications => List.unmodifiable(_medications);
  List<GroceryEntry> get groceries => List.unmodifiable(_groceries);
  int get medicationLowStockCount => _medicationLowStockCountCache;
  int get medicationOutOfStockCount => _medicationOutOfStockCountCache;
  int get medicationTakenTodayCount => _medicationTakenTodayCountCache;
  int get groceryUrgentCount => _groceryUrgentCountCache;
  int get groceryCollectedCount => _groceryCollectedCountCache;

  List<FeedItem> get feeds => List.unmodifiable(_feeds);
  bool get loadingFeeds => _loadingFeeds;

  List<String> get randomPeriodTips => List.unmodifiable(_sessionPeriodTips);
  List<String> get randomCycleInsights =>
      List.unmodifiable(_sessionCycleInsights);
  List<String> get randomWaterTips => List.unmodifiable(_sessionWaterTips);

  int get overdueCount => _overdueCountCache;
  int get todayCount => _todayCountCache;
  int get upcomingCount => _upcomingCountCache;

  bool isReminderActionBusy(int id) => _busyReminderIds.contains(id);
  bool isActionBusy(String key) => _activeActions.contains(key);
  bool get savingProfile => isActionBusy(_actionUpdateProfile);
  bool get savingWaterGoal => isActionBusy(_actionWaterGoal);
  bool get savingPeriodSettings => isActionBusy(_actionPeriodSettings);
  bool get savingMedication => isActionBusy(_actionAddMedication);
  bool get savingGrocery => isActionBusy(_actionAddGrocery);
  bool get loggingOut => isActionBusy(_actionLogout);
  bool get deletingMyData => isActionBusy(_actionDeleteMyData);
  bool get deletingAccount => isActionBusy(_actionDeleteAccount);
  int? consumePendingNotificationTab() {
    final value = _pendingNotificationTab;
    _pendingNotificationTab = null;
    return value;
  }

  Future<T?> _runTrackedAction<T>(
    String key,
    Future<T> Function() action,
  ) async {
    if (_activeActions.contains(key)) {
      return null;
    }
    _activeActions.add(key);
    notifyListeners();
    try {
      return await action();
    } finally {
      _activeActions.remove(key);
      notifyListeners();
    }
  }

  Future<void> init() async {
    if (_startingUp || _startupHydrated) {
      return;
    }
    _startingUp = true;
    _startupIssue = null;
    _loading = true;
    notifyListeners();

    try {
      await ApiService().loadSession();
      final cachedUser = await ApiService().getCachedUser();
      if (cachedUser != null) {
        _user = cachedUser;
        _isLoggedIn = true;
      }
      await _loadLocalReminders();
      await _loadLocalWellness();
      await _loadLocalExtras();
      await _seedSessionContent();
      _startupHydrated = true;
    } catch (error, stackTrace) {
      _startupIssue =
          'Ahira could not load local app data cleanly. You can reopen the app and try again.';
      debugPrint('Startup failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    } finally {
      _loading = false;
      _startingUp = false;
      notifyListeners();
    }

    if (!_startupHydrated) {
      return;
    }

    unawaited(_finishStartupSideEffects());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_restoreSessionInBackground());
      unawaited(_syncNotificationsInBackground());
    });
  }

  Future<void> _finishStartupSideEffects() async {
    await _refreshConnectivitySafely();
    _listenToConnectivitySafely();
    try {
      await _consumePendingNotificationIntent();
    } catch (error, stackTrace) {
      debugPrint('Notification intent hydration skipped: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
    try {
      _bindNotificationIntents();
    } catch (error, stackTrace) {
      debugPrint('Notification intent binding skipped: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _syncNotificationsInBackground() async {
    try {
      if (_reminderAlertsEnabled) {
        await NotificationService.syncReminderNotifications(_reminders);
      } else {
        await NotificationService.clearReminderNotifications();
      }
      await NotificationService.syncWellnessNotifications(
        medications: _medications,
        groceries: _groceries,
        includeMedicineAlerts: _medicineRemindersEnabled,
      );
      if (_waterRemindersEnabled) {
        await NotificationService.syncWaterNotifications(
          currentGlasses: _waterGlasses,
          targetGlasses: _waterTarget,
        );
      } else {
        await NotificationService.clearWaterNotifications();
      }
      if (_periodAlertsEnabled) {
        await NotificationService.syncPeriodNotifications(
          lastPeriodDate: _lastPeriodDate,
          cycleLength: _cycleLength,
        );
      } else {
        await NotificationService.clearPeriodNotifications();
      }
    } catch (error, stackTrace) {
      debugPrint('Notification sync skipped during startup: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _restoreSessionInBackground() async {
    try {
      await ApiService().wakeServer().timeout(const Duration(seconds: 10));
    } catch (error, stackTrace) {
      debugPrint('Wake server skipped in background: $error');
      debugPrintStack(stackTrace: stackTrace);
    }

    try {
      final existingUser =
          await ApiService().getMe().timeout(const Duration(seconds: 8));
      if (existingUser != null) {
        _user = existingUser;
        _isLoggedIn = true;
        notifyListeners();
        await loadReminders(silent: true);
      }
    } catch (error, stackTrace) {
      debugPrint('Session restore skipped in background: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<String?> login(String email, String password) async {
    try {
      final data = await ApiService().login(email, password);
      _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      _isLoggedIn = true;
      _startupIssue = null;
      await loadReminders();
      notifyListeners();
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Login failed. Please try again.';
    }
  }

  Future<String?> register(String name, String email, String password) async {
    try {
      final data = await ApiService().register(name, email, password);
      _user = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      _isLoggedIn = true;
      _startupIssue = null;
      await loadReminders();
      notifyListeners();
      return null;
    } on ApiException catch (error) {
      return error.message;
    } catch (_) {
      return 'Registration failed. Please try again.';
    }
  }

  Future<void> logout() async {
    await _runTrackedAction<void>(_actionLogout, () async {
      await ApiService().logout();
      _user = null;
      _isLoggedIn = false;
      _reminders = [];
      _messages.clear();
      _persistedChatSnapshot = const [];
      _secretChatEnabled = false;
      await NotificationService.clearReminderNotifications();
      await _persistMessages();
      notifyListeners();
    });
  }

  Future<void> loadReminders({bool silent = false}) async {
    if (_loadingRems) {
      return;
    }
    if (!silent) {
      _loadingRems = true;
      notifyListeners();
    }
    try {
      _reminders = await ApiService().getReminders();
      _recomputeReminderDerivedState();
      await _persistRemindersCache();
      unawaited(_syncReminderNotificationsForCurrentState());
    } catch (_) {
      await _loadLocalReminders();
    } finally {
      _loadingRems = false;
      notifyListeners();
    }
  }

  Future<bool> addReminder({
    required String task,
    String? date,
    String? time,
    String priority = 'normal',
  }) async {
    if (_activeActions.contains(_actionAddReminder)) {
      return false;
    }
    _activeActions.add(_actionAddReminder);
    final optimistic = Reminder(
      id: -DateTime.now().microsecondsSinceEpoch,
      task: task,
      date: date,
      time: time,
      priority: priority,
      completed: 0,
    );
    _reminders = [optimistic, ..._reminders];
    _recomputeReminderDerivedState();
    notifyListeners();
    unawaited(_persistRemindersCache());
    unawaited(_syncReminderNotificationsForCurrentState());
    unawaited(() async {
      try {
        final ok = await ApiService().addReminder(
          task: task,
          date: date,
          time: time,
          priority: priority,
        );
        if (ok) {
          await loadReminders(silent: true);
        }
      } catch (_) {
        // Keep the optimistic local reminder when the backend call fails.
      } finally {
        _activeActions.remove(_actionAddReminder);
        notifyListeners();
      }
    }());
    return true;
  }

  Future<bool> updateReminder({
    required int id,
    required String task,
    String? date,
    String? time,
    String priority = 'normal',
  }) async {
    final index = _reminders.indexWhere((item) => item.id == id);
    if (index == -1) {
      return false;
    }
    final original = _reminders[index];
    _reminders[index] = original.copyWith(
      task: task,
      date: date,
      time: time,
      priority: priority,
    );
    _recomputeReminderDerivedState();
    notifyListeners();
    unawaited(_persistRemindersCache());
    unawaited(_syncReminderNotificationsForCurrentState());

    try {
      final updated = await ApiService().updateReminder(
        id: id,
        task: task,
        date: date,
        time: time,
        priority: priority,
        completed: original.completed,
      );
      if (updated) {
        unawaited(loadReminders(silent: true));
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  Future<void> deleteReminder(int id) async {
    if (_busyReminderIds.contains(id)) {
      return;
    }
    _busyReminderIds.add(id);
    notifyListeners();
    try {
      await ApiService().deleteReminder(id);
    } catch (_) {
      // Keep local operation resilient even if backend fails.
    } finally {
      _reminders.removeWhere((r) => r.id == id);
      _recomputeReminderDerivedState();
      await _persistRemindersCache();
      await _syncReminderNotificationsForCurrentState();
      _busyReminderIds.remove(id);
      notifyListeners();
    }
  }

  Future<void> toggleReminder(int id) async {
    if (_busyReminderIds.contains(id)) {
      return;
    }
    final index = _reminders.indexWhere((item) => item.id == id);
    if (index == -1) {
      return;
    }
    _busyReminderIds.add(id);
    final original = _reminders[index];
    final toggled = original.copyWith(completed: original.isDone ? 0 : 1);
    _reminders[index] = toggled;
    _recomputeReminderDerivedState();
    notifyListeners();
    try {
      await ApiService().toggleReminder(id);
    } catch (_) {
      // Keep optimistic state to avoid blocking UX.
    } finally {
      await _persistRemindersCache();
      await _syncReminderNotificationsForCurrentState();
      _busyReminderIds.remove(id);
      notifyListeners();
    }
  }

  Future<void> refreshTimeSensitiveState() async {
    await _loadLocalReminders();
    await _loadLocalWellness();
    _recomputeReminderDerivedState();
    notifyListeners();
  }

  Future<void> sendChat(String message) async {
    final outgoing = ChatMessage(role: 'user', content: message);
    _messages.add(outgoing);
    _chatLoading = true;
    _chatReminderNotice = null;
    _lastChatError = null;
    notifyListeners();

    final history = _messages.length > 20
        ? _messages.sublist(_messages.length - 20)
        : List<ChatMessage>.from(_messages);

    try {
      if (_secretChatEnabled) {
        final reply = ChatService().buildPrivateReply(
          userMessage: message,
          userName: _user?.name ?? 'there',
          history: history,
        );
        _messages.add(ChatMessage(role: 'assistant', content: reply));
        _chatUsesBackupOnline = false;
        return;
      }

      final reply = await ChatService().sendMessage(
        userMessage: message,
        userName: _user?.name ?? 'there',
        history: history,
        isOnline: _isOnline,
      );

      _messages.add(ChatMessage(role: 'assistant', content: reply.reply));
      _chatUsesBackupOnline = !reply.fromBackend && !reply.fromOfflineMode;

      final reminder = reply.reminder;
      if (reminder != null && reminder['task']?.isNotEmpty == true) {
        final saved = await addReminder(
          task: reminder['task']!,
          date: reminder['date'],
          time: reminder['time'],
        );
        if (saved) {
          _chatReminderNotice =
              '${reminder['task']} • ${reminder['date'] ?? ''} ${reminder['time'] ?? ''}'
                  .trim();
          await NotificationService.showImmediate(
            title: 'Reminder saved',
            body: _chatReminderNotice!,
          );
        }
      }
    } catch (_) {
      _lastChatError = 'Chat failed. Please retry.';
    } finally {
      _chatLoading = false;
      await _persistMessages();
      notifyListeners();
    }
  }

  Future<void> clearChat() async {
    _messages.clear();
    _chatReminderNotice = null;
    _lastChatError = null;
    if (_secretChatEnabled) {
      notifyListeners();
      return;
    }
    await _persistMessages();
    notifyListeners();
  }

  void clearChatNotice() {
    _chatReminderNotice = null;
    _lastChatError = null;
    notifyListeners();
  }

  Future<void> toggleSecretChat() async {
    final prefs = await SharedPreferences.getInstance();
    final nextEnabled = !_secretChatEnabled;
    if (nextEnabled) {
      _persistedChatSnapshot = List<ChatMessage>.from(_messages);
      _messages.clear();
      _chatReminderNotice = null;
      _lastChatError = null;
    } else {
      _messages
        ..clear()
        ..addAll(_persistedChatSnapshot);
      _chatReminderNotice = null;
      _lastChatError = null;
    }
    _secretChatEnabled = nextEnabled;
    await prefs.remove('secretChatEnabled');
    notifyListeners();
  }

  Future<void> closePrivateChatSession() async {
    if (!_secretChatEnabled) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    _messages
      ..clear()
      ..addAll(_persistedChatSnapshot);
    _secretChatEnabled = false;
    _chatLoading = false;
    _chatReminderNotice = null;
    _lastChatError = null;
    await prefs.remove('secretChatEnabled');
    notifyListeners();
  }

  Future<void> setReminderAlertsEnabled(bool value) async {
    _reminderAlertsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefReminderAlerts, value);
    if (value) {
      await _syncReminderNotificationsForCurrentState();
    } else {
      await NotificationService.clearReminderNotifications();
    }
    notifyListeners();
  }

  Future<void> setWaterRemindersEnabled(bool value) async {
    _waterRemindersEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefWaterReminders, value);
    if (value) {
      await NotificationService.syncWaterNotifications(
        currentGlasses: _waterGlasses,
        targetGlasses: _waterTarget,
      );
    } else {
      await NotificationService.clearWaterNotifications();
    }
    notifyListeners();
  }

  Future<void> setMedicineRemindersEnabled(bool value) async {
    _medicineRemindersEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefMedicineReminders, value);
    await NotificationService.syncWellnessNotifications(
      medications: _medications,
      groceries: _groceries,
      includeMedicineAlerts: value,
    );
    notifyListeners();
  }

  Future<void> setPeriodAlertsEnabled(bool value) async {
    _periodAlertsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefPeriodAlerts, value);
    if (value) {
      await NotificationService.syncPeriodNotifications(
        lastPeriodDate: _lastPeriodDate,
        cycleLength: _cycleLength,
      );
    } else {
      await NotificationService.clearPeriodNotifications();
    }
    notifyListeners();
  }

  Future<void> setDailyQuotesEnabled(bool value) async {
    _dailyQuotesEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefDailyQuotesEnabled, value);
    await _seedSessionContent();
    notifyListeners();
  }

  Future<void> setQuoteRotation(String value) async {
    final normalized = value == 'weekly' ? 'weekly' : 'daily';
    _quoteRotation = normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefQuoteRotation, normalized);
    await _seedSessionContent();
    notifyListeners();
  }

  Future<void> updateLocale(Locale locale) async {
    _locale = locale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_locale', locale.languageCode);
    notifyListeners();
  }

  Future<void> addWater() async {
    if (_waterGlasses >= _waterTarget) {
      return;
    }
    _waterGlasses++;
    final now = DateTime.now();
    final key =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final entry = WaterLogEntry(
      time:
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}',
      glass: _waterGlasses,
      amountMl: 250,
      timestamp: now.toIso8601String(),
    );
    _waterLog = [entry, ..._waterLog];
    _waterWeekly[key] = _waterGlasses;
    notifyListeners();
    unawaited(_persistWellnessInBackground());
    if (_waterRemindersEnabled) {
      unawaited(
        NotificationService.syncWaterNotifications(
          currentGlasses: _waterGlasses,
          targetGlasses: _waterTarget,
        ),
      );
    }
  }

  Future<void> removeWater() async {
    if (_waterGlasses <= 0) {
      return;
    }
    _waterGlasses--;
    if (_waterLog.isNotEmpty) {
      _waterLog = _waterLog.sublist(1);
    }
    final now = DateTime.now();
    final key =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _waterWeekly[key] = _waterGlasses;
    notifyListeners();
    unawaited(_persistWellnessInBackground());
    if (_waterRemindersEnabled) {
      unawaited(
        NotificationService.syncWaterNotifications(
          currentGlasses: _waterGlasses,
          targetGlasses: _waterTarget,
        ),
      );
    }
  }

  Future<void> resetWater() async {
    _waterGlasses = 0;
    _waterLog = [];
    final now = DateTime.now();
    final key =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _waterWeekly[key] = 0;
    notifyListeners();
    unawaited(_persistWellnessInBackground());
    if (_waterRemindersEnabled) {
      unawaited(
        NotificationService.syncWaterNotifications(
          currentGlasses: _waterGlasses,
          targetGlasses: _waterTarget,
        ),
      );
    }
  }

  Future<void> setWaterTargetGlasses(int target) async {
    if (target < 1 || target > 20) {
      return;
    }
    await _runTrackedAction<void>(_actionWaterGoal, () async {
      _waterTarget = target;
      await _persistWellness();
      if (_waterRemindersEnabled) {
        await NotificationService.syncWaterNotifications(
          currentGlasses: _waterGlasses,
          targetGlasses: _waterTarget,
        );
      } else {
        await NotificationService.clearWaterNotifications();
      }
      notifyListeners();
    });
  }

  Future<void> setWaterTargetLiters(double liters) async {
    if (liters <= 0) {
      return;
    }
    final glasses = (liters / 0.25).round().clamp(1, 20);
    await setWaterTargetGlasses(glasses);
  }

  Future<void> savePeriodDate(String date, {int? cycle}) async {
    await _runTrackedAction<void>(_actionPeriodSettings, () async {
      _lastPeriodDate = date;
      if (cycle != null) {
        _cycleLength = cycle;
      }
      _recomputePeriodInfoCache();
      notifyListeners();
      unawaited(_persistWellnessInBackground());
      if (_periodAlertsEnabled) {
        unawaited(
          NotificationService.syncPeriodNotifications(
            lastPeriodDate: _lastPeriodDate,
            cycleLength: _cycleLength,
          ),
        );
      } else {
        unawaited(NotificationService.clearPeriodNotifications());
      }
    });
  }

  List<MedicationEntry> medicationsForFilter(String filter) {
    if (filter == 'all') {
      return medications;
    }
    return _medications.where((item) {
      final frequencies =
          item.frequencies.isEmpty ? [item.frequency] : item.frequencies;
      return frequencies.contains(filter);
    }).toList();
  }

  Future<void> addMedicationEntry({
    required String name,
    int? dose,
    required int stock,
    String? time,
    required String frequency,
    List<String>? frequencies,
    required bool combination,
    required String priority,
    required String notes,
    String? lastTakenOn,
    String? lastSkippedOn,
  }) async {
    if (_activeActions.contains(_actionAddMedication)) {
      return;
    }
    final emojiByFrequency = {
      'morning': '💊',
      'afternoon': '🩺',
      'evening': '🌙',
      'weekly': '📅',
    };
    final rawFrequencies = (frequencies == null || frequencies.isEmpty)
        ? [frequency]
        : frequencies;
    final normalizedFrequencies = rawFrequencies
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();
    final safeFrequencies = normalizedFrequencies.isEmpty
        ? ['morning']
        : combination
            ? normalizedFrequencies.take(2).toList()
            : [normalizedFrequencies.first];
    final primaryFrequency = safeFrequencies.first;
    final item = MedicationEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      dose: dose,
      stock: stock,
      originalStock: stock,
      time: time,
      frequency: primaryFrequency,
      frequencies: safeFrequencies,
      combination: combination,
      priority: priority,
      notes: notes.trim(),
      taken: false,
      lastTakenOn: lastTakenOn,
      lastSkippedOn: lastSkippedOn,
      emoji: emojiByFrequency[primaryFrequency] ?? '💊',
      addedDate: DateTime.now().toIso8601String(),
    );
    await _runTrackedAction<void>(_actionAddMedication, () async {
      _medications = [..._medications, item];
      _recomputeWellnessDerivedState();
      notifyListeners();
      unawaited(_persistWellnessInBackground());
      unawaited(_syncWellnessNotificationsInBackground());
    });
  }

  Future<void> updateMedicationEntry({
    required String id,
    required String name,
    int? dose,
    required int stock,
    String? time,
    required String frequency,
    List<String>? frequencies,
    required bool combination,
    required String priority,
    required String notes,
    String? lastTakenOn,
    String? lastSkippedOn,
  }) async {
    final index = _medications.indexWhere((item) => item.id == id);
    if (index == -1) {
      return;
    }
    final rawFrequencies = (frequencies == null || frequencies.isEmpty)
        ? [frequency]
        : frequencies;
    final normalizedFrequencies = rawFrequencies
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();
    final safeFrequencies = normalizedFrequencies.isEmpty
        ? ['morning']
        : combination
            ? normalizedFrequencies.take(2).toList()
            : [normalizedFrequencies.first];
    final primaryFrequency = safeFrequencies.first;
    final emojiByFrequency = {
      'morning': 'ðŸ’Š',
      'afternoon': 'ðŸ©º',
      'evening': 'ðŸŒ™',
      'weekly': 'ðŸ“…',
    };
    final current = _medications[index];
    _medications[index] = current.copyWith(
      name: name,
      dose: dose,
      stock: stock,
      originalStock: max(current.originalStock, stock),
      time: time,
      frequency: primaryFrequency,
      frequencies: safeFrequencies,
      combination: combination,
      priority: priority,
      notes: notes.trim(),
      lastTakenOn: lastTakenOn,
      lastSkippedOn: lastSkippedOn,
      emoji: emojiByFrequency[primaryFrequency] ?? current.emoji,
    );
    _recomputeWellnessDerivedState();
    notifyListeners();
    unawaited(_persistWellnessInBackground());
    unawaited(_syncWellnessNotificationsInBackground());
  }

  Future<void> toggleMedicationTaken(String id) async {
    final todayKey = _dateKey(DateTime.now());
    _medications = _medications.map((item) {
      if (item.id != id) {
        return item;
      }
      final nextTaken = !item.taken;
      final nextStock = nextTaken
          ? max(0, item.stock - 1)
          : min(item.originalStock, item.stock + 1);
      return item.copyWith(
        taken: nextTaken,
        stock: nextStock,
        lastTakenOn: nextTaken ? todayKey : null,
        lastSkippedOn: nextTaken ? null : item.lastSkippedOn,
      );
    }).toList();
    _recomputeWellnessDerivedState();
    notifyListeners();
    unawaited(_persistWellnessInBackground());
    unawaited(_syncWellnessNotificationsInBackground());
  }

  Future<void> markMedicationTakenFromNotification(String id) async {
    final todayKey = _dateKey(DateTime.now());
    _medications = _medications.map((item) {
      if (item.id != id) {
        return item;
      }
      if (item.lastTakenOn == todayKey && item.taken) {
        return item.copyWith(lastSkippedOn: null);
      }
      return item.copyWith(
        taken: true,
        stock:
            item.lastTakenOn == todayKey ? item.stock : max(0, item.stock - 1),
        lastTakenOn: todayKey,
        lastSkippedOn: null,
      );
    }).toList();
    _recomputeWellnessDerivedState();
    notifyListeners();
    await _persistWellness();
    await _syncWellnessNotificationsInBackground();
  }

  Future<void> skipMedicationForToday(String id) async {
    final todayKey = _dateKey(DateTime.now());
    _medications = _medications.map((item) {
      if (item.id != id) {
        return item;
      }
      return item.copyWith(
        taken: false,
        lastSkippedOn: todayKey,
      );
    }).toList();
    _recomputeWellnessDerivedState();
    notifyListeners();
    await _persistWellness();
    await _syncWellnessNotificationsInBackground();
  }

  Future<void> deleteMedication(String id) async {
    _medications = _medications.where((item) => item.id != id).toList();
    _recomputeWellnessDerivedState();
    notifyListeners();
    unawaited(_persistWellnessInBackground());
    unawaited(_syncWellnessNotificationsInBackground());
  }

  List<GroceryEntry> groceriesForCategory(String filter) {
    if (filter == 'all') {
      return groceries;
    }
    return _groceries.where((item) => item.category == filter).toList();
  }

  Future<void> addGroceryEntry({
    required String name,
    required int quantity,
    required String unit,
    required String category,
    required String urgency,
    String? deadline,
    String reminderCadence = 'daily_once',
    int? customIntervalHours,
    required String notes,
  }) async {
    if (_activeActions.contains(_actionAddGrocery)) {
      return;
    }
    final emojiByCategory = {
      'veggies': '🥕',
      'dairy': '🥛',
      'snacks': '🍪',
      'other': '📦',
    };
    final item = GroceryEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      quantity: quantity,
      unit: unit,
      category: category,
      urgency: urgency,
      deadline: deadline,
      reminderCadence: reminderCadence,
      customIntervalHours: customIntervalHours,
      notes: notes.trim(),
      checked: false,
      emoji: emojiByCategory[category] ?? '🛒',
      addedDate: DateTime.now().toIso8601String(),
    );
    await _runTrackedAction<void>(_actionAddGrocery, () async {
      _groceries = [..._groceries, item];
      _recomputeWellnessDerivedState();
      notifyListeners();
      unawaited(_persistWellnessInBackground());
      unawaited(_syncWellnessNotificationsInBackground());
    });
  }

  Future<void> updateGroceryEntry({
    required String id,
    required String name,
    required int quantity,
    required String unit,
    required String category,
    required String urgency,
    String? deadline,
    String reminderCadence = 'daily_once',
    int? customIntervalHours,
    required String notes,
  }) async {
    final index = _groceries.indexWhere((item) => item.id == id);
    if (index == -1) {
      return;
    }
    final emojiByCategory = {
      'veggies': 'ðŸ¥•',
      'dairy': 'ðŸ¥›',
      'snacks': 'ðŸª',
      'other': 'ðŸ“¦',
    };
    final current = _groceries[index];
    _groceries[index] = current.copyWith(
      name: name,
      quantity: quantity,
      unit: unit,
      category: category,
      urgency: urgency,
      deadline: deadline,
      reminderCadence: reminderCadence,
      customIntervalHours: customIntervalHours,
      notes: notes.trim(),
      emoji: emojiByCategory[category] ?? current.emoji,
    );
    _recomputeWellnessDerivedState();
    notifyListeners();
    unawaited(_persistWellnessInBackground());
    unawaited(_syncWellnessNotificationsInBackground());
  }

  Future<void> toggleGroceryChecked(String id) async {
    _groceries = _groceries
        .map((item) =>
            item.id == id ? item.copyWith(checked: !item.checked) : item)
        .toList();
    _recomputeWellnessDerivedState();
    notifyListeners();
    unawaited(_persistWellnessInBackground());
    unawaited(_syncWellnessNotificationsInBackground());
  }

  Future<void> markGroceryPurchasedFromNotification(String id) async {
    _groceries = _groceries
        .map((item) => item.id == id ? item.copyWith(checked: true) : item)
        .toList();
    _recomputeWellnessDerivedState();
    notifyListeners();
    await _persistWellness();
    await _syncWellnessNotificationsInBackground();
  }

  Future<void> deleteGrocery(String id) async {
    _groceries = _groceries.where((item) => item.id != id).toList();
    _recomputeWellnessDerivedState();
    notifyListeners();
    unawaited(_persistWellnessInBackground());
    unawaited(_syncWellnessNotificationsInBackground());
  }

  Future<void> loadFeeds({bool silent = false}) async {
    if (!silent) {
      _loadingFeeds = true;
      notifyListeners();
    }
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString('feeds_cache');
    if (cached != null && cached.isNotEmpty && _feeds.isEmpty) {
      try {
        final decoded = jsonDecode(cached) as List<dynamic>;
        _feeds = decoded
            .whereType<Map<String, dynamic>>()
            .map(FeedItem.fromJson)
            .toList();
      } catch (_) {}
    }
    try {
      final fresh = await ApiService().getFeeds();
      _feeds = fresh;
      await prefs.setString(
        'feeds_cache',
        jsonEncode(_feeds.map((item) => item.toJson()).toList()),
      );
    } catch (_) {
      // Keep cached feeds silently.
    } finally {
      _loadingFeeds = false;
      notifyListeners();
    }
  }

  Future<void> updateProfile(String name) async {
    final trimmed = name.trim();
    if (_user == null || trimmed.isEmpty) {
      return;
    }
    await _runTrackedAction<void>(_actionUpdateProfile, () async {
      await ApiService().updateProfile(name: trimmed);
      _user = UserModel(name: trimmed, email: _user!.email);
      notifyListeners();
    });
  }

  Future<void> updateProfileDetails({
    required String name,
    required String email,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();
    if (trimmedName.isEmpty || trimmedEmail.isEmpty) {
      return;
    }
    await _runTrackedAction<void>(_actionUpdateProfile, () async {
      await ApiService().updateProfile(name: trimmedName, email: trimmedEmail);
      _user = UserModel(name: trimmedName, email: trimmedEmail);
      notifyListeners();
    });
  }

  Future<void> deleteMyData() async {
    await _runTrackedAction<void>(_actionDeleteMyData, () async {
      await ApiService().deleteMyData();
      _reminders = [];
      _messages.clear();
      _persistedChatSnapshot = const [];
      _secretChatEnabled = false;
      _medications = [];
      _groceries = [];
      _waterLog = [];
      _waterWeekly = {};
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('medications_json');
      await prefs.remove('groceries_json');
      await prefs.remove('water_log_json');
      await prefs.remove('water_weekly_json');
      await prefs.remove('chat_messages');
      await prefs.remove(AppConstants.localRemindersKey);
      await prefs.remove('feeds_cache');
      await prefs.remove('feeds_remote_cache_v2');
      await prefs.remove('feeds_user_posts_v2');
      await prefs.remove('feeds_liked_ids_v2');
      await prefs.remove('feeds_bookmarked_ids_v2');
      await prefs.remove('feeds_remote_cache_v3');
      await prefs.remove('feeds_user_posts_v3');
      await prefs.remove('feeds_liked_ids_v3');
      await prefs.remove('feeds_bookmarked_ids_v3');
      await prefs.remove('feeds_comments_cache_v1');
      await prefs.remove('feeds_ai_generation_last_date_v1');
      await NotificationService.clearReminderNotifications();
      await NotificationService.clearWaterNotifications();
      await NotificationService.clearPeriodNotifications();
      notifyListeners();
    });
  }

  Future<void> deleteAccount() async {
    await _runTrackedAction<void>(_actionDeleteAccount, () async {
      await ApiService().deleteAccount();
      _user = null;
      _isLoggedIn = false;
      _reminders = [];
      _messages.clear();
      _persistedChatSnapshot = const [];
      _secretChatEnabled = false;
      _medications = [];
      _groceries = [];
      notifyListeners();
    });
  }

  Map<String, dynamic> get periodInfo => _periodInfoCache;

  Future<void> _consumePendingNotificationIntent() async {
    final intent = await NotificationService.consumePendingIntent();
    if (intent == null) {
      return;
    }
    _applyNotificationIntent(intent);
  }

  void _bindNotificationIntents() {
    _notificationIntentSubscription?.cancel();
    _notificationIntentSubscription =
        NotificationService.intentsStream.listen(_applyNotificationIntent);
  }

  void _applyNotificationIntent(NotificationIntent intent) {
    if (intent.tabIndex != null) {
      _pendingNotificationTab = intent.tabIndex;
    }

    if (intent.type == NotificationIntentType.reminderDone &&
        intent.reminderId != null) {
      final index =
          _reminders.indexWhere((item) => item.id == intent.reminderId);
      if (index != -1) {
        _reminders[index] = _reminders[index].copyWith(completed: 1);
        _recomputeReminderDerivedState();
        unawaited(_persistRemindersCache());
        unawaited(_syncReminderNotificationsForCurrentState());
        notifyListeners();
      }
    }

    if (intent.type == NotificationIntentType.waterLogged ||
        intent.type == NotificationIntentType.medicineUpdated ||
        intent.type == NotificationIntentType.groceryUpdated ||
        intent.type == NotificationIntentType.reminderRepeated) {
      unawaited(_reloadWellnessSnapshotFromStorage());
      if (intent.type == NotificationIntentType.reminderRepeated) {
        unawaited(_loadLocalRemindersAndNotify());
      }
    }
  }

  Future<void> _loadLocalRemindersAndNotify() async {
    await _loadLocalReminders();
    notifyListeners();
  }

  DateTime? _scheduledReminderAt(Reminder reminder) {
    final date = reminder.date;
    if (date == null || date.isEmpty) {
      return null;
    }
    final parsedDate = DateTime.tryParse(date);
    if (parsedDate == null) {
      return null;
    }
    final time = reminder.time;
    if (time == null || time.isEmpty) {
      return DateTime(
          parsedDate.year, parsedDate.month, parsedDate.day, 23, 59);
    }
    final parts = time.split(':');
    if (parts.length != 2) {
      return DateTime(
          parsedDate.year, parsedDate.month, parsedDate.day, 23, 59);
    }
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null || minute == null) {
      return DateTime(
          parsedDate.year, parsedDate.month, parsedDate.day, 23, 59);
    }
    return DateTime(
        parsedDate.year, parsedDate.month, parsedDate.day, hour, minute);
  }

  bool _isReminderMissed(Reminder reminder, DateTime now) {
    if (reminder.completed == 1) {
      return false;
    }
    final scheduledAt = _scheduledReminderAt(reminder);
    return scheduledAt != null && scheduledAt.isBefore(now);
  }

  void _recomputeReminderDerivedState() {
    final pending = <Reminder>[];
    final completed = <Reminder>[];
    final missed = <Reminder>[];
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);
    final todayKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    var overdue = 0;
    var today = 0;
    var upcoming = 0;

    for (final reminder in _reminders) {
      if (reminder.completed == 1) {
        completed.add(reminder);
        continue;
      }

      if (_isReminderMissed(reminder, now)) {
        missed.add(reminder);
        continue;
      }

      pending.add(reminder);
      if (reminder.date == null) {
        continue;
      }

      if (reminder.date == todayKey) {
        today++;
        continue;
      }

      final parsed = DateTime.tryParse(reminder.date!);
      if (parsed == null) {
        continue;
      }
      final reminderDay = DateTime(parsed.year, parsed.month, parsed.day);
      if (reminderDay.isBefore(midnight)) {
        overdue++;
      } else if (reminder.date != todayKey) {
        upcoming++;
      }
    }

    _pendingTasksCache = List<Reminder>.unmodifiable(pending);
    _completedTasksCache = List<Reminder>.unmodifiable(completed);
    _missedTasksCache = List<Reminder>.unmodifiable(missed);
    _overdueCountCache = overdue;
    _todayCountCache = today;
    _upcomingCountCache = upcoming;
  }

  void _recomputeWellnessDerivedState() {
    final todayKey = _dateKey(DateTime.now());
    var medicationLowStock = 0;
    var medicationOutOfStock = 0;
    var medicationTakenToday = 0;
    for (final item in _medications) {
      if (item.stock == 0) {
        medicationOutOfStock++;
      } else if (item.stock <= 5) {
        medicationLowStock++;
      }
      if (item.taken && item.lastTakenOn == todayKey) {
        medicationTakenToday++;
      }
    }

    var groceryUrgent = 0;
    var groceryCollected = 0;
    for (final item in _groceries) {
      if (item.checked) {
        groceryCollected++;
      } else if (item.urgency == 'urgent') {
        groceryUrgent++;
      }
    }

    _medicationLowStockCountCache = medicationLowStock;
    _medicationOutOfStockCountCache = medicationOutOfStock;
    _medicationTakenTodayCountCache = medicationTakenToday;
    _groceryUrgentCountCache = groceryUrgent;
    _groceryCollectedCountCache = groceryCollected;
    _recomputePeriodInfoCache();
  }

  void _recomputePeriodInfoCache() {
    if (_lastPeriodDate == null) {
      _periodInfoCache = const {'set': false};
      return;
    }

    final start = DateTime.tryParse(_lastPeriodDate!);
    if (start == null) {
      _periodInfoCache = const {'set': false};
      return;
    }

    final today = DateTime.now();
    final daysSince = today.difference(start).inDays;
    final dayInCycle = daysSince % _cycleLength;
    final remaining = _cycleLength - dayInCycle;
    final nextDate = today.add(Duration(days: remaining));
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    String phase;
    String emoji;
    if (dayInCycle <= 5) {
      phase = 'Menstrual Phase';
      emoji = 'ðŸŒ¸';
    } else if (dayInCycle <= 13) {
      phase = 'Follicular Phase';
      emoji = 'ðŸŒ±';
    } else if (dayInCycle <= 16) {
      phase = 'Ovulation Phase';
      emoji = 'â­';
    } else {
      phase = 'Luteal Phase';
      emoji = 'ðŸŒ™';
    }

    _periodInfoCache = {
      'set': true,
      'remaining': remaining,
      'dayInCycle': dayInCycle + 1,
      'phase': phase,
      'emoji': emoji,
      'nextDate':
          '${nextDate.day} ${months[nextDate.month - 1]} ${nextDate.year}',
      'progress': dayInCycle / _cycleLength,
      'cycle': _cycleLength,
    };
  }

  Future<void> _loadLocalReminders() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(AppConstants.localRemindersKey);
    if (raw == null || raw.isEmpty) {
      return;
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      _reminders = decoded
          .whereType<Map<String, dynamic>>()
          .map(Reminder.fromJson)
          .toList();
      _recomputeReminderDerivedState();
    } catch (_) {}
  }

  Future<void> _persistRemindersCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.localRemindersKey,
      jsonEncode(_reminders
          .map((item) => {
                'id': item.id,
                'task': item.task,
                'date': item.date,
                'time': item.time,
                'priority': item.priority,
                'completed': item.completed,
              })
          .toList()),
    );
  }

  Future<void> _syncReminderNotificationsForCurrentState() async {
    if (_reminderAlertsEnabled) {
      await NotificationService.syncReminderNotifications(_reminders);
    } else {
      await NotificationService.clearReminderNotifications();
    }
  }

  Future<void> _loadLocalWellness() async {
    final prefs = await SharedPreferences.getInstance();
    _waterGlasses = prefs.getInt('water') ?? 0;
    _waterTarget = prefs.getInt('waterTarget') ?? 8;
    _lastPeriodDate = prefs.getString('lastPeriodDate');
    _cycleLength = prefs.getInt('cycleLength') ?? 28;

    _waterLog = _decodeWaterLog(prefs.getString('water_log_json'));
    _waterWeekly = _decodeWeekly(prefs.getString('water_weekly_json'));
    _medications = _decodeMedications(
      prefs.getString('medications_json'),
      prefs.getStringList('medications'),
    );
    _normalizeMedicationDailyState();
    _groceries = _decodeGroceries(
      prefs.getString('groceries_json'),
      prefs.getStringList('groceries'),
    );
    _recomputeWellnessDerivedState();
  }

  Future<void> _reloadWellnessSnapshotFromStorage() async {
    await _loadLocalWellness();
    notifyListeners();
  }

  Future<void> _loadLocalExtras() async {
    final prefs = await SharedPreferences.getInstance();
    _secretChatEnabled = false;
    _reminderAlertsEnabled = prefs.getBool(_prefReminderAlerts) ?? true;
    _waterRemindersEnabled = prefs.getBool(_prefWaterReminders) ?? true;
    _medicineRemindersEnabled = prefs.getBool(_prefMedicineReminders) ?? true;
    _periodAlertsEnabled = prefs.getBool(_prefPeriodAlerts) ?? true;
    _dailyQuotesEnabled = prefs.getBool(_prefDailyQuotesEnabled) ?? true;
    _quoteRotation =
        prefs.getString(_prefQuoteRotation) == 'weekly' ? 'weekly' : 'daily';
    _locale = Locale(prefs.getString('app_locale') ?? 'en');
    _messages
      ..clear()
      ..addAll(
        _decodeMessages(prefs.getStringList('chat_messages') ?? const []),
      );
    _persistedChatSnapshot = List<ChatMessage>.from(_messages);
    await prefs.remove('secretChatEnabled');
  }

  Future<void> _persistWellness() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('water', _waterGlasses);
    await prefs.setInt('waterTarget', _waterTarget);
    if (_lastPeriodDate != null) {
      await prefs.setString('lastPeriodDate', _lastPeriodDate!);
    }
    await prefs.setInt('cycleLength', _cycleLength);
    await prefs.setString(
      'water_log_json',
      jsonEncode(_waterLog.map((item) => item.toJson()).toList()),
    );
    await prefs.setString('water_weekly_json', jsonEncode(_waterWeekly));
    await prefs.setString(
      'medications_json',
      jsonEncode(_medications.map((item) => item.toJson()).toList()),
    );
    await prefs.setString(
      'groceries_json',
      jsonEncode(_groceries.map((item) => item.toJson()).toList()),
    );
  }

  Future<void> _persistWellnessInBackground() async {
    try {
      await _persistWellness();
    } catch (error, stackTrace) {
      debugPrint('Wellness persistence skipped: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _syncWellnessNotificationsInBackground() async {
    try {
      await NotificationService.syncWellnessNotifications(
        medications: _medications,
        groceries: _groceries,
        includeMedicineAlerts: _medicineRemindersEnabled,
      );
    } catch (error, stackTrace) {
      debugPrint('Wellness notification sync skipped: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> _seedSessionContent() async {
    final prefs = await SharedPreferences.getInstance();
    if (_dailyQuotesEnabled) {
      _sessionQuote = _pickRotatingQuote(AppConstants.quotes);
    } else {
      _sessionQuote = '';
    }
    _sessionWelcome = _pickFreshFrom(
      values: AppConstants.welcomeLines,
      prefs: prefs,
      prefsKey: _sessionWelcomeIndexKey,
    );
    _sessionPeriodTips = _pickMany(AppConstants.periodTips, 4);
    _sessionCycleInsights = _pickMany(AppConstants.cycleInsights, 3);
    _sessionWaterTips = _pickMany(AppConstants.waterTips, 4);
  }

  String _pickRotatingQuote(List<String> values) {
    if (values.isEmpty) {
      return '';
    }
    final now = DateTime.now().toUtc();
    final rotationSpanDays = _quoteRotation == 'weekly' ? 7 : 1;
    final indexSeed =
        now.difference(DateTime.utc(2026, 1, 1)).inDays ~/ rotationSpanDays;
    final index = indexSeed.abs() % values.length;
    return values[index];
  }

  String _pickFreshFrom({
    required List<String> values,
    required SharedPreferences prefs,
    required String prefsKey,
  }) {
    if (values.isEmpty) {
      return '';
    }
    if (values.length == 1) {
      return values.first;
    }

    final previousIndex = prefs.getInt(prefsKey);
    var nextIndex = _random.nextInt(values.length);
    if (previousIndex != null &&
        previousIndex >= 0 &&
        previousIndex < values.length) {
      while (nextIndex == previousIndex) {
        nextIndex = _random.nextInt(values.length);
      }
    }
    unawaited(prefs.setInt(prefsKey, nextIndex));
    return values[nextIndex];
  }

  List<String> _pickMany(List<String> values, int count) {
    if (values.isEmpty) {
      return const [];
    }
    final shuffled = [...values]..shuffle();
    return shuffled.take(min(count, shuffled.length)).toList();
  }

  List<ChatMessage> _decodeMessages(List<String> rawMessages) {
    return rawMessages
        .map((entry) {
          try {
            final decoded = jsonDecode(entry) as Map<String, dynamic>;
            return ChatMessage.fromJson(decoded);
          } catch (_) {
            return null;
          }
        })
        .whereType<ChatMessage>()
        .toList();
  }

  List<WaterLogEntry> _decodeWaterLog(String? raw) {
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(WaterLogEntry.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Map<String, int> _decodeWeekly(String? raw) {
    if (raw == null || raw.isEmpty) {
      return {};
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(key, int.tryParse(value.toString()) ?? 0),
      );
    } catch (_) {
      return {};
    }
  }

  List<MedicationEntry> _decodeMedications(
    String? raw,
    List<String>? legacy,
  ) {
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(MedicationEntry.fromJson)
            .toList();
      } catch (_) {}
    }
    final legacyItems = legacy ?? const <String>[];
    return legacyItems
        .map(
          (name) => MedicationEntry(
            id: name,
            name: name,
            stock: 1,
            originalStock: 1,
            time: null,
            frequency: 'morning',
            combination: false,
            priority: 'normal',
            notes: '',
            taken: false,
            lastTakenOn: null,
            lastSkippedOn: null,
            emoji: '💊',
            addedDate: '',
          ),
        )
        .toList();
  }

  List<GroceryEntry> _decodeGroceries(
    String? raw,
    List<String>? legacy,
  ) {
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(GroceryEntry.fromJson)
            .toList();
      } catch (_) {}
    }
    final legacyItems = legacy ?? const <String>[];
    return legacyItems
        .map(
          (name) => GroceryEntry(
            id: name,
            name: name,
            quantity: 1,
            unit: 'pcs',
            category: 'other',
            urgency: 'normal',
            reminderCadence: 'daily_once',
            notes: '',
            checked: false,
            emoji: '🛒',
            addedDate: '',
          ),
        )
        .toList();
  }

  void _normalizeMedicationDailyState() {
    final todayKey = _dateKey(DateTime.now());
    _medications = _medications
        .map((item) => item.copyWith(taken: item.lastTakenOn == todayKey))
        .toList(growable: false);
  }

  String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  Future<void> _persistMessages() async {
    if (_secretChatEnabled) {
      return;
    }
    _persistedChatSnapshot = List<ChatMessage>.from(_messages);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'chat_messages',
      _messages.map((message) => jsonEncode(message.toJson())).toList(),
    );
  }

  void handleLifecycleState(AppLifecycleState state) {
    if (!_secretChatEnabled) {
      return;
    }
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(closePrivateChatSession());
    }
  }

  Future<void> _refreshConnectivity() async {
    final results = await Connectivity().checkConnectivity();
    _isOnline = !results.contains(ConnectivityResult.none);
  }

  Future<void> _refreshConnectivitySafely() async {
    try {
      await _refreshConnectivity();
    } catch (error, stackTrace) {
      debugPrint('Connectivity check skipped: $error');
      debugPrintStack(stackTrace: stackTrace);
      _isOnline = true;
    }
  }

  void _listenToConnectivity() {
    _connectivitySubscription?.cancel();
    _connectivitySubscription =
        Connectivity().onConnectivityChanged.listen((results) {
      final nextOnline = !results.contains(ConnectivityResult.none);
      if (_isOnline != nextOnline) {
        _isOnline = nextOnline;
        notifyListeners();
      }
    });
  }

  void _listenToConnectivitySafely() {
    try {
      _listenToConnectivity();
    } catch (error, stackTrace) {
      debugPrint('Connectivity listener skipped: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _notificationIntentSubscription?.cancel();
    super.dispose();
  }
}
