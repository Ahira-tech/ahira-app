import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/app_provider.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String? _lastSentMessage;

  static const List<String> _suggestions = [
    'Meal ideas',
    'Plan my day',
    'I feel stressed',
  ];

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    final provider = context.read<AppProvider>();
    if (trimmed.isEmpty || provider.chatLoading) {
      return;
    }

    _lastSentMessage = trimmed;
    _controller.clear();
    await provider.sendChat(trimmed);
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final loc = AppLocalizations.of(context);

    return Column(
      children: [
        _ChatTopCard(
          secretEnabled: provider.secretChatEnabled,
          online: provider.isOnline,
          onSecretTap: () {
            provider.toggleSecretChat();
          },
        ),
        if (provider.secretChatEnabled)
          const _ModeBanner(
            text:
                'Private mode is active. This session stays on-device only and clears when you leave chat or close the app.',
            color: Color(0xFFFFF3E8),
            borderColor: Color(0xFFF6C998),
          ),
        if (!provider.isOnline)
          _ModeBanner(
            text: loc.offlineBanner,
            color: const Color(0xFFFFF4E3),
            borderColor: const Color(0xFFF9D39F),
          ),
        if (provider.chatUsesBackupOnline)
          _ModeBanner(
            text: loc.chatUnavailable,
            color: const Color(0xFFF2E9FF),
            borderColor: const Color(0xFFD8C1FF),
          ),
        if (provider.chatReminderNotice != null)
          _ModeBanner(
            text: '${loc.reminderSaved}: ${provider.chatReminderNotice!}',
            color: const Color(0xFFE8F7EE),
            borderColor: const Color(0xFFB8E1C6),
            onClose: provider.clearChatNotice,
          ),
        if (provider.lastChatError != null)
          _ModeBanner(
            text: provider.lastChatError!,
            color: const Color(0xFFFFECEB),
            borderColor: const Color(0xFFF4BBB7),
            actionText: loc.retry,
            onAction: _lastSentMessage == null
                ? null
                : () => _send(_lastSentMessage!),
            onClose: provider.clearChatNotice,
          ),
        Expanded(
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              Center(child: _TodayPill(label: loc.today)),
              const SizedBox(height: 18),
              if (provider.messages.isEmpty) ...[
                const _MessageRow(
                  isUser: false,
                  text:
                      'Even on hard days, you belong here\nHow can I help you today?',
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _suggestions
                      .map(
                        (item) => GestureDetector(
                          onTap: () => _send(item),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: AhiraColors.primary3
                                    .withValues(alpha: 0.24),
                              ),
                            ),
                            child: Text(
                              item,
                              style: ahiraBody(13, color: AhiraColors.t2),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ] else
                ...provider.messages.map(
                  (message) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _MessageRow(
                      isUser: message.isUser,
                      text: message.content,
                    ),
                  ),
                ),
              if (provider.chatLoading) const _TypingIndicator(),
            ],
          ),
        ),
        AnimatedPadding(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.45),
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.8)),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          onSubmitted: _send,
                          decoration: InputDecoration(
                            hintText: loc.messageAhira,
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 22,
                              vertical: 18,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(28),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      GestureDetector(
                        onTap: provider.chatLoading
                            ? null
                            : () => _send(_controller.text),
                        child: Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            gradient: ahiraGradient,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color:
                                    AhiraColors.primary.withValues(alpha: 0.22),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.send_outlined,
                              color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () {
                      provider.clearChat();
                    },
                    child: Text(
                      loc.clearChat,
                      style: ahiraBody(13, color: AhiraColors.t3),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChatTopCard extends StatelessWidget {
  final bool secretEnabled;
  final bool online;
  final VoidCallback onSecretTap;

  const _ChatTopCard({
    required this.secretEnabled,
    required this.online,
    required this.onSecretTap,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.42),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.8)),
        ),
      ),
      child: Row(
        children: [
          Stack(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  gradient: ahiraGradient,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Text(
                    'A',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 22,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: online
                        ? const Color(0xFF53D76A)
                        : const Color(0xFFF5A623),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ahira', style: ahiraHeading(18)),
                Text(
                  '${loc.chatHint} • ${online ? loc.onlineMode : loc.offlineMode}',
                  style: ahiraBody(13, color: AhiraColors.t3),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onSecretTap,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                shape: BoxShape.circle,
              ),
              child: Icon(
                secretEnabled ? Icons.lock : Icons.lock_open_outlined,
                color: AhiraColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeBanner extends StatelessWidget {
  final String text;
  final Color color;
  final Color borderColor;
  final String? actionText;
  final VoidCallback? onAction;
  final VoidCallback? onClose;

  const _ModeBanner({
    required this.text,
    required this.color,
    required this.borderColor,
    this.actionText,
    this.onAction,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: ahiraBody(12, color: AhiraColors.t2),
            ),
          ),
          if (actionText != null && onAction != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onAction,
              child: Text(
                actionText!,
                style: ahiraBody(12, color: AhiraColors.primary).copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
          if (onClose != null) ...[
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onClose,
              child: const Icon(
                Icons.close_rounded,
                size: 18,
                color: AhiraColors.t3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TodayPill extends StatelessWidget {
  final String label;

  const _TodayPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(label, style: ahiraBody(13, color: AhiraColors.t3)),
    );
  }
}

class _MessageRow extends StatelessWidget {
  final bool isUser;
  final String text;

  const _MessageRow({
    required this.isUser,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment:
          isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (!isUser) ...[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: ahiraGradient,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text(
                'A',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        Flexible(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 290),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            decoration: BoxDecoration(
              color: isUser ? null : Colors.white.withValues(alpha: 0.96),
              gradient: isUser ? ahiraGradient : null,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Text(
              text,
              style: ahiraBody(
                14,
                color: isUser ? Colors.white : AhiraColors.t1,
              ).copyWith(height: 1.45),
            ),
          ),
        ),
      ],
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: ahiraGradient,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text(
                'A',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: List.generate(
                3,
                (_) => Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.only(right: 5),
                  decoration: const BoxDecoration(
                    color: AhiraColors.primary3,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
