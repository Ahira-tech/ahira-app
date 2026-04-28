import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import '../models/reminder.dart';
import '../services/api_service.dart';
import '../services/chat_service.dart';
import '../core/constants.dart';
import 'dart:math';

class AppProvider extends ChangeNotifier {
  // Auth
  UserModel? _user;
  bool _loading    = true;
  bool _isLoggedIn = false;
  UserModel?  get user       => _user;
  bool        get loading    => _loading;
  bool        get isLoggedIn => _isLoggedIn;

  // Reminders
  List<Reminder> _reminders   = [];
  bool           _loadingRems = false;
  List<Reminder> get reminders      => _reminders;
  bool           get loadingRems    => _loadingRems;
  List<Reminder> get pendingTasks   => _reminders.where((r) => r.completed == 0).toList();
  List<Reminder> get completedTasks => _reminders.where((r) => r.completed == 1).toList();

  int get overdueCount {
    final today = DateTime.now();
    final t     = DateTime(today.year, today.month, today.day);
    return _reminders.where((r) {
      if (r.completed == 1 || r.date == null) return false;
      final d = DateTime.tryParse(r.date!);
      return d != null && d.isBefore(t);
    }).length;
  }

  int get todayCount {
    final today  = DateTime.now();
    final ts     = '${today.year}-${today.month.toString().padLeft(2,'0')}-${today.day.toString().padLeft(2,'0')}';
    return _reminders.where((r) => r.completed == 0 && r.date == ts).length;
  }

  int get upcomingCount {
    final today = DateTime.now();
    final t     = DateTime(today.year, today.month, today.day);
    return _reminders.where((r) {
      if (r.completed == 1 || r.date == null) return false;
      final d = DateTime.tryParse(r.date!);
      return d != null && !d.isBefore(t) && r.date != '${t.year}-${t.month.toString().padLeft(2,'0')}-${t.day.toString().padLeft(2,'0')}';
    }).length;
  }

  // Chat
  final List<ChatMessage> _messages = [];
  bool _chatLoading = false;
  List<ChatMessage> get messages    => List.unmodifiable(_messages);
  bool              get chatLoading => _chatLoading;

  // Wellness
  int     _waterGlasses  = 0;
  int     _waterTarget   = 8;
  String? _lastPeriodDate;
  int     _cycleLength   = 28;
  int     get waterGlasses    => _waterGlasses;
  int     get waterTarget     => _waterTarget;
  String? get lastPeriodDate  => _lastPeriodDate;
  int     get cycleLength     => _cycleLength;

  // Content helpers
  String get dailyQuote {
    final day = DateTime.now().difference(DateTime(DateTime.now().year, 1, 1)).inDays;
    return AppConstants.quotes[day % AppConstants.quotes.length];
  }

  String get randomWelcome {
    return AppConstants.welcomeLines[Random().nextInt(AppConstants.welcomeLines.length)];
  }

  // ── Init ──────────────────────────────────────────────────

  Future<void> init() async {
    _loading = true;
    notifyListeners();
    await ApiService().loadSession();
    await _loadLocalWellness();
    final u = await ApiService().getMe();
    if (u != null) {
      _user       = u;
      _isLoggedIn = true;
      await loadReminders();
    }
    _loading = false;
    notifyListeners();
  }

  // ── Auth ──────────────────────────────────────────────────

  Future<String?> login(String email, String password) async {
    final data = await ApiService().login(email, password);
    if (data['status'] == 'ok') {
      _user       = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      _isLoggedIn = true;
      await loadReminders();
      notifyListeners();
      return null;
    }
    return data['message'] as String? ?? 'Login failed';
  }

  Future<String?> register(String name, String email, String password) async {
    final data = await ApiService().register(name, email, password);
    if (data['status'] == 'ok') {
      _user       = UserModel.fromJson(data['user'] as Map<String, dynamic>);
      _isLoggedIn = true;
      notifyListeners();
      return null;
    }
    return data['message'] as String? ?? 'Registration failed';
  }

  Future<void> logout() async {
    await ApiService().logout();
    _user       = null;
    _isLoggedIn = false;
    _reminders  = [];
    _messages.clear();
    notifyListeners();
  }

  // ── Reminders ─────────────────────────────────────────────

