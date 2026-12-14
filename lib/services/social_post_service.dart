import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class SocialPostService {
  SocialPostService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;
  final SupabaseClient _client;
  static const _bucket = 'nova-posts';

  String get currentUserId => _uid;

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Please sign in first.');
    return id;
  }

  Future<List<Map<String, dynamic>>> loadFeed({
    int limit = 50,
    bool followingOnly = false,
  }) async {
    final uid = _uid;
    final columns = 'id,user_id,caption,media_url,media_path,media_type,created_at,profiles!posts_user_id_fkey(username,display_name,avatar_url)';
    final rows = followingOnly
        ? await _loadFollowingPosts(uid, columns, limit)
        : await _client.from('posts')
            .select(columns)
            .order('created_at', ascending: false)
            .limit(limit);
    final posts = List<Map<String, dynamic>>.from(rows);
    if (posts.isEmpty) return posts;

    // nova-posts is private: resolve each stored object path to a fresh URL.
    for (final post in posts) {
      final path = post['media_path']?.toString();
      if (path != null && path.isNotEmpty) {
        post['media_url'] = await _client.storage.from(_bucket).createSignedUrl(path, 60 * 60);
      }
    }

    final ids = posts.map((p) => p['id'] as String).toList();
    final likes = await _client.from('post_likes').select('post_id,user_id').inFilter('post_id', ids);
    final comments = await _client.from('comments').select('post_id').inFilter('post_id', ids);
    final likedByMe = <String>{};
    final likeCounts = <String,int>{};
    final commentCounts = <String,int>{};
    for (final row in likes) {
      final id = row['post_id'] as String;
      likeCounts[id] = (likeCounts[id] ?? 0) + 1;
      if (row['user_id'] == _uid) likedByMe.add(id);
    }
    for (final row in comments) {
      final id = row['post_id'] as String;
      commentCounts[id] = (commentCounts[id] ?? 0) + 1;
    }
    return posts.map((p) {
      final id = p['id'] as String;
      return {...p, 'like_count': likeCounts[id] ?? 0, 'comment_count': commentCounts[id] ?? 0, 'liked_by_me': likedByMe.contains(id)};
    }).toList();
  }

  Future<List<Map<String, dynamic>>> _loadFollowingPosts(
    String uid,
    String columns,
    int limit,
  ) async {
    final followRows = await _client
        .from('follows')
        .select('following_id')
        .eq('follower_id', uid);
    final authorIds = <String>{
      uid,
      ...followRows.map((row) => row['following_id'].toString()),
    };
    final rows = await _client
        .from('posts')
        .select(columns)
        .inFilter('user_id', authorIds.toList())
        .order('created_at', ascending: false)
        .limit(limit);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<Map<String, dynamic>> loadCreatorInsights() async {
    final uid = _uid;
    final ownPosts = await _client
        .from('posts')
        .select('id,caption,created_at')
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(100);
    final postRows = List<Map<String, dynamic>>.from(ownPosts);
    final postIds = postRows.map((row) => row['id'].toString()).toList();

    final followers = await _client
        .from('follows')
        .select('follower_id')
        .eq('following_id', uid);
    final following = await _client
        .from('follows')
        .select('following_id')
        .eq('follower_id', uid);

    var likes = <Map<String, dynamic>>[];
    var comments = <Map<String, dynamic>>[];
    if (postIds.isNotEmpty) {
      final likeRows = await _client
          .from('post_likes')
          .select('post_id')
          .inFilter('post_id', postIds)
          .limit(5000);
      final commentRows = await _client
          .from('comments')
          .select('post_id')
          .inFilter('post_id', postIds)
          .limit(5000);
      likes = List<Map<String, dynamic>>.from(likeRows);
      comments = List<Map<String, dynamic>>.from(commentRows);
    }

    final likesByPost = <String, int>{};
    final commentsByPost = <String, int>{};
    for (final row in likes) {
      final id = row['post_id'].toString();
      likesByPost[id] = (likesByPost[id] ?? 0) + 1;
    }
    for (final row in comments) {
      final id = row['post_id'].toString();
      commentsByPost[id] = (commentsByPost[id] ?? 0) + 1;
    }
    final ranked = postRows.map((post) {
      final id = post['id'].toString();
      final likeCount = likesByPost[id] ?? 0;
      final commentCount = commentsByPost[id] ?? 0;
      return {
        'caption': post['caption']?.toString() ?? '',
        'likes': likeCount,
        'comments': commentCount,
        'interactions': likeCount + commentCount,
      };
    }).toList()
      ..sort((a, b) => (b['interactions'] as int).compareTo(a['interactions'] as int));

    return {
      'posts': postRows.length,
      'followers': followers.length,
      'following': following.length,
      'likes': likes.length,
      'comments': comments.length,
      'top_post': ranked.isEmpty ? null : ranked.first,
    };
  }


  /// Loads only the signed-in creator's posts for their own profile grid.
  Future<List<Map<String, dynamic>>> loadMyPosts({int limit = 100}) async {
    final uid = _uid;
    final rows = await _client
        .from('posts')
        .select('id,caption,media_path,media_type,created_at')
        .eq('user_id', uid)
        .order('created_at', ascending: false)
        .limit(limit.clamp(1, 100));
    final posts = List<Map<String, dynamic>>.from(rows);
    for (final post in posts) {
      final path = post['media_path']?.toString();
      if (path != null && path.isNotEmpty) {
        post['media_url'] = await _client.storage
            .from(_bucket)
            .createSignedUrl(path, 60 * 60);
      }
    }
    return posts;
  }

  Future<void> createPost({required String caption, File? image}) async {
    final uid = _uid;
    String? mediaPath;
    String? mediaUrl;
    var mediaType = 'text';
    if (image != null) {
      final ext = image.path.split('.').last.toLowerCase();
      final safeExt = const {'jpg', 'jpeg', 'png', 'webp'}.contains(ext) ? ext : 'jpg';
      final mime = safeExt == 'png' ? 'image/png' : safeExt == 'webp' ? 'image/webp' : 'image/jpeg';
      mediaPath = '$uid/posts/${DateTime.now().microsecondsSinceEpoch}.$safeExt';
      await _client.storage.from(_bucket).upload(mediaPath, image,
        fileOptions: FileOptions(contentType: mime));
      mediaUrl = await _client.storage.from(_bucket).createSignedUrl(mediaPath, 60 * 60);
      mediaType = 'image';
    }
    try {
      await _client.from('posts').insert({
        'user_id': uid, 'caption': caption.trim(),
        'media_url': mediaUrl, 'media_path': mediaPath, 'media_type': mediaType,
      });
    } catch (_) {
      if (mediaPath != null) {
        try { await _client.storage.from(_bucket).remove([mediaPath]); } catch (_) {}
      }
      rethrow;
    }
  }

  Future<bool> toggleLike(String postId, bool currentlyLiked) async {
    final uid = _uid;
    if (currentlyLiked) {
      await _client.from('post_likes').delete().eq('post_id', postId).eq('user_id', uid);
      return false;
    }
    await _client.from('post_likes').upsert(
      {'post_id': postId, 'user_id': uid},
      onConflict: 'post_id,user_id',
      ignoreDuplicates: true,
    );
    return true;
  }

  Future<Map<String, dynamic>> loadInteractionSummary(String postId) async {
    final uid = _uid;
    final likes = await _client.from('post_likes').select('user_id').eq('post_id', postId);
    final comments = await _client.from('comments').select('id').eq('post_id', postId);
    final likeRows = List<Map<String, dynamic>>.from(likes);
    return {
      'like_count': likeRows.length,
      'comment_count': comments.length,
      'liked_by_me': likeRows.any((row) => row['user_id'] == uid),
    };
  }

  RealtimeChannel watchPostInteractions(
    String postId,
    void Function() onChanged,
  ) {
    return _client.channel('post-interactions-$postId')
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'post_likes',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'post_id',
          value: postId,
        ),
        callback: (_) => onChanged(),
      )
      ..onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'comments',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'post_id',
          value: postId,
        ),
        callback: (_) => onChanged(),
      )
      ..subscribe();
  }

  Future<void> addComment(String postId, String body) async {
    final text = body.trim();
    if (text.isEmpty) return;
    await _client.from('comments').insert({'post_id': postId, 'user_id': _uid, 'body': text});
  }

  Future<void> deleteComment(String commentId) async {
    await _client.from('comments').delete().eq('id', commentId).eq('user_id', _uid);
  }

  Future<List<Map<String, dynamic>>> loadComments(String postId) async {
    final rows = await _client.from('comments')
      .select('id,body,created_at,user_id,profiles!comments_user_id_fkey(username,display_name,avatar_url)')
      .eq('post_id', postId).order('created_at');
    return List<Map<String, dynamic>>.from(rows);
  }
}
