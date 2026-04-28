import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../models/feed_model.dart';
import '../../providers/feed_provider.dart';
import '../../widgets/common_widgets.dart';
import 'feed_detail_screen.dart';

class FeedsScreen extends StatefulWidget {
  const FeedsScreen({super.key});

  @override
  State<FeedsScreen> createState() => _FeedsScreenState();
}

class _FeedsScreenState extends State<FeedsScreen> {
  static final DateFormat _cardDateFormat = DateFormat('dd MMM');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<FeedProvider>().initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: context.read<FeedProvider>().refresh,
      color: AhiraColors.primary,
      child: const CustomScrollView(
        physics: AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 18, 16, 0),
            sliver: SliverToBoxAdapter(
              child: _FeedsHeaderSection(),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
            sliver: _FeedListSection(),
          ),
        ],
      ),
    );
  }
}

class _FeedsHeaderSection extends StatelessWidget {
  const _FeedsHeaderSection();

  @override
  Widget build(BuildContext context) {
    final loading = context.select<FeedProvider, bool>((p) => p.loading);
    final posting = context.select<FeedProvider, bool>((p) => p.posting);
    final categories = context.select<FeedProvider, List<String>>(
      (p) => p.categories,
    );
    final selectedCategory = context.select<FeedProvider, String>(
      (p) => p.selectedCategory,
    );
    final error = context.select<FeedProvider, String?>((p) => p.error);
    final backendWarning = context.select<FeedProvider, String?>(
      (p) => p.backendWarning,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Feeds', style: ahiraHeading(24)),
                  const SizedBox(height: 6),
                  Text(
                    'AI wellness feed with your posts pinned first.',
                    style: ahiraBody(14, color: AhiraColors.t3),
                  ),
                ],
              ),
            ),
            if (loading)
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2.2),
              ),
          ],
        ),
        const SizedBox(height: 18),
        GlassCard(
          radius: 26,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Share a thought', style: ahiraHeading(18)),
              const SizedBox(height: 8),
              Text(
                'New posts start at 0 likes and grow naturally after 10 minutes.',
                style: ahiraBody(13, color: AhiraColors.t3),
              ),
              const SizedBox(height: 14),
              GradientButton(
                label: 'Create Post',
                loading: posting,
                onTap: () => _showCreatePostSheet(context),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = categories[index];
              final selected = selectedCategory == category;
              return GestureDetector(
                onTap: () => context.read<FeedProvider>().setCategory(category),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: selected
                        ? AhiraColors.primary
                        : Colors.white.withValues(alpha: 0.84),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selected
                          ? AhiraColors.primary
                          : Colors.white.withValues(alpha: 0.9),
                    ),
                  ),
                  child: Text(
                    category,
                    style: ahiraBody(
                      12,
                      color: selected ? Colors.white : AhiraColors.t2,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              );
            },
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF4EA),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              error,
              style: ahiraBody(12, color: const Color(0xFFB86C1D)),
            ),
          ),
        ],
        if (backendWarning != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8E8),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFF0D39F)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.storage_rounded,
                  size: 16,
                  color: Color(0xFFAF7B22),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    backendWarning,
                    style: ahiraBody(12, color: const Color(0xFF8D6117)),
                  ),
                ),
                TextButton(
                  onPressed: context.read<FeedProvider>().revalidateBackend,
                  child: Text(
                    'Retry',
                    style: ahiraBody(12, color: AhiraColors.primary),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
      ],
    );
  }

  void _showCreatePostSheet(BuildContext context) {
    final contentController = TextEditingController();
    String category = 'Wellness';
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setModal) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            ),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 54,
                        height: 5,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6DEF7),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text('Create Post', style: ahiraHeading(20)),
                    const SizedBox(height: 8),
                    Text(
                      'Anonymous post with natural engagement growth.',
                      style: ahiraBody(13, color: AhiraColors.t3),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: const [
                        'Health',
                        'Wellness',
                        'Recipes',
                        'Lifestyle',
                      ].map((value) {
                        final selected = category == value;
                        return GestureDetector(
                          onTap: () => setModal(() => category = value),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AhiraColors.primary
                                  : const Color(0xFFF5F1FF),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Text(
                              value,
                              style: ahiraBody(
                                12,
                                color: selected ? Colors.white : AhiraColors.t2,
                              ).copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: contentController,
                      maxLines: 5,
                      minLines: 5,
                      decoration: const InputDecoration(
                        hintText:
                            'Share a health, wellness, recipe, or lifestyle tip...',
                      ),
                    ),
                    const SizedBox(height: 16),
                    GradientButton(
                      label: 'Post',
                      loading: submitting,
                      onTap: () async {
                        if (submitting) {
                          return;
                        }
                        final content = contentController.text.trim();
                        if (content.isEmpty) {
                          return;
                        }
                        setModal(() => submitting = true);
                        await context.read<FeedProvider>().createPost(
                              content: content,
                              category: category,
                            );
                        if (sheetContext.mounted) {
                          setModal(() => submitting = false);
                          Navigator.pop(sheetContext);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeedListSection extends StatelessWidget {
  const _FeedListSection();

  @override
  Widget build(BuildContext context) {
    final entries = context.select<FeedProvider, List<FeedModel>>((provider) {
      if (provider.loading && provider.timelinePosts.isEmpty) {
        return List<FeedModel>.generate(
          4,
          (_) => FeedModel(
            id: '_skeleton',
            title: '',
            description: '',
            category: '',
            createdAt: DateTime.fromMillisecondsSinceEpoch(0),
          ),
        );
      }

      final timeline = provider.timelinePosts;
      if (timeline.isEmpty) {
        return [
          FeedModel(
            id: '_empty',
            title: '',
            description: '',
            category: '',
            createdAt: DateTime.fromMillisecondsSinceEpoch(0),
          ),
        ];
      }
      return timeline;
    });

    return SliverList.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final item = entries[index];
        return Padding(
          padding: EdgeInsets.only(
            bottom: index == entries.length - 1 ? 0 : 14,
          ),
          child: _FeedCard(item: item),
        );
      },
    );
  }
}

class _FeedCard extends StatelessWidget {
  final FeedModel item;

  const _FeedCard({
    required this.item,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.read<FeedProvider>();
    final createdLabel = _FeedsScreenState._cardDateFormat.format(item.createdAt);
    final likeBusy = provider.isPostActionBusy(item.id, 'like');

    if (item.id == '_skeleton') {
      return const _FeedSkeletonCard();
    }

    if (item.id == '_empty') {
      return const EmptyState(
        emoji: '...',
        title: 'Nothing to show yet',
        subtitle: 'Pull to refresh or create the first post.',
      );
    }

    return RepaintBoundary(
      child: GestureDetector(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => FeedDetailScreen(feedId: item.id),
            ),
          );
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.86),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white.withValues(alpha: 0.94)),
            boxShadow: [
              BoxShadow(
                color: AhiraColors.primary.withValues(alpha: 0.1),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (item.hasImage)
                ClipRRect(
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(26)),
                  child: CachedNetworkImage(
                    imageUrl: item.imageUrl!,
                    height: 190,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    placeholder: (_, __) => Container(
                      height: 190,
                      color: const Color(0xFFF3EEFF),
                      alignment: Alignment.center,
                      child: const CircularProgressIndicator(),
                    ),
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _badge(
                          item.category,
                          const Color(0xFFF1E8FF),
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
                    const SizedBox(height: 14),
                    Text(item.displayTitle, style: ahiraHeading(18)),
                    const SizedBox(height: 10),
                    Text(
                      item.displayDescription,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: ahiraBody(14, color: AhiraColors.t2)
                          .copyWith(height: 1.55),
                    ),
                    const SizedBox(height: 16),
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
        ),
      ),
    );
  }

  Future<void> _copyPost(BuildContext context, FeedModel item) async {
    final text = '${item.displayTitle}\n\n${item.displayDescription}';
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Post copied')),
    );
  }

  Widget _badge(String label, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F5FF),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (loading)
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 1.8,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              )
            else
              Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(label, style: ahiraBody(12, color: color)),
          ],
        ),
      ),
    );
  }
}

class _FeedSkeletonCard extends StatelessWidget {
  const _FeedSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: GlassCard(
        radius: 26,
        child: AhiraShimmer(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 12,
                width: 90,
                decoration: BoxDecoration(
                  color: AhiraColors.primary3.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 14),
              Container(
                height: 18,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AhiraColors.primary3.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 10),
              Container(
                height: 14,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AhiraColors.primary3.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                height: 14,
                width: 180,
                decoration: BoxDecoration(
                  color: AhiraColors.primary3.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
