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
