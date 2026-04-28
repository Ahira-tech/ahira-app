import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/feed_comment.dart';
import '../../models/feed_model.dart';
import '../../providers/app_provider.dart';
import '../../providers/feed_provider.dart';
import '../../widgets/common_widgets.dart';

class FeedDetailScreen extends StatefulWidget {
  final String feedId;

  const FeedDetailScreen({super.key, required this.feedId});

  @override
  State<FeedDetailScreen> createState() => _FeedDetailScreenState();
}

class _FeedDetailScreenState extends State<FeedDetailScreen> {
  static final DateFormat _heroDateFormat = DateFormat('dd MMM, hh:mm a');
  final TextEditingController _commentController = TextEditingController();
  bool _submittingComment = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<FeedProvider>().loadComments(widget.feedId);
    });
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = context.select<FeedProvider, FeedModel?>(
      (provider) => provider.findById(widget.feedId),
    );

    if (item == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: EmptyState(
            emoji: '...',
            title: 'Post not found',
            subtitle: 'This feed item is no longer available.',
          ),
        ),
      );
    }

    final comments = context.select<FeedProvider, List<FeedComment>>(
      (provider) => provider.commentsForPost(widget.feedId),
    );
    final commentsLoading = context.select<FeedProvider, bool>(
      (provider) => provider.isCommentsLoading(widget.feedId),
    );
    final commentSubmitting = context.select<FeedProvider, bool>(
      (provider) => provider.isCommentSubmitting(widget.feedId),
    );

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                children: [
                  RepaintBoundary(
                    child: _HeroFeedCard(item: item),
                  ),
                  const SizedBox(height: 14),
                  if (item.isUserPost)
                    _detailHint(
                      'Your post',
                      'Your posts stay pinned to the top of your feed timeline.',
                    )
                  else
                    _detailHint(
                      item.category,
                      'AI-assisted wellness post with realtime comment support.',
                    ),
                  const SizedBox(height: 14),
                  RepaintBoundary(
                    child: _CommentsSection(
                      comments: comments,
                      loading: commentsLoading,
                      onReload: () => context.read<FeedProvider>().loadComments(
                        widget.feedId,
                        forceRefresh: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            AnimatedPadding(
              duration: const Duration(milliseconds: 180),
              padding: EdgeInsets.only(
                left: 14,
                right: 14,
                top: 8,
                bottom: MediaQuery.of(context).viewInsets.bottom + 10,
              ),
              child: _CommentComposer(
                controller: _commentController,
                submitting: _submittingComment || commentSubmitting,
                onSubmit: _submitComment,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty || _submittingComment) {
      return;
    }
    setState(() => _submittingComment = true);

    final authorName = context.read<AppProvider>().user?.name ?? 'You';
    _commentController.clear();
    final synced = await context.read<FeedProvider>().addComment(
          postId: widget.feedId,
          content: content,
          authorName: authorName,
        );

    if (mounted && !synced) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comment added locally. Sync will retry later.'),
        ),
      );
    }
    if (mounted) {
      setState(() => _submittingComment = false);
    }
  }

  Widget _detailHint(String title, String body) {
    return GlassCard(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: ahiraHeading(16)),
          const SizedBox(height: 8),
          Text(body, style: ahiraBody(14, color: AhiraColors.t3)),
        ],
      ),
    );
  }
}

class _HeroFeedCard extends StatelessWidget {
  final FeedModel item;

