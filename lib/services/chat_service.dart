import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase-backed direct messaging. Supabase Auth is the identity source;
/// messages and memberships are stored in Postgres.
class ChatService {
  ChatService({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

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

    // Reuse an existing one-to-one conversation instead of creating duplicates.
    final mine = await _client.from('chat_members').select('chat_id').eq('user_id', uid);
    final chatIds = List<Map<String, dynamic>>.from(mine).map((row) => row['chat_id'] as String).toList();
    if (chatIds.isNotEmpty) {
      final shared = await _client.from('chat_members').select('chat_id').eq('user_id', otherUid).inFilter('chat_id', chatIds);
      if (shared.isNotEmpty) return shared.first['chat_id'] as String;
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
    String? replyToMessageId,
  }) async {
    final body = text.trim();
    if (body.isEmpty) return;
    await _sendMessage(
      chatId: chatId,
      body: body,
      messageType: 'text',
      replyToMessageId: replyToMessageId,
    );
  }

  Future<void> sendImage({
    required String chatId,
    required File image,
    String? replyToMessageId,
  }) => _sendMedia(chatId: chatId, file: image, type: 'image', extension: 'jpg', contentType: 'image/jpeg', replyToMessageId: replyToMessageId);

  Future<void> sendVideo({
    required String chatId,
    required File video,
    String? replyToMessageId,
  }) => _sendMedia(chatId: chatId, file: video, type: 'video', extension: 'mp4', contentType: 'video/mp4', replyToMessageId: replyToMessageId);

  Future<void> _sendMedia({
    required String chatId,
    required File file,
    required String type,
    required String extension,
    required String contentType,
    String? replyToMessageId,
  }) async {
    final uid = currentUid;
    final path = '$uid/chats/$chatId/${DateTime.now().microsecondsSinceEpoch}.$extension';
    await _client.storage.from('nova-posts').upload(
      path, file,
      fileOptions: FileOptions(upsert: false, contentType: contentType),
    );
    try {
      await _sendMessage(
        chatId: chatId,
        body: '',
        messageType: type,
        mediaUrl: path,
        replyToMessageId: replyToMessageId,
      );
    } catch (_) {
      try { await _client.storage.from('nova-posts').remove([path]); } catch (_) {}
      rethrow;
    }
  }

  Future<String> resolveMediaUrl(String path) => path.startsWith('http')
      ? Future.value(path)
      : _client.storage.from('nova-posts').createSignedUrl(path, 60 * 60);

  Stream<List<Map<String, dynamic>>> watchReactions(String chatId) =>
      _client.from('message_reactions').stream(primaryKey: ['id']).eq('chat_id', chatId);

  Future<void> toggleReaction({
    required String messageId,
    required String chatId,
    required String reaction,
  }) async {
    final uid = currentUid;
    final existing = await _client.from('message_reactions')
        .select('id').eq('message_id', messageId).eq('user_id', uid).eq('reaction', reaction).maybeSingle();
    if (existing != null) {
      await _client.from('message_reactions').delete().eq('id', existing['id']);
    } else {
      await _client.from('message_reactions').insert({
        'message_id': messageId, 'chat_id': chatId, 'user_id': uid, 'reaction': reaction,
      });
    }
  }

  Stream<List<Map<String, dynamic>>> watchReadReceipts(String chatId) {
    return _client
        .from('message_reads')
        .stream(primaryKey: ['message_id', 'user_id'])
        .eq('chat_id', chatId);
  }

  Future<void> markRead({
    required String messageId,
    required String chatId,
  }) async {
    final uid = currentUid;
    await _client.from('message_reads').upsert({
      'message_id': messageId,
      'chat_id': chatId,
      'user_id': uid,
    }, onConflict: 'message_id,user_id');
  }

  Stream<List<Map<String, dynamic>>> watchPresence(String userId) =>
      _client.from('chat_presence').stream(primaryKey: ['user_id']).eq('user_id', userId);

  Stream<List<Map<String, dynamic>>> watchTyping(String chatId) =>
      _client.from('chat_typing').stream(primaryKey: ['chat_id', 'user_id']).eq('chat_id', chatId);

  Future<void> updatePresence({required bool online}) async {
    final uid = currentUid;
    await _client.from('chat_presence').upsert({
      'user_id': uid,
      'is_online': online,
      'last_seen': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Future<void> setTyping({required String chatId, required bool typing}) async {
    final uid = currentUid;
    await _client.from('chat_typing').upsert({
      'chat_id': chatId,
      'user_id': uid,
      'is_typing': typing,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'chat_id,user_id');
  }

  Future<void> _sendMessage({
    required String chatId,
    required String body,
    required String messageType,
    String? mediaUrl,
    String? replyToMessageId,
  }) async {
    final uid = currentUid;
    await _client.from('messages').insert({
      'chat_id': chatId,
      'sender_id': uid,
      'body': body,
      'message_type': messageType,
      if (mediaUrl != null) 'media_url': mediaUrl,
      if (replyToMessageId != null) 'reply_to_message_id': replyToMessageId,
    });

    // Migration 0008 grants members permission to update last_message_at only.
    await _client.from('chats').update({
      'last_message_at': DateTime.now().toUtc().toIso8601String(),
    }).eq('id', chatId);
  }
}
