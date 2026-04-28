import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants.dart';
import '../models/reminder.dart';
import '../models/user.dart';

class ApiService {
  static final ApiService _i = ApiService._();
  factory ApiService() => _i;
  ApiService._();

  String? _sessionCookie;

  // ── Session management ─────────────────────────────────────

  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    _sessionCookie = prefs.getString('session_cookie');
  }

  Future<void> saveSession(String cookie) async {
    _sessionCookie = cookie;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_cookie', cookie);
  }

  Future<void> clearSession() async {
    _sessionCookie = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('session_cookie');
  }

  // ── HTTP helpers ───────────────────────────────────────────

  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (_sessionCookie != null) 'Cookie': '${AppConstants.cookieName}=$_sessionCookie',
  };

  String _url(String path) => '${AppConstants.baseUrl}$path';

  String? _extractCookie(http.Response res) {
    final raw = res.headers['set-cookie'] ?? '';
    if (raw.isEmpty) return null;
    final match = RegExp(r'ahira_session=([^;]+)').firstMatch(raw);
    return match?.group(1);
  }

  // ── AUTH ───────────────────────────────────────────────────

  Future<Map<String, dynamic>> register(String name, String email, String password) async {
    try {
      final res = await http.post(
        Uri.parse(_url('/register')),
        headers: _headers,
        body: jsonEncode({'name': name, 'email': email, 'password': password}),
      );
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['status'] == 'ok') {
        final cookie = _extractCookie(res);
        if (cookie != null) await saveSession(cookie);
      }
      return data;
    } catch (e) {
      return {'status': 'error', 'message': 'Network error. Please check your connection.'};
    }
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final res = await http.post(
        Uri.parse(_url('/login')),
        headers: _headers,
        body: jsonEncode({'email': email, 'password': password}),
      );
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['status'] == 'ok') {
        final cookie = _extractCookie(res);
        if (cookie != null) await saveSession(cookie);
      }
      return data;
    } catch (e) {
      return {'status': 'error', 'message': 'Network error. Please check your connection.'};
    }
  }

  Future<void> logout() async {
    try {
      await http.post(Uri.parse(_url('/logout')), headers: _headers);
    } catch (_) {}
    await clearSession();
  }

  Future<UserModel?> getMe() async {
    if (_sessionCookie == null) return null;
    try {
      final res = await http.get(Uri.parse(_url('/me')), headers: _headers);
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (data['status'] == 'ok') return UserModel.fromJson(data['user']);
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── REMINDERS ──────────────────────────────────────────────

  Future<List<Reminder>> getReminders() async {
    if (_sessionCookie == null) return [];
    try {
      final res = await http.get(Uri.parse(_url('/reminders')), headers: _headers);
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final tasks = data['tasks'] as List? ?? [];
      return tasks.map((t) => Reminder.fromJson(t as Map<String, dynamic>)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<bool> addReminder({
    required String task,
    String? date,
    String? time,
    String priority = 'normal',
  }) async {
    try {
      final res = await http.post(
        Uri.parse(_url('/add_reminder')),
        headers: _headers,
        body: jsonEncode({'task': task, 'date': date, 'time': time, 'priority': priority}),
      );
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return data['status'] == 'success';
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteReminder(int id) async {
    try {
      final res = await http.delete(Uri.parse(_url('/reminder/$id')), headers: _headers);
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return data['status'] == 'deleted';
    } catch (_) {
      return false;
    }
  }

  Future<bool> toggleReminder(int id) async {
    try {
      final res = await http.post(Uri.parse(_url('/reminder/$id/toggle')), headers: _headers);
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      return data['status'] == 'updated';
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteMyData() async {
    try {
      final res = await http.delete(Uri.parse(_url('/delete_my_data')), headers: _headers);
      await clearSession();
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteAccount() async {
    try {
      final res = await http.delete(Uri.parse(_url('/delete_account')), headers: _headers);
      await clearSession();
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
