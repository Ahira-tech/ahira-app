import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/feed_comment.dart';
import '../models/feed_model.dart';
import '../services/feed_service.dart';

class FeedProvider extends ChangeNotifier {
  final FeedService _service;

  FeedProvider({FeedService? service}) : _service = service ?? FeedService();

  final List<FeedModel> _remoteFeeds = [];
  final List<FeedModel> _userPosts = [];
  final Set<String> _likedIds = <String>{};
  final Set<String> _bookmarkedIds = <String>{};
  final Map<String, List<FeedComment>> _commentsByPost =
      <String, List<FeedComment>>{};
  final Map<String, FeedModel> _postLookup = <String, FeedModel>{};
  final Map<String, List<FeedComment>> _sortedCommentsCache =
      <String, List<FeedComment>>{};
  final Set<String> _loadingCommentsFor = <String>{};
  final Set<String> _submittingCommentsFor = <String>{};
  final Set<String> _busyPostActions = <String>{};

  bool _loading = false;
  bool _posting = false;
  bool _initialized = false;
  bool _validatingBackend = false;
  String _selectedCategory = 'All';
  String? _error;
  BackendValidationStatus? _backendStatus;
  DateTime? _lastBackendCheckedAt;
  List<String> _cachedCategories = const ['All'];
  List<FeedModel> _cachedYourPosts = const [];
  List<FeedModel> _cachedCommunityPosts = const [];
  List<FeedModel> _cachedTimelinePosts = const [];
  List<FeedModel> _cachedSavedPosts = const [];
  bool _cacheDirty = true;

  bool get loading => _loading;
  bool get posting => _posting;
  bool get initialized => _initialized;
  String get selectedCategory => _selectedCategory;
  String? get error => _error;
  BackendValidationStatus? get backendStatus => _backendStatus;
  String? get backendWarning => _backendStatus?.warningMessage;
  bool get backendHealthy => _backendStatus?.isHealthy ?? true;

  List<String> get categories {
    _ensureCache();
    return _cachedCategories;
  }

  List<FeedModel> get yourPosts {
    _ensureCache();
    return _cachedYourPosts;
  }

  List<FeedModel> get communityPosts {
    _ensureCache();
    return _cachedCommunityPosts;
  }

  List<FeedModel> get timelinePosts {
    _ensureCache();
    return _cachedTimelinePosts;
  }

  List<FeedModel> get savedPosts {
    _ensureCache();
    return _cachedSavedPosts;
  }

  List<FeedComment> commentsForPost(String postId) {
    return _sortedCommentsCache.putIfAbsent(postId, () {
      final items = _commentsByPost[postId] ?? const <FeedComment>[];
      final copy = List<FeedComment>.from(items)
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      return List<FeedComment>.unmodifiable(copy);
    });
  }

  bool isCommentsLoading(String postId) => _loadingCommentsFor.contains(postId);
  bool isCommentSubmitting(String postId) =>
      _submittingCommentsFor.contains(postId);
  bool isPostActionBusy(String postId, String action) =>
      _busyPostActions.contains('$action::$postId');

  Future<void> initialize() async {
    if (_initialized) {
      return;
    }
    _initialized = true;

    try {
      await _hydrateFromCache();
    } catch (error) {
      _error = 'Unable to load feeds right now.';
      _loading = false;
      debugPrint('Feed cache hydration skipped: $error');
      notifyListeners();
    }
    unawaited(refresh(silent: true));
  }

