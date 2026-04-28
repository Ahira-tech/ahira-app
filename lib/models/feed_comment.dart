class FeedComment {
  final String id;
  final String postId;
  final String authorName;
  final String content;
  final DateTime createdAt;
  final bool pendingSync;

  const FeedComment({
    required this.id,
    required this.postId,
    required this.authorName,
    required this.content,
    required this.createdAt,
    this.pendingSync = false,
  });

  factory FeedComment.fromApiJson(Map<String, dynamic> json, String postId) {
    return FeedComment(
      id: (json['id']?.toString().trim().isNotEmpty ?? false)
          ? json['id'].toString()
          : 'comment-${DateTime.now().microsecondsSinceEpoch}',
      postId: (json['post_id']?.toString().trim().isNotEmpty ?? false)
          ? json['post_id'].toString()
          : postId,
      authorName: _normalizeAuthor(
        json['author_name']?.toString() ??
            json['author']?.toString() ??
            json['user_name']?.toString(),
      ),
      content: (json['content']?.toString() ??
              json['comment']?.toString() ??
              json['text']?.toString() ??
              '')
          .trim(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      pendingSync: false,
    );
  }

  factory FeedComment.fromCacheJson(Map<String, dynamic> json) {
    return FeedComment(
      id: json['id']?.toString() ?? '',
      postId: json['post_id']?.toString() ?? '',
      authorName: _normalizeAuthor(json['author_name']?.toString()),
      content: json['content']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
      pendingSync: json['pending_sync'] == true,
    );
  }

  FeedComment copyWith({
    String? id,
    String? postId,
    String? authorName,
    String? content,
    DateTime? createdAt,
    bool? pendingSync,
  }) {
    return FeedComment(
      id: id ?? this.id,
      postId: postId ?? this.postId,
      authorName: authorName ?? this.authorName,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      pendingSync: pendingSync ?? this.pendingSync,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'post_id': postId,
        'author_name': authorName,
        'content': content,
        'created_at': createdAt.toIso8601String(),
        'pending_sync': pendingSync,
      };

  static String _normalizeAuthor(String? value) {
    final normalized = (value ?? '').trim();
    if (normalized.isEmpty) {
      return 'Anonymous';
    }
    return normalized;
  }
}
