import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase-backed direct messaging. Supabase Auth is the identity source;
/// messages and memberships are stored in Postgres.
class ChatService {
  ChatService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  static const _chatMediaBucket = 'nova-posts';

  String get currentUid {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw StateError('Sign in to NOVA SOCIAL to use messages.');
    }
    return user.id;
  }

  /// Streams the signed-in user's chat membership rows.
  /// Each row contains chat_id and user_id.
  Stream<List<Map<String, dynamic>>> watchChats() {
    return _client
        .from('chat_members')
        .stream(primaryKey: ['chat_id', 'user_id'])
        .eq('user_id', currentUid);
  }

  Stream<List<Map<String, dynamic>>> watchMessages(String chatId) {
    return _client
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('chat_id', chatId)
        .order('created_at');
  }

  Future<String> openChat({
    required String otherUid,
    required String otherName,
  }) async {
    final uid = currentUid;
    if (otherUid == uid) {
      throw ArgumentError('You cannot message yourself.');
    }

    final chat = await _client
        .from('chats')
        .insert({'created_by': uid})
        .select('id')
        .single();

    final chatId = chat['id'] as String;
    await _client.from('chat_members').insert([
      {'chat_id': chatId, 'user_id': uid},
      {'chat_id': chatId, 'user_id': otherUid},
    ]);
    return chatId;
  }

  Future<void> sendText({
    required String chatId,
    required String text,
  }) async {
    final body = text.trim();
    if (body.isEmpty) return;
    await _sendMessage(
      chatId: chatId,
      body: body,
      messageType: 'text',
    );
  }

  /// Uploads chat media under the authenticated user's top-level folder.
  /// The object path (not a short-lived signed URL) is persisted in media_url.
  Future<void> sendImage({
    required String chatId,
    required File image,
  }) async {
    final uid = currentUid;
    final path =
        '$uid/chats/$chatId/$uid-${DateTime.now().microsecondsSinceEpoch}.jpg';

    await _client.storage.from(_chatMediaBucket).upload(
          path,
          image,
          fileOptions: const FileOptions(
            contentType: 'image/jpeg',
            upsert: false,
          ),
        );

    try {
      await _sendMessage(
        chatId: chatId,
        body: '',
        messageType: 'image',
        mediaUrl: path,
      );
    } catch (_) {
      // Avoid leaving an orphaned object when message creation fails.
      await _client.storage.from(_chatMediaBucket).remove([path]);
      rethrow;
    }
  }

  /// Resolves both new object paths and legacy signed URLs.
  /// Signed URLs are generated on demand so new chat images do not expire
  /// merely because an old URL was stored in the messages table.
  Future<String> resolveImageUrl(String mediaReference) async {
    final uri = Uri.tryParse(mediaReference);
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      return mediaReference; // Backward compatibility for existing messages.
    }

    return _client.storage
        .from(_chatMediaBucket)
        .createSignedUrl(mediaReference, 60 * 60);
  }

  Future<void> _sendMessage({
    required String chatId,
    required String body,
    required String messageType,
    String? mediaUrl,
  }) async {
    final uid = currentUid;
    await _client.from('messages').insert({
      'chat_id': chatId,
      'sender_id': uid,
      'body': body,
      'message_type': messageType,
      if (mediaUrl != null) 'media_url': mediaUrl,
    });

    await _client.from('chats').update({
      'last_message_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', chatId);
  }
}
