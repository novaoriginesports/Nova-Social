import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';

class UserProfileService {
  UserProfileService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  String get uid {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Sign in to manage your NOVA profile.');
    return user.id;
  }

  Future<Map<String, dynamic>> loadOrCreate() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Sign in to manage your NOVA profile.');

    final existing = await _client.from('profiles').select().eq('id', user.id).maybeSingle();
    if (existing != null) return Map<String, dynamic>.from(existing);

    final rawName = (user.userMetadata?['display_name'] as String?)?.trim();
    final displayName = (rawName == null || rawName.isEmpty) ? 'NOVA Creator' : rawName;
    final emailName = (user.email?.split('@').first ?? 'nova_user')
        .replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');
    final base = emailName.length > 22 ? emailName.substring(0, 22) : emailName;
    final username = '${base}_${user.id.substring(0, 6)}';
    final data = {
      'id': user.id,
      'username': username,
      'display_name': displayName,
      'bio': 'Welcome to my NOVA SOCIAL profile ✨',
      'avatar_url': user.userMetadata?['avatar_url'],
    };
    await _client.from('profiles').upsert(data, onConflict: 'id');
    return data;
  }

  Future<void> save({
    required String displayName,
    required String username,
    required String bio,
  }) async {
    await _client.from('profiles').upsert({
      'id': uid,
      'display_name': displayName.trim(),
      'username': username.trim().replaceFirst(RegExp(r'^@'), ''),
      'bio': bio.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'id');
    await _client.auth.updateUser(UserAttributes(data: {'display_name': displayName.trim()}));
  }

  Future<String> uploadAvatar(File image) async {
    // Ensure the required username row exists before touching Storage. An avatar-only
    // upsert can otherwise attempt to INSERT a profile without its NOT NULL username.
    await loadOrCreate();
    final userId = uid;
    final path = '$userId/avatar.jpg';
    await _client.storage.from('nova-avatars').upload(
      path,
      image,
      fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
    );
    final url = _client.storage.from('nova-avatars').getPublicUrl(path);
    // The profile is guaranteed to exist now; update only avatar fields so the
    // existing username/display name can never be replaced by an incomplete row.
    await _client.from('profiles').update({
      'avatar_url': url,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', userId);
    await _client.auth.updateUser(UserAttributes(data: {'avatar_url': url}));
    return url;
  }
}
