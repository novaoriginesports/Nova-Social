import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Real social content operations backed by the signed-in Supabase account.
class SocialContentService {
  SocialContentService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String get _uid {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Sign in to use LUMIO.');
    }
    return user.id;
  }

  Future<Map<String, int>> loadMyStats() async {
    final uid = _uid;
    final posts = await _client.from('posts').select('id').eq('user_id', uid);
    final followers =
        await _client.from('follows').select('follower_id').eq('following_id', uid);
    final following =
        await _client.from('follows').select('following_id').eq('follower_id', uid);
    return {
      'posts': posts.length,
      'followers': followers.length,
      'following': following.length,
    };
  }

  Future<List<Map<String, dynamic>>> loadMyPosts() async {
    final rows = await _client
        .from('posts')
        .select('id,user_id,caption,media_url,media_path,media_type,created_at')
        .eq('user_id', _uid)
        .order('created_at', ascending: false)
        .limit(100);
    return _resolveMedia(rows);
  }

  Future<List<Map<String, dynamic>>> loadFeed() async {
    final rows = await _client
        .from('posts')
        .select(
          'id,user_id,caption,media_url,media_path,media_type,created_at,'
          'profiles!posts_user_id_fkey(username,display_name,avatar_url)',
        )
        .order('created_at', ascending: false)
        .limit(60);
    return _resolveMedia(rows);
  }

  Future<List<Map<String, dynamic>>> _resolveMedia(
    List<Map<String, dynamic>> rows,
  ) async {
    final resolved = <Map<String, dynamic>>[];
    for (final source in rows) {
      final row = Map<String, dynamic>.from(source);
      final mediaPath = (row['media_path'] ?? row['media_url']) as String?;
      if (mediaPath != null && mediaPath.isNotEmpty) {
        if (mediaPath.startsWith('http://') ||
            mediaPath.startsWith('https://')) {
          row['resolved_media_url'] = mediaPath;
        } else {
          row['resolved_media_url'] = await _client.storage
              .from('nova-posts')
              .createSignedUrl(mediaPath, 60 * 60);
        }
      }
      resolved.add(row);
    }
    return resolved;
  }

  Future<void> createPost({
    required String caption,
    File? image,
  }) async {
    final uid = _uid;
    String? mediaPath;
    var mediaType = 'text';

    if (image != null) {
      mediaPath = uid + '/posts/' +
          DateTime.now().microsecondsSinceEpoch.toString() + '.jpg';
      await _client.storage.from('nova-posts').upload(
            mediaPath,
            image,
            fileOptions: const FileOptions(contentType: 'image/jpeg'),
          );
      mediaType = 'image';
    }

    try {
      await _client.from('posts').insert({
        'user_id': uid,
        'caption': caption.trim(),
        'media_url': mediaPath,
        'media_path': mediaPath,
        'media_type': mediaType,
      });
    } catch (_) {
      if (mediaPath != null) {
        try {
          await _client.storage.from('nova-posts').remove([mediaPath]);
        } catch (_) {
          // Preserve the original post-insert error.
        }
      }
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> searchProfiles(String term) async {
    final uid = _uid;
    final query = term.trim().replaceAll(RegExp(r'[%_,()]'), ' ').trim();
    if (query.isEmpty) {
      final rows = await _client
          .from('profiles')
          .select('id,username,display_name,bio,avatar_url')
          .neq('id', uid)
          .order('created_at', ascending: false)
          .limit(40);
      return List<Map<String, dynamic>>.from(rows);
    }

    final rows = await _client
        .from('profiles')
        .select('id,username,display_name,bio,avatar_url')
        .neq('id', uid)
        .or('username.ilike.%' + query + '%,display_name.ilike.%' + query + '%')
        .limit(40);
    return List<Map<String, dynamic>>.from(rows);
  }

  Future<Set<String>> loadFollowingIds() async {
    final rows = await _client
        .from('follows')
        .select('following_id')
        .eq('follower_id', _uid);
    return rows.map((row) => row['following_id'] as String).toSet();
  }

  Future<bool> toggleFollow(String otherUserId) async {
    final uid = _uid;
    if (otherUserId == uid) {
      throw ArgumentError('You cannot follow your own account.');
    }
    final existing = await _client
        .from('follows')
        .select('follower_id')
        .eq('follower_id', uid)
        .eq('following_id', otherUserId)
        .maybeSingle();

    if (existing == null) {
      await _client.from('follows').insert({
        'follower_id': uid,
        'following_id': otherUserId,
      });
      return true;
    }

    await _client
        .from('follows')
        .delete()
        .eq('follower_id', uid)
        .eq('following_id', otherUserId);
    return false;
  }
}
