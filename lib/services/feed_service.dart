import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../models/feed_comment.dart';
import '../models/feed_model.dart';

class BackendValidationStatus {
  final bool serverReachable;
  final bool postgresConnected;
  final bool mongoConnected;
  final DateTime checkedAt;

  const BackendValidationStatus({
    required this.serverReachable,
    required this.postgresConnected,
    required this.mongoConnected,
    required this.checkedAt,
  });

  bool get isHealthy => serverReachable && postgresConnected && mongoConnected;

  String? get warningMessage {
    if (!serverReachable) {
      return 'Backend is unreachable. Using cached feed data.';
    }
    if (postgresConnected && mongoConnected) {
      return null;
    }
    final issues = <String>[];
    if (!postgresConnected) {
      issues.add('PostgreSQL');
    }
    if (!mongoConnected) {
      issues.add('MongoDB logs');
    }
    return '${issues.join(' + ')} unavailable. Feed runs in safe mode.';
  }
}

class FeedService {
  static const _remoteCacheKey = 'feeds_remote_cache_v3';
  static const _userPostsKey = 'feeds_user_posts_v3';
  static const _likedIdsKey = 'feeds_liked_ids_v3';
  static const _bookmarkedIdsKey = 'feeds_bookmarked_ids_v3';
  static const _commentsCacheKey = 'feeds_comments_cache_v1';
  static const _aiGenerationDateKey = 'feeds_ai_generation_last_date_v1';
  static const _maxRemoteItems = 80;
  static const _maxUserPosts = 20;
  static const _maxCommentsPerPost = 120;
  static const _expiryWindow = Duration(hours: 24);

  final http.Client _client;

  FeedService({http.Client? client}) : _client = client ?? http.Client();

