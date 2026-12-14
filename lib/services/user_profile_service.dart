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

  String _safeUsername(User user) {
    final metadataUsername = (user.userMetadata?['username'] as String?)?.trim();
    if (metadataUsername != null &&
        RegExp(r'^[A-Za-z0-9_]{3,30}$').hasMatch(metadataUsername)) {
      return metadataUsername;
    }
    final emailName = (user.email?.split('@').first ?? 'nova_user')
        .replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');
    final base = emailName.length > 22 ? emailName.substring(0, 22) : emailName;
    return '${base}_${user.id.substring(0, 6)}';
  }

  Future<Map<String, dynamic>> loadOrCreate() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Sign in to manage your NOVA profile.');

    final existing = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (existing != null) return Map<String, dynamic>.from(existing);

    final rawName = (user.userMetadata?['display_name'] as String?)?.trim();
    final displayName =
        (rawName == null || rawName.isEmpty) ? 'NOVA Creator' : rawName;
    final data = <String, dynamic>{
      'id': user.id,
      'username': _safeUsername(user),
      'display_name': displayName,
      'bio': 'Welcome to my NOVA SOCIAL profile ✨',
      'avatar_url': user.userMetadata?['avatar_url'],
    };

    final created = await _client
        .from('profiles')
        .upsert(data, onConflict: 'id')
        .select()
        .single();
    return Map<String, dynamic>.from(created);
  }

  Future<void> save({
    required String displayName,
    required String username,
    required String bio,
  }) async {
    // Ensure the required username exists before issuing a partial UPDATE.
    await loadOrCreate();
    final normalizedUsername =
        username.trim().replaceFirst(RegExp(r'^@'), '');
    if (!RegExp(r'^[A-Za-z0-9_]{3,30}$').hasMatch(normalizedUsername)) {
      throw const FormatException(
          'Username must be 3–30 characters and contain only letters, numbers, or underscores.');
    }

    await _client.from('profiles').update({
      'display_name': displayName.trim().isEmpty
          ? 'NOVA Creator'
          : displayName.trim(),
      'username': normalizedUsername,
      'bio': bio.trim(),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', uid);

    await _client.auth.updateUser(
      UserAttributes(data: {'display_name': displayName.trim()}),
    );
  }

  Future<String> uploadAvatar(File image) async {
    // Never upsert a partial profile: username is NOT NULL in the database.
    await loadOrCreate();

    final path = '${uid}/avatar.jpg';
    await _client.storage.from('nova-avatars').upload(
      path,
      image,
      fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
    );
    final url = _client.storage.from('nova-avatars').getPublicUrl(path);

    await _client.from('profiles').update({
      'avatar_url': url,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', uid);

    await _client.auth.updateUser(UserAttributes(data: {'avatar_url': url}));
    return url;
  }
}
