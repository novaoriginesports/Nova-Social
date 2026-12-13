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

  Future<List<Map<String, dynamic>>> loadPeople({int limit = 100}) async {
    final profiles = await _client
        .from('profiles')
        .select('id,username,display_name,bio,avatar_url,created_at')
        .neq('id', _uid)
        .order('created_at', ascending: false)
        .limit(limit);
    final rows = List<Map<String, dynamic>>.from(profiles);
    if (rows.isEmpty) return rows;

    final follows = await _client
        .from('follows')
        .select('follower_id,following_id');
    final followerCounts = <String, int>{};
    final followingIds = <String>{};
    for (final relation in follows) {
      final target = relation['following_id'] as String;
      followerCounts[target] = (followerCounts[target] ?? 0) + 1;
      if (relation['follower_id'] == _uid) {
        followingIds.add(target);
      }
    }
    return rows.map((person) {
      final id = person['id'] as String;
      return {
        ...person,
        'follower_count': followerCounts[id] ?? 0,
        'is_following': followingIds.contains(id),
      };
    }).toList();
  }

  Future<void> setFollowing(String targetUserId, bool follow) async {
    if (targetUserId == _uid) {
      throw StateError('You cannot follow your own account.');
    }
    if (follow) {
      await _client.from('follows').insert({
        'follower_id': _uid,
        'following_id': targetUserId,
      });
    } else {
      await _client
          .from('follows')
          .delete()
          .eq('follower_id', _uid)
          .eq('following_id', targetUserId);
    }
  }
}