  Future<void> loadReminders() async {
    _loadingRems = true;
    notifyListeners();
    _reminders   = await ApiService().getReminders();
    _loadingRems = false;
    notifyListeners();
  }

  Future<bool> addReminder({required String task, String? date, String? time, String priority = 'normal'}) async {
    final ok = await ApiService().addReminder(task: task, date: date, time: time, priority: priority);
    if (ok) await loadReminders();
    return ok;
  }

  Future<void> deleteReminder(int id) async {
    await ApiService().deleteReminder(id);
    _reminders.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  Future<void> toggleReminder(int id) async {
    await ApiService().toggleReminder(id);
    await loadReminders();
  }

  // ── Chat ──────────────────────────────────────────────────

  Future<void> sendChat(String message) async {
    _messages.add(ChatMessage(role: 'user', content: message));
    _chatLoading = true;
    notifyListeners();

    final history = _messages.length > 20 ? _messages.sublist(_messages.length - 20) : List<ChatMessage>.from(_messages);
    final reply   = await ChatService().sendMessage(
      userMessage: message,
      userName:    _user?.name ?? 'there',
      history:     history,
    );

    _messages.add(ChatMessage(role: 'assistant', content: reply));
    _chatLoading = false;
    notifyListeners();
  }

  // ── Wellness ──────────────────────────────────────────────

  Future<void> _loadLocalWellness() async {
    final p         = await SharedPreferences.getInstance();
    _waterGlasses   = p.getInt('water')          ?? 0;
    _waterTarget    = p.getInt('waterTarget')     ?? 8;
    _lastPeriodDate = p.getString('lastPeriodDate');
    _cycleLength    = p.getInt('cycleLength')     ?? 28;
  }

  Future<void> addWater() async {
    if (_waterGlasses >= _waterTarget) return;
    _waterGlasses++;
    final p = await SharedPreferences.getInstance();
    await p.setInt('water', _waterGlasses);
    notifyListeners();
  }

  Future<void> removeWater() async {
    if (_waterGlasses <= 0) return;
    _waterGlasses--;
    final p = await SharedPreferences.getInstance();
    await p.setInt('water', _waterGlasses);
    notifyListeners();
  }

  Future<void> resetWater() async {
    _waterGlasses = 0;
    final p = await SharedPreferences.getInstance();
    await p.setInt('water', 0);
    notifyListeners();
  }

  Future<void> setWaterTarget(int t) async {
    _waterTarget = t;
    final p = await SharedPreferences.getInstance();
    await p.setInt('waterTarget', t);
    notifyListeners();
  }

  Future<void> savePeriodDate(String date, {int? cycle}) async {
    _lastPeriodDate = date;
    if (cycle != null) _cycleLength = cycle;
    final p = await SharedPreferences.getInstance();
    await p.setString('lastPeriodDate', date);
    if (cycle != null) await p.setInt('cycleLength', cycle);
    notifyListeners();
  }

  Map<String, dynamic> get periodInfo {
    if (_lastPeriodDate == null) return {'set': false};
    final start = DateTime.tryParse(_lastPeriodDate!);
    if (start == null) return {'set': false};
    final today      = DateTime.now();
    final daysSince  = today.difference(start).inDays;
    final dayInCycle = daysSince % _cycleLength;
    final remaining  = _cycleLength - dayInCycle;
    final nextDate   = today.add(Duration(days: remaining));
    String phase, emoji;
    if (dayInCycle <= 5)       { phase = 'Menstrual Phase';  emoji = '🌸'; }
    else if (dayInCycle <= 13) { phase = 'Follicular Phase'; emoji = '🌱'; }
    else if (dayInCycle <= 16) { phase = 'Ovulation Phase';  emoji = '⭐'; }
    else                       { phase = 'Luteal Phase';      emoji = '🌙'; }
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return {
      'set':        true,
      'remaining':  remaining,
      'dayInCycle': dayInCycle + 1,
      'phase':      phase,
      'emoji':      emoji,
      'nextDate':   '${nextDate.day} ${months[nextDate.month-1]} ${nextDate.year}',
      'progress':   dayInCycle / _cycleLength,
      'cycle':      _cycleLength,
    };
  }
}
