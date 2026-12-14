import 'package:supabase_flutter/supabase_flutter.dart';

class SocialDiscoveryService {
  SocialDiscoveryService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw StateError('Please sign in to discover NOVA creators.');
    return id;
  }

  /// Loads a bounded page of creators with viewer-specific follow state.
  /// Counts and follow state are calculated in Postgres, not by downloading
  /// the complete follows table to the phone.
  Future<List<Map<String, dynamic>>> loadPeople({
    int limit = 50,
    int offset = 0,
  }) async {
    _uid; // Enforce authenticated access before calling the RPC.
    final rows = await _client.rpc('nova_discover_people', params: {
      'p_limit': limit.clamp(1, 100),
      'p_offset': offset < 0 ? 0 : offset,
    });
    return List<Map<String, dynamic>>.from(rows);
  }

  /// Searches creator profiles on the server; results are bounded and include
  /// follower counts plus the current viewer's follow state.
  Future<List<Map<String, dynamic>>> searchPeople(
    String query, {
    int limit = 50,
    int offset = 0,
  }) async {
    _uid;
    final rows = await _client.rpc('nova_search_people', params: {
      'p_query': query.trim(),
      'p_limit': limit.clamp(1, 100),
      'p_offset': offset < 0 ? 0 : offset,
    });
    return List<Map<String, dynamic>>.from(rows);
  }


  /// Fetches a creator profile and their visible posts for the current viewer.
  Future<Map<String, dynamic>> loadPublicProfile(String userId) async {
    final viewerId = _uid;
    final profile = await _client.from('profiles').select(
      'id,username,display_name,bio,avatar_url'
    ).eq('id', userId).single();
    final follow = await _client.from('follows').select('follower_id')
        .eq('follower_id', viewerId).eq('following_id', userId).maybeSingle();
    final followers = await _client.from('follows').select('follower_id')
        .eq('following_id', userId);
    final following = await _client.from('follows').select('following_id')
        .eq('follower_id', userId);
    final rows = await _client.from('posts').select(
      'id,caption,media_path,media_type,created_at'
    ).eq('user_id', userId).order('created_at', ascending: false).limit(100);
    final posts = List<Map<String, dynamic>>.from(rows);
    for (final post in posts) {
      final path = post['media_path']?.toString();
      if (path != null && path.isNotEmpty) {
        post['media_url'] = await _client.storage.from('nova-posts')
            .createSignedUrl(path, 60 * 60);
      }
    }
    return {
      'profile': Map<String, dynamic>.from(profile),
      'is_following': follow != null,
      'followers': followers.length,
      'following': following.length,
      'posts': posts,
    };
  }

  /// Idempotent follow/unfollow so repeated taps or retries do not create
  /// duplicate-key failures.
  Future<void> setFollowing(String targetUserId, bool follow) async {
    final uid = _uid;
    if (targetUserId == uid) {
      throw StateError('You cannot follow your own account.');
    }
    if (follow) {
      await _client.from('follows').upsert({
        'follower_id': uid,
        'following_id': targetUserId,
      }, onConflict: 'follower_id,following_id', ignoreDuplicates: true);
    } else {
      await _client.from('follows')
          .delete()
          .eq('follower_id', uid)
          .eq('following_id', targetUserId);
    }
  }
}
