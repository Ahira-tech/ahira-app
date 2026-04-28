import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../core/constants.dart';
import '../models/reminder.dart';
import 'api_service.dart';

class ChatReply {
  final String reply;
  final Map<String, String>? reminder;
  final bool fromOfflineMode;
  final bool fromBackend;

  const ChatReply({
    required this.reply,
    this.reminder,
    required this.fromOfflineMode,
    required this.fromBackend,
  });
}

class ChatService {
  static final ChatService _instance = ChatService._();

  factory ChatService() => _instance;

  ChatService._();

  final http.Client _client = http.Client();

  String buildPrivateReply({
    required String userMessage,
    required String userName,
    required List<ChatMessage> history,
  }) {
    final reply = _offlineReply(userMessage, userName, history);
    return 'Private mode is on. Nothing from this chat is being saved.\n\n$reply';
  }

  Future<ChatReply> sendMessage({
    required String userMessage,
    required String userName,
    required List<ChatMessage> history,
    required bool isOnline,
  }) async {
    if (!isOnline) {
      return ChatReply(
        reply: _offlineReply(userMessage, userName, history),
        fromOfflineMode: true,
        fromBackend: false,
      );
    }

    try {
      final backendJson = await ApiService().sendChatRequest(
        message: userMessage,
        history: history,
      );
      if (backendJson != null) {
        return ChatReply(
          reply: backendJson['reply'] as String? ??
              backendJson['message'] as String? ??
              'Ahira is here with you.',
          reminder: _coerceReminder(backendJson['reminder']),
          fromOfflineMode: false,
          fromBackend: true,
        );
      }
    } on ApiException {
      // Fall through to direct online chat so the app remains usable.
    }

    try {
      final online = await _sendOpenRouterDirect(
        userMessage: userMessage,
        history: history,
      );
      return ChatReply(
        reply: online.$1,
        reminder: online.$2,
        fromOfflineMode: false,
        fromBackend: false,
      );
    } catch (_) {
      return ChatReply(
        reply: _offlineReply(userMessage, userName, history),
        fromOfflineMode: true,
        fromBackend: false,
      );
    }
  }

  Future<(String, Map<String, String>?)> _sendOpenRouterDirect({
    required String userMessage,
    required List<ChatMessage> history,
  }) async {
    final messages = [
      {'role': 'system', 'content': _buildSystemPrompt()},
      ...history
          .take(history.length > 16 ? 16 : history.length)
          .map((item) => {'role': item.role, 'content': item.content}),
      {'role': 'user', 'content': userMessage},
    ];

    Object? lastError;
    for (final model in AppConstants.onlineChatModels) {
      try {
        final response = await _client
            .post(
              Uri.parse(AppConstants.openRouterUrl),
              headers: {
                'Authorization': 'Bearer ${AppConstants.openRouterApiKey}',
                'HTTP-Referer': 'https://ahira.app',
                'X-OpenRouter-Title': 'Ahira',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'model': model,
                'messages': messages,
                'max_tokens': 350,
                'temperature': 0.8,
              }),
            )
            .timeout(const Duration(seconds: 15));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          lastError = response.body;
          continue;
        }
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final choices = decoded['choices'] as List<dynamic>? ?? const [];
        final firstChoice =
            choices.isEmpty ? null : choices.first as Map<String, dynamic>?;
        final message = firstChoice?['message'] as Map<String, dynamic>?;
        final content = message?['content'] as String?;
        if (content == null || content.trim().isEmpty) {
          continue;
        }
        final parsed = _parseReminderTag(content);
        return (parsed.$1, parsed.$2);
      } catch (error) {
        lastError = error;
      }
    }
    throw ApiException('Chat request failed: $lastError');
  }

  (String, Map<String, String>?) _parseReminderTag(String text) {
    final match = RegExp(
      r'\[REMINDER:\s*(.+?)\s*\|\s*(.+?)\s*\|\s*(\d{2}:\d{2})\s*\]',
      caseSensitive: false,
    ).firstMatch(text);
    if (match == null) {
      return (text.trim(), null);
    }

    var date = match.group(2)?.trim() ?? '';
    final now = DateTime.now();
    final today = _formatDate(now);
    final tomorrow = _formatDate(now.add(const Duration(days: 1)));
    if (date.toLowerCase().contains('tomorrow')) {
      date = tomorrow;
    } else if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date)) {
      date = today;
    }

    return (
      text.substring(0, match.start).trim(),
      {
        'task': match.group(1)?.trim() ?? '',
        'date': date,
        'time': match.group(3)?.trim() ?? '',
      },
    );
  }

  Map<String, String>? _coerceReminder(dynamic reminder) {
    if (reminder is Map<String, dynamic>) {
      return reminder.map(
        (key, value) => MapEntry(key, value?.toString() ?? ''),
      );
    }
    return null;
  }

  String _buildSystemPrompt() {
    final now = DateTime.now();
    final nowText =
        '${_weekday(now.weekday)}, ${now.day.toString().padLeft(2, '0')} ${_month(now.month)} ${now.year}, ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final today = _formatDate(now);
    return '''
You are Ahira — a warm, caring AI companion designed for women.

Personality:
- Supportive, gentle, emotionally intelligent
- Never robotic or corporate
- Keep replies warm and concise
- Acknowledge emotions before giving advice

Today is $nowText.

If the user explicitly asks for a reminder, add this exact tag on a new final line:
[REMINDER: task_text | $today | HH:MM]

Only add the tag for explicit reminder requests.
''';
  }

  String _offlineReply(
    String userMessage,
    String userName,
    List<ChatMessage> history,
  ) {
    final input = userMessage.toLowerCase();

    if (_matchesAny(input, ['stress', 'stressed', 'anxious', 'overwhelmed'])) {
      return 'Offline mode is on right now, but I’m still with you. Take one slow breath in, one slow breath out, and focus on the smallest next step, $userName.';
    }
    if (_matchesAny(input, ['cook', 'meal', 'breakfast', 'lunch', 'dinner'])) {
      return 'Offline mode is on, so here’s a simple idea: one protein, one vegetable, and something warm on the side. If you want, I can help plan a full easy meal next.';
    }
    if (_matchesAny(input, ['plan my day', 'routine', 'schedule', 'today'])) {
      return 'You’re in offline mode, but we can still make a gentle plan: water first, one important task, one break, and a soft landing tonight.';
    }
    if (_matchesAny(input, ['water', 'hydrate', 'hydration'])) {
      return 'Offline mode is active. Keep a bottle nearby and try one glass before your next meal. Small steps still count.';
    }
    if (_matchesAny(input, ['sad', 'low', 'cry', 'down'])) {
      return 'It sounds like today feels heavy. Even offline, I want to remind you to be extra gentle with yourself and choose one comforting thing for the next ten minutes.';
    }
    if (history.isEmpty) {
      return 'Offline mode is active, but I’m still here. Tell me what feels most important right now, and we’ll take it one step at a time.';
    }
    final quote =
        AppConstants.quotes[Random().nextInt(AppConstants.quotes.length)];
    return 'I’m in offline mode right now, so I’m keeping it simple: $quote';
  }

  bool _matchesAny(String input, List<String> terms) {
    return terms.any(input.contains);
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _weekday(int weekday) {
    const values = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    return values[weekday - 1];
  }

  String _month(int month) {
    const values = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return values[month - 1];
  }
}
