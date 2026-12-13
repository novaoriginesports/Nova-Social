import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class StoryService {
  StoryService([SupabaseClient? client]) : _client = client ?? Supabase.instance.client;
  final SupabaseClient _client;
  static const _bucket = 'nova-stories';

  Future<Map<String, dynamic>> createStory(File file, {String caption = '', bool video = false}) async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Sign in to publish a story.');
    final ext = file.path.split('.').last.toLowerCase();
    final path = '${user.id}/${DateTime.now().microsecondsSinceEpoch}.$ext';
    try {
      await _client.storage.from(_bucket).upload(
        path, file,
        fileOptions: FileOptions(
          upsert: false,
          contentType: video ? 'video/mp4' : (ext == 'png' ? 'image/png' : ext == 'webp' ? 'image/webp' : 'image/jpeg'),
        ),
      );
      final now = DateTime.now().toUtc();
      final row = await _client.from('stories').insert({
        'user_id': user.id,
        'media_path': path,
        'media_type': video ? 'video' : 'image',
        'caption': caption.trim(),
        'created_at': now.toIso8601String(),
        'expires_at': now.add(const Duration(hours: 24)).toIso8601String(),
      }).select().single();
      return Map<String, dynamic>.from(row);
    } catch (_) {
      try { await _client.storage.from(_bucket).remove([path]); } catch (_) {}
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> loadActiveStories() async {
    final rows = await _client.from('stories')
      .select('id,user_id,media_path,media_type,caption,created_at,expires_at,profile:profiles!stories_user_id_fkey(username,display_name,avatar_url)')
      .gt('expires_at', DateTime.now().toUtc().toIso8601String())
      .order('created_at', ascending: false).limit(100);
    final result = <Map<String, dynamic>>[];
    for (final raw in rows) {
      final item = Map<String, dynamic>.from(raw);
      item['media_url'] = await _client.storage.from(_bucket).createSignedUrl(item['media_path'] as String, 3600);
      result.add(item);
    }
    return result;
  }

  Future<void> markSeen(String storyId) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('Sign in to view stories.');
    await _client.from('story_views').upsert({'story_id': storyId, 'viewer_id': uid}, onConflict: 'story_id,viewer_id');
  }

  Future<void> react(String storyId, String reaction) async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) throw StateError('Sign in to react to stories.');
    await _client.from('story_reactions').upsert({'story_id': storyId, 'user_id': uid, 'reaction': reaction}, onConflict: 'story_id,user_id');
  }

  Future<int> viewCount(String storyId) async {
    final rows = await _client.from('story_views').select('story_id').eq('story_id', storyId);
    return rows.length;
  }
}