  Future<List<FeedModel>> loadCachedRemoteFeeds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_remoteCacheKey);
    if (raw == null || raw.isEmpty) {
      return _seededCommunityPosts;
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final cached = decoded
          .whereType<Map<String, dynamic>>()
          .map(FeedModel.fromCacheJson)
          .toList();
      final pruned = pruneExpired(cached);
      return _withSeedFallback(pruned);
    } catch (_) {
      return _seededCommunityPosts;
    }
  }

  Future<void> saveCachedRemoteFeeds(List<FeedModel> items) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = pruneExpired(items).take(_maxRemoteItems).toList();
    await prefs.setString(
      _remoteCacheKey,
      jsonEncode(trimmed.map((item) => item.toJson()).toList()),
    );
  }

  Future<List<FeedModel>> fetchRemoteFeeds() async {
    final prefs = await SharedPreferences.getInstance();
    final sessionCookie = prefs.getString('session_cookie');
    final uri = Uri.parse('${AppConstants.baseUrl}/feeds');
    final response = await _client
        .get(
          uri,
          headers: _jsonHeaders(sessionCookie: sessionCookie),
        )
        .timeout(const Duration(seconds: 18));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Feeds request failed (${response.statusCode}).');
    }

    final decoded = jsonDecode(response.body);
    final items = pruneExpired(_parseFeedList(decoded));
    final merged = _withSeedFallback(items);
    await saveCachedRemoteFeeds(merged);
    return merged;
  }

  Future<List<FeedModel>> loadUserPosts() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userPostsKey);
    if (raw == null || raw.isEmpty) {
      return const [];
    }

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final posts = decoded
          .whereType<Map<String, dynamic>>()
          .map(FeedModel.fromCacheJson)
          .toList();
      return pruneExpired(posts);
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveUserPosts(List<FeedModel> posts) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = pruneExpired(posts).take(_maxUserPosts).toList();
    await prefs.setString(
      _userPostsKey,
      jsonEncode(trimmed.map((item) => item.toJson()).toList()),
    );
  }

  Future<Set<String>> loadLikedIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_likedIdsKey) ?? const <String>[]).toSet();
  }

  Future<void> saveLikedIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_likedIdsKey, ids.toList()..sort());
  }

  Future<Set<String>> loadBookmarkedIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_bookmarkedIdsKey) ?? const <String>[]).toSet();
  }

  Future<void> saveBookmarkedIds(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_bookmarkedIdsKey, ids.toList()..sort());
  }

  Future<Map<String, List<FeedComment>>> loadCommentsCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_commentsCacheKey);
    if (raw == null || raw.isEmpty) {
      return <String, List<FeedComment>>{};
    }

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final parsed = <String, List<FeedComment>>{};
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (value is! List) {
          continue;
        }
        final comments = value
            .whereType<Map<String, dynamic>>()
            .map(FeedComment.fromCacheJson)
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
        parsed[entry.key] = comments;
      }
      return parsed;
    } catch (_) {
      return <String, List<FeedComment>>{};
    }
  }

  Future<void> saveCommentsCache(
    Map<String, List<FeedComment>> commentsByPost,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = <String, dynamic>{};
    for (final entry in commentsByPost.entries) {
      final comments = entry.value.take(_maxCommentsPerPost).toList();
      payload[entry.key] = comments.map((item) => item.toJson()).toList();
    }
    await prefs.setString(_commentsCacheKey, jsonEncode(payload));
  }

  Future<List<FeedComment>> fetchComments(String postId) async {
    final prefs = await SharedPreferences.getInstance();
    final sessionCookie = prefs.getString('session_cookie');
    final uris = <Uri>[
      Uri.parse('${AppConstants.baseUrl}/feeds/$postId/comments'),
      Uri.parse('${AppConstants.baseUrl}/comments?post_id=$postId'),
    ];

    Object? lastError;
    for (final uri in uris) {
      try {
        final response = await _client
            .get(
              uri,
              headers: _jsonHeaders(sessionCookie: sessionCookie),
            )
            .timeout(const Duration(seconds: 12));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          lastError = 'Comments request failed (${response.statusCode}).';
          continue;
        }
        final decoded = jsonDecode(response.body);
        final comments = _parseCommentList(decoded, postId);
        comments.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        return comments;
      } catch (error) {
        lastError = error;
      }
    }
    throw Exception(lastError ?? 'Comments request failed.');
  }

  Future<FeedComment?> createRemoteComment({
    required String postId,
    required String content,
    required String authorName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final sessionCookie = prefs.getString('session_cookie');

    final attempts = <(Uri, Map<String, dynamic>)>[
      (
        Uri.parse('${AppConstants.baseUrl}/feeds/$postId/comments'),
        {
          'content': content,
          'comment': content,
          'author_name': authorName,
        },
      ),
      (
        Uri.parse('${AppConstants.baseUrl}/comments'),
        {
          'post_id': postId,
          'content': content,
          'comment': content,
          'author_name': authorName,
        },
      ),
    ];

    for (final attempt in attempts) {
      try {
        final response = await _client
            .post(
              attempt.$1,
              headers: _jsonHeaders(
                sessionCookie: sessionCookie,
                withBody: true,
              ),
              body: jsonEncode(attempt.$2),
            )
            .timeout(const Duration(seconds: 14));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          continue;
        }

        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final dynamic item = decoded['comment'] ??
              decoded['data'] ??
              decoded['item'] ??
              decoded;
          if (item is Map<String, dynamic>) {
            return FeedComment.fromApiJson(item, postId);
          }
        }
      } catch (_) {
        // Try next endpoint.
      }
    }
    return null;
  }

  Future<FeedModel?> createRemotePost({
    required String content,
    required String category,
    required String title,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final sessionCookie = prefs.getString('session_cookie');
    final uri = Uri.parse('${AppConstants.baseUrl}/feeds');
    final response = await _client
        .post(
          uri,
          headers: _jsonHeaders(
            sessionCookie: sessionCookie,
            withBody: true,
          ),
          body: jsonEncode({
            'title': title,
            'content': content,
            'description': content,
            'category': category,
            'likes_count': 0,
          }),
        )
        .timeout(const Duration(seconds: 18));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return null;
    }

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      final item = decoded['feed'] ?? decoded['post'] ?? decoded;
      if (item is Map<String, dynamic>) {
        return FeedModel.fromApiJson(item).copyWith(
          isUserPost: true,
          likesCount: 0,
          commentsCount: 0,
        );
      }
    }
    return null;
  }

  FeedModel createLocalUserPost({
    required String content,
    required String category,
  }) {
    final now = DateTime.now();
    final seed = now.microsecondsSinceEpoch;
    return FeedModel(
      id: 'user-$seed',
      title: _deriveUserTitle(content),
      description: content.trim(),
      category: category,
      createdAt: now,
      likesCount: 0,
      commentsCount: 0,
      isUserPost: true,
    );
  }

  FeedModel applyPresentationState(
    FeedModel item, {
    required Set<String> likedIds,
    required Set<String> bookmarkedIds,
  }) {
    final seed = item.id.codeUnits.fold<int>(0, (sum, code) => sum + code);
    final ageMinutes = DateTime.now()
        .difference(item.createdAt)
        .inMinutes
        .clamp(0, 60 * 24 * 30);
    final userLiked = likedIds.contains(item.id);

    final maxLikes = 400 + (seed % 101);
    int generatedLikes = 0;
    if (ageMinutes >= 10) {
      final elapsed = ageMinutes - 10;
      final stepMinutes = 6 + (seed % 5); // 6..10 min
      final increments = elapsed ~/ stepMinutes;
      final perStep = 1 + ((seed ~/ 5) % 3); // 1..3
      final jitter = ((elapsed + seed) % 13 == 0) ? 1 : 0;
      generatedLikes = (increments * perStep) + jitter;
    }

    final likes = min(
        max(item.likesCount, generatedLikes) + (userLiked ? 1 : 0), maxLikes);

    return item.copyWith(
      likesCount: likes.clamp(0, maxLikes),
      commentsCount: item.commentsCount.clamp(0, 9999),
      isLiked: userLiked,
      isBookmarked: bookmarkedIds.contains(item.id),
    );
  }

  Future<void> ensureDailyAiFeedsGenerated() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _dateKey(DateTime.now());
    final lastGeneratedDate = prefs.getString(_aiGenerationDateKey);
    if (lastGeneratedDate == today) {
      return;
    }

    final sessionCookie = prefs.getString('session_cookie');
    final endpoints = <Uri>[
      Uri.parse('${AppConstants.baseUrl}/feeds/generate-daily'),
      Uri.parse('${AppConstants.baseUrl}/feeds/generate-ai'),
      Uri.parse('${AppConstants.baseUrl}/feeds/generate'),
    ];

    final body = <String, dynamic>{
      'count': 10,
      'topics': const ['Health', 'Wellness', 'Recipes', 'Lifestyle'],
      'source': 'openrouter',
    };

    for (final uri in endpoints) {
      try {
        final response = await _client
            .post(
              uri,
              headers: _jsonHeaders(
                sessionCookie: sessionCookie,
                withBody: true,
              ),
              body: jsonEncode(body),
            )
            .timeout(const Duration(seconds: 20));
        if (response.statusCode >= 200 && response.statusCode < 300) {
          await prefs.setString(_aiGenerationDateKey, today);
          return;
        }
      } catch (_) {
        // Try next endpoint and keep app stable.
      }
    }
  }

  Future<void> cleanupExpiredRemotePosts() async {
    final prefs = await SharedPreferences.getInstance();
    final sessionCookie = prefs.getString('session_cookie');
    final endpoints = <(String, Uri)>[
      ('DELETE', Uri.parse('${AppConstants.baseUrl}/feeds/expired')),
      ('POST', Uri.parse('${AppConstants.baseUrl}/feeds/cleanup-expired')),
    ];

    for (final endpoint in endpoints) {
      try {
        final method = endpoint.$1;
        final uri = endpoint.$2;
        final request = http.Request(method, uri);
        request.headers.addAll(_jsonHeaders(
          sessionCookie: sessionCookie,
          withBody: method == 'POST',
        ));
        final streamed =
            await _client.send(request).timeout(const Duration(seconds: 12));
        if (streamed.statusCode >= 200 && streamed.statusCode < 300) {
          return;
        }
      } catch (_) {
        // Fallback to next cleanup endpoint.
      }
    }
  }

  Future<BackendValidationStatus> validateBackendStatus() async {
    final checks = <Uri>[
      Uri.parse('${AppConstants.baseUrl}/health'),
      Uri.parse('${AppConstants.baseUrl}/healthz'),
    ];
    for (final uri in checks) {
      try {
        final response = await _client.get(uri, headers: const {
          'Accept': 'application/json'
        }).timeout(const Duration(seconds: 8));
        if (response.statusCode < 200 || response.statusCode >= 300) {
          continue;
        }
        final decoded = jsonDecode(response.body);
        if (decoded is! Map<String, dynamic>) {
          continue;
        }
        return BackendValidationStatus(
          serverReachable: true,
          postgresConnected: _extractServiceStatus(decoded, const [
            'postgres',
            'postgresql',
            'db',
            'database',
            'primary_db',
          ]),
          mongoConnected: _extractServiceStatus(decoded, const [
            'mongo',
            'mongodb',
            'logs',
            'log_db',
          ]),
          checkedAt: DateTime.now(),
        );
      } catch (_) {
        // Try next health endpoint.
      }
    }

    return BackendValidationStatus(
      serverReachable: false,
      postgresConnected: false,
      mongoConnected: false,
      checkedAt: DateTime.now(),
    );
  }

  bool isExpired(DateTime createdAt) {
    return DateTime.now().difference(createdAt) > _expiryWindow;
  }

  List<FeedModel> pruneExpired(List<FeedModel> posts) {
    return posts.where((item) => !isExpired(item.createdAt)).toList();
  }

  List<FeedComment> _parseCommentList(Object? decoded, String postId) {
    if (decoded is List) {
      return decoded
          .whereType<Map<String, dynamic>>()
          .map((item) => FeedComment.fromApiJson(item, postId))
          .where((item) => item.content.trim().isNotEmpty)
          .toList();
    }

    if (decoded is Map<String, dynamic>) {
      final dynamic list = decoded['comments'] ??
          decoded['items'] ??
          decoded['data'] ??
          decoded['rows'];
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map((item) => FeedComment.fromApiJson(item, postId))
            .where((item) => item.content.trim().isNotEmpty)
            .toList();
      }
    }

    return const [];
  }

  List<FeedModel> _parseFeedList(Object? decoded) {
    if (decoded is List) {
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(FeedModel.fromApiJson)
          .toList();
    }

    if (decoded is Map<String, dynamic>) {
      final dynamic list =
          decoded['feeds'] ?? decoded['items'] ?? decoded['data'];
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(FeedModel.fromApiJson)
            .toList();
      }
    }

    return const [];
  }

  List<FeedModel> _withSeedFallback(List<FeedModel> remoteItems) {
    final normalizedRemote = pruneExpired(
      remoteItems.map((item) => item.copyWith(isUserPost: false)).toList(),
    );
    if (normalizedRemote.length >= 8) {
      normalizedRemote.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return normalizedRemote;
    }

    final usedIds = normalizedRemote.map((item) => item.id).toSet();
    final merged = <FeedModel>[
      ...normalizedRemote,
      ..._seededCommunityPosts.where((item) => !usedIds.contains(item.id)),
    ];
    merged.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return merged.take(_maxRemoteItems).toList();
  }

  bool _extractServiceStatus(Map<String, dynamic> source, List<String> keys) {
    for (final key in keys) {
      if (!source.containsKey(key)) {
        continue;
      }
      final raw = source[key];
      final parsed = _coerceStatus(raw);
      if (parsed != null) {
        return parsed;
      }
    }

    final nested = source['services'];
    if (nested is Map<String, dynamic>) {
      for (final key in keys) {
        if (!nested.containsKey(key)) {
          continue;
        }
        final parsed = _coerceStatus(nested[key]);
        if (parsed != null) {
          return parsed;
        }
      }
    }

    return false;
  }

  bool? _coerceStatus(Object? value) {
    if (value is bool) {
      return value;
    }
    if (value is num) {
      return value > 0;
    }
    if (value is Map<String, dynamic>) {
      final dynamic status =
          value['status'] ?? value['connected'] ?? value['ok'];
      return _coerceStatus(status);
    }
    final text = value?.toString().toLowerCase().trim();
    if (text == null || text.isEmpty) {
      return null;
    }
    if (text.contains('ok') ||
        text.contains('up') ||
        text.contains('healthy') ||
        text.contains('connected') ||
        text == 'true') {
      return true;
    }
    if (text.contains('down') ||
        text.contains('fail') ||
        text.contains('error') ||
        text.contains('disconnected') ||
        text == 'false') {
      return false;
    }
    return null;
  }

  Map<String, String> _jsonHeaders({
    String? sessionCookie,
    bool withBody = false,
  }) {
    return {
      'Accept': 'application/json',
      if (withBody) 'Content-Type': 'application/json',
      if (sessionCookie != null && sessionCookie.isNotEmpty)
        'Cookie': sessionCookie,
    };
  }

  static String _deriveUserTitle(String content) {
    final words =
        content.trim().split(RegExp(r'\s+')).where((word) => word.isNotEmpty);
    if (words.isEmpty) {
      return 'A quiet thought';
    }
    final preview = words.take(6).join(' ');
    return words.length > 6 ? '$preview...' : preview;
  }

  String _dateKey(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  List<FeedModel> get _seededCommunityPosts {
    final now = DateTime.now();
    return [
      FeedModel(
        id: 'ai-seed-1',
        title: 'Hydration rhythm for long workdays',
        description:
            'Keep one filled bottle nearby and drink a few sips every 45 minutes. Small consistency feels easier than catch-up hydration.',
        category: 'Health',
        createdAt: now.subtract(const Duration(hours: 2, minutes: 10)),
        likesCount: 0,
        commentsCount: 0,
      ),
      FeedModel(
        id: 'ai-seed-2',
        title: 'Gentle evening reset routine',
        description:
            'Lower screen brightness, stretch for five minutes, then take a warm shower. The body reads these cues as safety and rest.',
        category: 'Wellness',
        createdAt: now.subtract(const Duration(hours: 3, minutes: 35)),
        likesCount: 0,
        commentsCount: 0,
      ),
      FeedModel(
        id: 'ai-seed-3',
        title: 'Fast protein breakfast bowl',
        description:
            'Use yogurt, fruit, and seeds for a quick breakfast that keeps energy stable without heavy prep.',
        category: 'Recipes',
        createdAt: now.subtract(const Duration(hours: 4, minutes: 5)),
        likesCount: 0,
        commentsCount: 0,
      ),
      FeedModel(
        id: 'ai-seed-4',
        title: 'Micro habits for calmer mornings',
        description:
            'Pick one non-negotiable ritual like sunlight on your face or one glass of water before your phone.',
        category: 'Lifestyle',
        createdAt: now.subtract(const Duration(hours: 5, minutes: 22)),
        likesCount: 0,
        commentsCount: 0,
      ),
      FeedModel(
        id: 'ai-seed-5',
        title: 'Desk stretch in under 3 minutes',
        description:
            'Neck rolls, shoulder circles, and ankle pumps can reduce stiffness when your day is full of calls.',
        category: 'Health',
        createdAt: now.subtract(const Duration(hours: 7, minutes: 15)),
        likesCount: 0,
        commentsCount: 0,
      ),
      FeedModel(
        id: 'ai-seed-6',
        title: 'High-fiber lunch idea',
        description:
            'Mix cooked lentils, chopped cucumber, tomato, lemon, and olive oil for a quick bowl with stable afternoon energy.',
        category: 'Recipes',
        createdAt: now.subtract(const Duration(hours: 8, minutes: 42)),
        likesCount: 0,
        commentsCount: 0,
      ),
      FeedModel(
        id: 'ai-seed-7',
        title: 'Protecting quiet focus blocks',
        description:
            'Group notifications into two windows a day so your mind gets longer uninterrupted cycles.',
        category: 'Lifestyle',
        createdAt: now.subtract(const Duration(hours: 10, minutes: 12)),
        likesCount: 0,
        commentsCount: 0,
      ),
      FeedModel(
        id: 'ai-seed-8',
        title: 'Supportive self-talk prompt',
        description:
            'When you miss a routine, say: I can restart in one minute. This reduces shame and helps consistency.',
        category: 'Wellness',
        createdAt: now.subtract(const Duration(hours: 12, minutes: 30)),
        likesCount: 0,
        commentsCount: 0,
      ),
      FeedModel(
        id: 'ai-seed-9',
        title: 'Simple anti-bloat dinner',
        description:
            'Try rice, steamed vegetables, and curd for a lighter meal on days when digestion feels sensitive.',
        category: 'Recipes',
        createdAt: now.subtract(const Duration(hours: 15, minutes: 10)),
        likesCount: 0,
        commentsCount: 0,
      ),
      FeedModel(
        id: 'ai-seed-10',
        title: 'Weekend planning without pressure',
        description:
            'Pick two must-do tasks and one rest block. Balanced plans are more likely to be completed.',
        category: 'Wellness',
        createdAt: now.subtract(const Duration(hours: 19, minutes: 5)),
        likesCount: 0,
        commentsCount: 0,
      ),
    ];
  }
}
