class FeedItem {
  final int id;
  final String title;
  final String content;
  final String category;
  final String? imageUrl;
  final String? createdAt;
  final bool isTrending;
  final int? readTime;

  const FeedItem({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    this.imageUrl,
    this.createdAt,
    this.isTrending = false,
    this.readTime,
  });

  factory FeedItem.fromJson(Map<String, dynamic> json) {
    return FeedItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      category: json['category']?.toString() ?? 'wellness',
      imageUrl: json['image_url']?.toString() ?? json['image']?.toString(),
      createdAt: json['created_at']?.toString(),
      isTrending: json['is_trending'] == true,
      readTime: json['read_time'] is int
          ? json['read_time'] as int
          : int.tryParse(json['read_time']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'category': category,
        'image_url': imageUrl,
        'created_at': createdAt,
        'is_trending': isTrending,
        'read_time': readTime,
      };
}
