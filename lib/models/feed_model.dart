class FeedModel {
  final String id;
  final String title;
  final String description;
  final String? imageUrl;
  final String category;
  final DateTime createdAt;
  final int likesCount;
  final int commentsCount;
  final bool isUserPost;
  final bool isLiked;
  final bool isBookmarked;

  const FeedModel({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.createdAt,
    this.imageUrl,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.isUserPost = false,
    this.isLiked = false,
    this.isBookmarked = false,
  });

  factory FeedModel.fromApiJson(Map<String, dynamic> json) {
    final rawTitle = json['title']?.toString().trim() ?? '';
    final rawDescription =
        json['description']?.toString().trim() ??
        json['content']?.toString().trim() ??
        '';

    return FeedModel(
      id: (json['id']?.toString().trim().isNotEmpty ?? false)
          ? json['id'].toString()
          : 'feed-${DateTime.now().microsecondsSinceEpoch}',
      title: rawTitle,
      description: rawDescription,
      imageUrl: _normalizeImageUrl(
        json['image_url']?.toString() ?? json['image']?.toString(),
      ),
      category: _normalizeCategory(json['category']?.toString()),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      likesCount: _asInt(json['likes_count']),
      commentsCount: _asInt(json['comments_count']),
      isUserPost: json['is_user_post'] == true,
    );
  }

  factory FeedModel.fromCacheJson(Map<String, dynamic> json) {
    return FeedModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      imageUrl: _normalizeImageUrl(json['image_url']?.toString()),
      category: _normalizeCategory(json['category']?.toString()),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      likesCount: _asInt(json['likes_count']),
      commentsCount: _asInt(json['comments_count']),
      isUserPost: json['is_user_post'] == true,
      isLiked: json['is_liked'] == true,
      isBookmarked: json['is_bookmarked'] == true,
    );
  }

  FeedModel copyWith({
    String? id,
    String? title,
    String? description,
    String? imageUrl,
    String? category,
    DateTime? createdAt,
    int? likesCount,
    int? commentsCount,
    bool? isUserPost,
    bool? isLiked,
    bool? isBookmarked,
  }) {
    return FeedModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      category: category ?? this.category,
      createdAt: createdAt ?? this.createdAt,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      isUserPost: isUserPost ?? this.isUserPost,
      isLiked: isLiked ?? this.isLiked,
      isBookmarked: isBookmarked ?? this.isBookmarked,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'image_url': imageUrl,
    'category': category,
    'created_at': createdAt.toIso8601String(),
    'likes_count': likesCount,
    'comments_count': commentsCount,
    'is_user_post': isUserPost,
    'is_liked': isLiked,
    'is_bookmarked': isBookmarked,
  };

  bool get hasImage => imageUrl != null && imageUrl!.trim().isNotEmpty;

  String get displayTitle {
    if (title.trim().isNotEmpty) {
      return title.trim();
    }
    return _deriveTitle(description);
  }

  String get displayDescription => description.trim();

  static String _deriveTitle(String source) {
    final text = source.trim();
    if (text.isEmpty) {
      return 'Untitled thought';
    }
    final words = text.split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
    final preview = words.take(7).join(' ');
    return words.length > 7 ? '$preview...' : preview;
  }

  static int _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _normalizeCategory(String? value) {
    final normalized = (value ?? '').trim();
    if (normalized.isEmpty) {
      return 'Wellness';
    }
    return normalized
        .split(RegExp(r'[\s_-]+'))
        .where((part) => part.isNotEmpty)
        .map(
          (part) =>
              '${part[0].toUpperCase()}${part.substring(1).toLowerCase()}',
        )
        .join(' ');
  }

  static String? _normalizeImageUrl(String? value) {
    final normalized = (value ?? '').trim();
    return normalized.isEmpty ? null : normalized;
  }
}