  Future<void> refresh({bool silent = false}) async {
    if (_loading) {
      return;
    }
    if (!silent) {
      _loading = true;
      _error = null;
      notifyListeners();
    }

    try {
      await _service.ensureDailyAiFeedsGenerated();
      unawaited(_service.cleanupExpiredRemotePosts());
      final fresh = await _service.fetchRemoteFeeds();
      _remoteFeeds
        ..clear()
        ..addAll(fresh);
      _pruneExpired();
      _invalidateComputedState();
      _error = null;
      await _validateBackendIfNeeded();
    } catch (error) {
      if (_remoteFeeds.isEmpty && _userPosts.isEmpty) {
        _error = 'Unable to refresh feeds right now.';
      } else {
        _error = null;
      }
      debugPrint('Feed refresh skipped: $error');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> revalidateBackend() async {
    await _validateBackendIfNeeded(force: true);
  }

  Future<void> createPost({
    required String content,
    required String category,
  }) async {
    if (_posting) {
      return;
    }
    final trimmed = content.trim();
    if (trimmed.isEmpty) {
      return;
    }

    _posting = true;
    final localPost = _service.createLocalUserPost(
      content: trimmed,
      category: category,
    );
    _userPosts
      ..insert(0, localPost)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _invalidateComputedState();
    await _service.saveUserPosts(_userPosts);
    notifyListeners();

    try {
      final remoteVersion = await _service.createRemotePost(
        content: trimmed,
        category: category,
        title: localPost.displayTitle,
      );
      if (remoteVersion != null) {
        final index = _userPosts.indexWhere((item) => item.id == localPost.id);
        if (index != -1) {
          _userPosts[index] = remoteVersion.copyWith(
            likesCount: 0,
            commentsCount: 0,
            isUserPost: true,
          );
          _invalidateComputedState();
          await _service.saveUserPosts(_userPosts);
        }
      }
    } catch (error) {
      debugPrint('Feed post sync skipped: $error');
    } finally {
      _posting = false;
      notifyListeners();
    }
  }

  Future<void> loadComments(String postId, {bool forceRefresh = false}) async {
    if (postId.trim().isEmpty || _loadingCommentsFor.contains(postId)) {
      return;
    }
    if (!forceRefresh && _commentsByPost.containsKey(postId)) {
      return;
    }

    _loadingCommentsFor.add(postId);
    notifyListeners();

    try {
      final fresh = await _service.fetchComments(postId);
      _commentsByPost[postId] = fresh;
      _sortedCommentsCache.remove(postId);
      _syncCommentCount(postId, fresh.length);
      await _service.saveCommentsCache(_commentsByPost);
    } catch (error) {
      debugPrint('Comment refresh skipped: $error');
    } finally {
      _loadingCommentsFor.remove(postId);
      notifyListeners();
    }
  }

  Future<bool> addComment({
    required String postId,
    required String content,
    String authorName = 'You',
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty || postId.trim().isEmpty) {
      return false;
    }
    if (_submittingCommentsFor.contains(postId)) {
      return false;
    }

    _submittingCommentsFor.add(postId);

    final optimistic = FeedComment(
      id: 'local-${DateTime.now().microsecondsSinceEpoch}',
      postId: postId,
      authorName: authorName.trim().isEmpty ? 'You' : authorName.trim(),
      content: trimmed,
      createdAt: DateTime.now(),
      pendingSync: true,
    );

    final current = List<FeedComment>.from(_commentsByPost[postId] ?? const []);
    current.add(optimistic);
    _commentsByPost[postId] = current;
    _sortedCommentsCache.remove(postId);
    _syncCommentCount(postId, current.length);
    notifyListeners();
    await _service.saveCommentsCache(_commentsByPost);

    try {
      final remote = await _service.createRemoteComment(
        postId: postId,
        content: trimmed,
        authorName: optimistic.authorName,
      );
      if (remote != null) {
        final updated =
            List<FeedComment>.from(_commentsByPost[postId] ?? const []);
        final index = updated.indexWhere((item) => item.id == optimistic.id);
        if (index != -1) {
          updated[index] = remote;
          _commentsByPost[postId] = updated;
          _sortedCommentsCache.remove(postId);
          _syncCommentCount(postId, updated.length);
          await _service.saveCommentsCache(_commentsByPost);
        }
        return true;
      }
      return false;
    } catch (error) {
      debugPrint('Comment sync skipped: $error');
      return false;
    } finally {
      _submittingCommentsFor.remove(postId);
      notifyListeners();
    }
  }

  Future<void> toggleLike(String id) async {
    final key = 'like::$id';
    if (_busyPostActions.contains(key)) {
      return;
    }
    _busyPostActions.add(key);
    try {
      if (_likedIds.contains(id)) {
        _likedIds.remove(id);
      } else {
        _likedIds.add(id);
      }
      _invalidateComputedState();
      notifyListeners();
      await _service.saveLikedIds(_likedIds);
    } finally {
      _busyPostActions.remove(key);
      notifyListeners();
    }
  }

  Future<void> toggleBookmark(String id) async {
    final key = 'bookmark::$id';
    if (_busyPostActions.contains(key)) {
      return;
    }
    _busyPostActions.add(key);
    try {
      if (_bookmarkedIds.contains(id)) {
        _bookmarkedIds.remove(id);
      } else {
        _bookmarkedIds.add(id);
      }
      _invalidateComputedState();
      notifyListeners();
      await _service.saveBookmarkedIds(_bookmarkedIds);
    } finally {
      _busyPostActions.remove(key);
      notifyListeners();
    }
  }

  void setCategory(String value) {
    if (_selectedCategory == value) {
      return;
    }
    _selectedCategory = value;
    _invalidateComputedState();
    notifyListeners();
  }

  FeedModel? findById(String id) {
    _ensureCache();
    final item = _postLookup[id];
    if (item != null) {
      return item;
    }
    return null;
  }

  Future<void> _validateBackendIfNeeded({bool force = false}) async {
    if (_validatingBackend) {
      return;
    }
    if (!force &&
        _lastBackendCheckedAt != null &&
        DateTime.now().difference(_lastBackendCheckedAt!) <
            const Duration(minutes: 8)) {
      return;
    }

    _validatingBackend = true;
    try {
      _backendStatus = await _service.validateBackendStatus();
      _lastBackendCheckedAt = _backendStatus?.checkedAt;
      notifyListeners();
    } catch (error) {
      debugPrint('Backend validation skipped: $error');
    } finally {
      _validatingBackend = false;
    }
  }

  Future<void> _hydrateFromCache() async {
    _loading = true;
    notifyListeners();

    try {
      final results = await Future.wait<dynamic>([
        _service.loadCachedRemoteFeeds(),
        _service.loadUserPosts(),
        _service.loadLikedIds(),
        _service.loadBookmarkedIds(),
        _service.loadCommentsCache(),
      ]);

      _remoteFeeds
        ..clear()
        ..addAll(results[0] as List<FeedModel>);
      _userPosts
        ..clear()
        ..addAll(results[1] as List<FeedModel>);
      _likedIds
        ..clear()
        ..addAll(results[2] as Set<String>);
      _bookmarkedIds
        ..clear()
        ..addAll(results[3] as Set<String>);
      _commentsByPost
        ..clear()
        ..addAll(results[4] as Map<String, List<FeedComment>>);

      _pruneExpired();
      _invalidateComputedState();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void _pruneExpired() {
    final remotePruned = _service.pruneExpired(_remoteFeeds);
    final userPruned = _service.pruneExpired(_userPosts);
    _remoteFeeds
      ..clear()
      ..addAll(remotePruned);
    _userPosts
      ..clear()
      ..addAll(userPruned);

    final validPostIds = {
      ..._remoteFeeds.map((item) => item.id),
      ..._userPosts.map((item) => item.id)
    };
    final orphanKeys = _commentsByPost.keys
        .where((postId) => !validPostIds.contains(postId))
        .toList(growable: false);
    for (final key in orphanKeys) {
      _commentsByPost.remove(key);
      _sortedCommentsCache.remove(key);
    }

    for (final postId in validPostIds) {
      final comments = _commentsByPost[postId];
      if (comments == null) {
        continue;
      }
      _syncCommentCount(postId, comments.length);
    }
  }

  void _syncCommentCount(String postId, int commentCount) {
    final safeCount = commentCount.clamp(0, 9999);
    final userIndex = _userPosts.indexWhere((item) => item.id == postId);
    if (userIndex != -1) {
      _userPosts[userIndex] =
          _userPosts[userIndex].copyWith(commentsCount: safeCount);
      _invalidateComputedState();
      unawaited(_service.saveUserPosts(_userPosts));
    }
    final remoteIndex = _remoteFeeds.indexWhere((item) => item.id == postId);
    if (remoteIndex != -1) {
      _remoteFeeds[remoteIndex] =
          _remoteFeeds[remoteIndex].copyWith(commentsCount: safeCount);
      _invalidateComputedState();
      unawaited(_service.saveCachedRemoteFeeds(_remoteFeeds));
    }
  }

  void _ensureCache() {
    if (!_cacheDirty) {
      return;
    }

    final categoryValues = <String>{
      'All',
      ..._userPosts.map((item) => item.category),
      ..._remoteFeeds.map((item) => item.category),
    }.toList()
      ..sort();
    categoryValues.remove('All');
    _cachedCategories = List<String>.unmodifiable(['All', ...categoryValues]);

    final allDecoratedUserPosts = _decorate(_userPosts);
    final allDecoratedRemotePosts = _decorate(_remoteFeeds);
    final decoratedUserPosts = _applyFilter(allDecoratedUserPosts);
    final decoratedRemotePosts = _applyFilter(allDecoratedRemotePosts);
    final merged = [...decoratedUserPosts, ...decoratedRemotePosts]
      ..sort(_timelineComparator);

    _cachedYourPosts = List<FeedModel>.unmodifiable(decoratedUserPosts);
    _cachedCommunityPosts = List<FeedModel>.unmodifiable(decoratedRemotePosts);
    _cachedTimelinePosts = List<FeedModel>.unmodifiable(merged);
    _cachedSavedPosts = List<FeedModel>.unmodifiable(
      [...allDecoratedUserPosts, ...allDecoratedRemotePosts]
          .where((item) => item.isBookmarked),
    );

    _postLookup
      ..clear()
      ..addEntries(
        [
          ...allDecoratedUserPosts,
          ...allDecoratedRemotePosts,
        ].map((item) => MapEntry(item.id, item)),
      );

    _cacheDirty = false;
  }

  void _invalidateComputedState() {
    _cacheDirty = true;
  }

  List<FeedModel> _decorate(List<FeedModel> items) {
    final decorated =
        items.where((item) => !_service.isExpired(item.createdAt)).map((item) {
      final commentCount = max(
        item.commentsCount,
        (_commentsByPost[item.id] ?? const <FeedComment>[]).length,
      );
      return _service.applyPresentationState(
        item.copyWith(commentsCount: commentCount),
        likedIds: _likedIds,
        bookmarkedIds: _bookmarkedIds,
      );
    }).toList();
    decorated.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return decorated;
  }

  List<FeedModel> _applyFilter(List<FeedModel> items) {
    if (_selectedCategory == 'All') {
      return List<FeedModel>.from(items);
    }
    return items
        .where((item) => item.category == _selectedCategory)
        .toList(growable: false);
  }

  int _timelineComparator(FeedModel a, FeedModel b) {
    if (a.isUserPost && !b.isUserPost) {
      return -1;
    }
    if (!a.isUserPost && b.isUserPost) {
      return 1;
    }
    return b.createdAt.compareTo(a.createdAt);
  }
}
