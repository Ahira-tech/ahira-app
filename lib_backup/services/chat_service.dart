import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/constants.dart';
import '../models/reminder.dart';

class ChatService {
  static final ChatService _i = ChatService._();
  factory ChatService() => _i;
  ChatService._();

  Future<String> sendMessage({
    required String userMessage,
    required String userName,
    required List<ChatMessage> history,
  }) async {
    final systemPrompt = _buildSystemPrompt(userName);
    final messages = [
      {'role': 'system', 'content': systemPrompt},
      ...history.map((m) => {'role': m.role, 'content': m.content}),
      {'role': 'user', 'content': userMessage},
    ];

    for (final model in AppConstants.chatModels) {
      try {
        final res = await http.post(
          Uri.parse(AppConstants.openRouterUrl),
          headers: {
            'Authorization':      'Bearer ${AppConstants.openRouterKey}',
            'HTTP-Referer':       'https://ahira.app',
            'X-OpenRouter-Title': 'Ahira',
            'Content-Type':       'application/json',
          },
          body: jsonEncode({
            'model':       model,
            'messages':    messages,
            'max_tokens':  350,
            'temperature': 0.80,
          }),
        ).timeout(const Duration(seconds: 15));

        if (res.statusCode == 200) {
          final data    = jsonDecode(res.body) as Map<String, dynamic>;
          final content = data['choices']?[0]?['message']?['content'] as String?;
          if (content != null && content.isNotEmpty) return content.trim();
        }
      } catch (_) {
        continue;
      }
    }
    return "I'm having a little trouble connecting right now 💜 Please try again in a moment.";
  }

  String _buildSystemPrompt(String userName) {
    final now = DateTime.now();
    final dateStr = '${now.day} ${_month(now.month)} ${now.year}';
    return '''You are Ahira — a warm, caring AI companion built for women. User's name: $userName.
Personality: best-friend energy — kind, emotionally intelligent, genuine. Never robotic.
- Use light emojis naturally, not every sentence
- Acknowledge feelings FIRST when someone is sad/anxious, then gently advise
- Give real specific responses, not generic platitudes
- Keep responses concise: 2-4 lines for emotions, more for plans or advice
- Never start with "I understand", "I hear you", "Of course!" or "Absolutely!"
- Don't reveal you are an AI unless directly asked
- Address $userName by name occasionally to feel personal
Today is $dateStr.''';
  }

  String _month(int m) => const ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'][m-1];
}