  const _HeroFeedCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final provider = context.read<FeedProvider>();
    final createdLabel = _FeedDetailScreenState._heroDateFormat.format(
      item.createdAt,
    );
    final likeBusy = provider.isPostActionBusy(item.id, 'like');

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.94)),
        boxShadow: [
          BoxShadow(
            color: AhiraColors.primary.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.hasImage)
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(30)),
              child: CachedNetworkImage(
                imageUrl: item.imageUrl!,
                height: 240,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  height: 240,
                  color: const Color(0xFFF4EEFF),
                  alignment: Alignment.center,
                  child: const CircularProgressIndicator(),
                ),
                errorWidget: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _badge(
                      item.category,
                      const Color(0xFFF2EAFF),
                      AhiraColors.primary,
                    ),
                    if (item.isUserPost) ...[
                      const SizedBox(width: 8),
                      _badge(
                        'Your Post',
                        const Color(0xFFFFF2EA),
                        const Color(0xFFE1742C),
                      ),
                    ],
                    const Spacer(),
                    Text(createdLabel,
                        style: ahiraBody(11, color: AhiraColors.t4)),
                  ],
                ),
                const SizedBox(height: 16),
                Text(item.displayTitle, style: ahiraHeading(24)),
                const SizedBox(height: 12),
                Text(
                  item.displayDescription,
                  style: ahiraBody(15, color: AhiraColors.t2)
                      .copyWith(height: 1.6),
                ),
                const SizedBox(height: 18),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _actionChip(
                      icon: item.isLiked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      label: '${item.likesCount}',
                      color: item.isLiked
                          ? const Color(0xFFF87171)
                          : AhiraColors.t3,
                      loading: likeBusy,
                      onTap: () => provider.toggleLike(item.id),
                    ),
                    _actionChip(
                      icon: Icons.chat_bubble_outline_rounded,
                      label: '${item.commentsCount}',
                      color: AhiraColors.t3,
                    ),
                    _actionChip(
                      icon: Icons.copy_rounded,
                      label: 'Copy Post',
                      color: AhiraColors.t3,
                      onTap: () => _copyPost(context, item),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _copyPost(BuildContext context, FeedModel item) async {
    await Clipboard.setData(
      ClipboardData(text: '${item.displayTitle}\n\n${item.displayDescription}'),
    );
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Post copied')),
    );
  }

  Widget _badge(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: ahiraBody(11, color: fg).copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _actionChip({
    required IconData icon,
    required String label,
    required Color color,
    bool loading = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F4FF),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 1.8,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              )
            else
              Icon(icon, size: 18, color: color),
            const SizedBox(width: 7),
            Text(label, style: ahiraBody(12, color: color)),
          ],
        ),
      ),
    );
  }
}

class _CommentsSection extends StatelessWidget {
  final List<FeedComment> comments;
  final bool loading;
  final VoidCallback onReload;

  const _CommentsSection({
    required this.comments,
    required this.loading,
    required this.onReload,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Comments', style: ahiraHeading(17)),
              const Spacer(),
              if (loading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                TextButton(
                  onPressed: onReload,
                  child: Text(
                    'Refresh',
                    style: ahiraBody(12, color: AhiraColors.primary),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (comments.isEmpty && loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (comments.isEmpty)
            Text(
              'No comments yet. Start the conversation.',
              style: ahiraBody(13, color: AhiraColors.t3),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: comments.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                return _CommentTile(comment: comments[index]);
              },
            ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  final FeedComment comment;

  const _CommentTile({required this.comment});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F4FF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  comment.authorName,
                  style: ahiraHeading(12),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (comment.pendingSync)
                Text(
                  'syncing...',
                  style: ahiraBody(10, color: AhiraColors.t4),
                ),
              const SizedBox(width: 8),
              Text(
                _timeAgo(comment.createdAt),
                style: ahiraBody(10, color: AhiraColors.t4),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(comment.content, style: ahiraBody(13, color: AhiraColors.t2)),
        ],
      ),
    );
  }

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) {
      return 'just now';
    }
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h';
    }
    return '${diff.inDays}d';
  }
}

class _CommentComposer extends StatelessWidget {
  final TextEditingController controller;
  final bool submitting;
  final VoidCallback onSubmit;

  const _CommentComposer({
    required this.controller,
    required this.submitting,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.95)),
        boxShadow: [
          BoxShadow(
            color: AhiraColors.primary.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSubmit(),
              decoration: const InputDecoration(
                hintText: 'Add a comment',
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: submitting ? null : onSubmit,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                gradient: ahiraGradient,
                borderRadius: BorderRadius.circular(12),
              ),
              child: submitting
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded,
                      color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
