import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../models/feed_item.dart';
import '../models/reminder.dart';
import '../models/user.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  static final ApiService _instance = ApiService._();

  factory ApiService() => _instance;

  ApiService._();

  final http.Client _client = http.Client();
  String? _sessionCookie;

  Future<void> wakeServer() async {
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        await _requestJson(
          'GET',
          '/health',
          allowGuest: true,
          timeout: Duration(seconds: attempt == 0 ? 8 : 18),
          retries: 0,
        );
        return;
      } catch (_) {
        if (attempt == 2) {
          rethrow;
        }
        await Future<void>.delayed(Duration(seconds: 2 + attempt));
      }
    }
  }

  Future<void> loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    _sessionCookie = prefs.getString('session_cookie');
  }

  Future<UserModel?> getCachedUser() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('${AppConstants.localUserKey}_name') ?? '';
    final email = prefs.getString('${AppConstants.localUserKey}_email') ?? '';
    if (name.trim().isEmpty || email.trim().isEmpty) {
      return null;
    }
    return UserModel(name: name.trim(), email: email.trim());
  }

  Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
  ) async {
    final json = await _requestJson(
      'POST',
      '/register',
      body: {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
      },
      persistCookie: true,
    );
    final user = UserModel.fromJson(json['user'] as Map<String, dynamic>);
    await _persistUser(user);
    return {'status': json['status'] ?? 'ok', 'user': user.toJson()};
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final json = await _requestJson(
      'POST',
      '/login',
      body: {
        'email': email.trim().toLowerCase(),
        'password': password,
      },
      persistCookie: true,
    );
    final user = UserModel.fromJson(json['user'] as Map<String, dynamic>);
    await _persistUser(user);
    return {'status': json['status'] ?? 'ok', 'user': user.toJson()};
  }

  Future<void> logout() async {
    try {
      await _requestJson(
        'POST',
        '/logout',
        authorized: true,
        allowGuest: true,
      );
    } finally {
      await clearSession();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('${AppConstants.localUserKey}_name');
      await prefs.remove('${AppConstants.localUserKey}_email');
    }
  }

  Future<UserModel?> getMe() async {
    if (_sessionCookie == null) {
      return null;
    }
    final json = await _requestJson(
      'GET',
      '/me',
      authorized: true,
      allowGuest: true,
    );
    if (json['status'] != 'ok' || json['user'] is! Map<String, dynamic>) {
      return null;
    }
    final user = UserModel.fromJson(json['user'] as Map<String, dynamic>);
    await _persistUser(user);
    return user;
  }

  Future<List<Reminder>> getReminders() async {
    final json = await _requestJson(
      'GET',
      '/reminders',
      authorized: true,
      allowGuest: true,
    );
    final tasks = (json['tasks'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(Reminder.fromJson)
        .toList();
    tasks.sort((a, b) {
      final dateCompare =
          (a.date ?? '9999-12-31').compareTo(b.date ?? '9999-12-31');
      if (dateCompare != 0) {
        return dateCompare;
      }
      return a.id.compareTo(b.id);
    });
    return tasks;
  }

  Future<bool> addReminder({
    required String task,
    String? date,
    String? time,
    String priority = 'normal',
  }) async {
    final json = await _requestJson(
      'POST',
      '/add_reminder',
      authorized: true,
      body: {
        'task': task,
        'date': date,
        'time': time,
        'priority': priority,
      },
    );
    return json['status'] == 'success' || json['status'] == 'ok';
  }

  Future<bool> deleteReminder(int id) async {
    await _requestJson('DELETE', '/reminder/$id', authorized: true);
    return true;
  }

  Future<bool> toggleReminder(int id) async {
    await _requestJson('POST', '/reminder/$id/toggle', authorized: true);
    return true;
  }

  Future<bool> updateReminder({
    required int id,
    required String task,
    String? date,
    String? time,
    String priority = 'normal',
    int? completed,
  }) async {
    final json = await _requestJson(
      'PUT',
      '/reminder/$id',
      authorized: true,
      body: {
        'task': task,
        'date': date,
        'time': time,
        'priority': priority,
        if (completed != null) 'completed': completed,
      },
    );
    return json['status'] == 'success' || json['status'] == 'ok';
  }

  Future<bool> deleteMyData() async {
    await _requestJson('DELETE', '/delete_my_data', authorized: true);
    return true;
  }

  Future<bool> deleteAccount() async {
    await _requestJson('DELETE', '/delete_account', authorized: true);
    await clearSession();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('${AppConstants.localUserKey}_name');
    await prefs.remove('${AppConstants.localUserKey}_email');
    return true;
  }

  Future<void> updateProfile({required String name, String? email}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${AppConstants.localUserKey}_name', name.trim());
    if (email != null && email.trim().isNotEmpty) {
      await prefs.setString(
        '${AppConstants.localUserKey}_email',
        email.trim().toLowerCase(),
      );
    }
  }

  Future<List<FeedItem>> getFeeds() async {
    final uri = Uri.parse('${AppConstants.baseUrl}/feeds');
    try {
      final response = await _client.get(uri, headers: {
        'Accept': 'application/json',
        if (_sessionCookie != null) 'Cookie': _sessionCookie!,
      }).timeout(const Duration(seconds: 15));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          'Request failed (${response.statusCode}).',
          statusCode: response.statusCode,
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(FeedItem.fromJson)
            .toList();
      }
      return const [];
    } on TimeoutException {
      throw const ApiException('Request timed out. Please try again.');
    } on http.ClientException {
      throw const ApiException(
        'Unable to reach Ahira right now. Check your internet connection.',
      );
    } catch (_) {
      rethrow;
    }
  }

  Future<Map<String, dynamic>?> sendChatRequest({
    required String message,
    required List<ChatMessage> history,
  }) async {
    try {
      return await _requestJson(
        'POST',
        '/chat',
        authorized: true,
        body: {
          'message': message,
          'history': history
              .map((item) => {'role': item.role, 'content': item.content})
              .toList(),
        },
      );
    } on ApiException catch (error) {
      if (error.statusCode == 404 || error.statusCode == 405) {
        return null;
      }
      rethrow;
    }
  }

  Future<void> clearSession() async {
    _sessionCookie = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('session_cookie');
  }

  Future<Map<String, dynamic>> _requestJson(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool authorized = false,
    bool allowGuest = false,
    bool persistCookie = false,
    Duration timeout = const Duration(seconds: 20),
    int retries = 1,
  }) async {
    final uri = Uri.parse('${AppConstants.baseUrl}$path');
    final totalAttempts = retries + 1;
    late http.StreamedResponse response;
    Object? lastError;

    for (var attempt = 0; attempt < totalAttempts; attempt++) {
      final request = http.Request(method, uri);
      request.headers['Accept'] = 'application/json';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      if (authorized && _sessionCookie != null) {
        request.headers['Cookie'] = _sessionCookie!;
      }

      try {
        response = await _client.send(request).timeout(timeout);
        lastError = null;
        break;
      } on TimeoutException {
        lastError = const ApiException('Request timed out. Please try again.');
      } on http.ClientException {
        lastError = const ApiException(
          'Unable to reach Ahira right now. Check your internet connection.',
        );
      } catch (_) {
        lastError = const ApiException(
          'Something went wrong while contacting Ahira.',
        );
      }

      if (attempt == totalAttempts - 1) {
        throw lastError as ApiException;
      }
      await Future<void>.delayed(Duration(seconds: attempt + 1));
    }

    if (persistCookie) {
      await _persistCookieFromResponse(response);
    }

    final bodyText = await response.stream.bytesToString();
    Map<String, dynamic> json;
    try {
      json = bodyText.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(bodyText) as Map<String, dynamic>;
    } catch (_) {
      json = {'raw': bodyText};
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return json;
    }

    if (allowGuest && response.statusCode == 401) {
      return {'status': 'guest'};
    }

    throw ApiException(
      (json['message'] as String?) ??
          (json['detail'] as String?) ??
          'Request failed (${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }

  Future<void> _persistCookieFromResponse(http.BaseResponse response) async {
    final raw = response.headers['set-cookie'];
    if (raw == null || raw.isEmpty) {
      return;
    }
    final cookie = raw.split(';').first.trim();
    _sessionCookie = cookie;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('session_cookie', cookie);
  }

  Future<void> _persistUser(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('${AppConstants.localUserKey}_name', user.name);
    await prefs.setString('${AppConstants.localUserKey}_email', user.email);
  }
}
