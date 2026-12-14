import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class ReelService {
  ReelService({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;
  final SupabaseClient _client;
  static const _bucket = 'nova-posts';
  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Please sign in to use NOVA Reels.');
    return id;
  }

  Future<List<Map<String, dynamic>>> loadReels({int limit = 50}) async {
    final uid = _uid;
    final rows = await _client.from('posts')
      .select('id,user_id,caption,media_url,media_path,created_at,profiles!posts_user_id_fkey(username,display_name,avatar_url)')
      .eq('media_type', 'video').order('created_at', ascending: false).limit(limit);
    final reels = List<Map<String, dynamic>>.from(rows);
    if (reels.isEmpty) return reels;
    for (final reel in reels) {
      final path = reel['media_path']?.toString();
      if (path != null && path.isNotEmpty) reel['media_url'] = await _client.storage.from(_bucket).createSignedUrl(path, 3600);
    }
    final ids = reels.map((r) => r['id'] as String).toList();
    final likes = await _client.from('post_likes').select('post_id,user_id').inFilter('post_id', ids);
    final comments = await _client.from('comments').select('post_id').inFilter('post_id', ids);
    final liked = <String>{};
    final likeCounts = <String,int>{};
    final commentCounts = <String,int>{};
    for (final row in likes) {
      final id = row['post_id'] as String;
      likeCounts[id] = (likeCounts[id] ?? 0) + 1;
      if (row['user_id'] == uid) liked.add(id);
    }
    for (final row in comments) {
      final id = row['post_id'] as String;
      commentCounts[id] = (commentCounts[id] ?? 0) + 1;
    }
    return reels.map((r) {
      final id = r['id'] as String;
      return {...r, 'like_count': likeCounts[id] ?? 0, 'comment_count': commentCounts[id] ?? 0, 'liked_by_me': liked.contains(id)};
    }).toList();
  }

  Future<void> createReel(File video, String caption) async {
    final uid = _uid;
    if (video.path.split('.').last.toLowerCase() != 'mp4') throw ArgumentError('Only MP4 videos are supported for Reels.');
    final path = '$uid/reels/${DateTime.now().microsecondsSinceEpoch}.mp4';
    await _client.storage.from(_bucket).upload(path, video, fileOptions: const FileOptions(contentType: 'video/mp4'));
    try {
      await _client.from('posts').insert({'user_id': uid, 'caption': caption, 'media_type': 'video', 'media_path': path, 'media_url': null});
    } catch (_) {
      try { await _client.storage.from(_bucket).remove([path]); } catch (_) {}
      rethrow;
    }
  }

  Future<void> toggleLike(String postId, bool currentlyLiked) async {
    final uid = _uid;
    if (currentlyLiked) {
      await _client.from('post_likes').delete().eq('post_id', postId).eq('user_id', uid);
    } else {
      await _client.from('post_likes').upsert({'post_id': postId, 'user_id': uid}, onConflict: 'post_id,user_id', ignoreDuplicates: true);
    }
  }

  Future<void> addComment(String postId, String body) async {
    final value = body.trim();
    if (value.isEmpty) return;
    await _client.from('comments').insert({'post_id': postId, 'user_id': _uid, 'body': value});
  }
}
