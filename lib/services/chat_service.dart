import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

/// One server page of inbox conversations.
class ChatInboxPage {
  const ChatInboxPage({
    required this.conversations,
    required this.nextOffset,
    required this.hasMore,
  });

  final List<Map<String, dynamic>> conversations;
  final int? nextOffset;
  final bool hasMore;
}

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

  /// Loads one page from the JWT-verified chat-inbox Edge Function.
  /// The function derives the user identity from the access token; no UID is sent.
  Future<ChatInboxPage> loadInbox({int offset = 0, int limit = 30}) async {
    currentUid; // Fail early when there is no signed-in user.
    final response = await _client.functions.invoke(
      'chat-inbox',
      queryParameters: {'offset': '$offset', 'limit': '$limit'},
    );
    if (response.status < 200 || response.status >= 300) {
      throw StateError('Chat inbox is temporarily unavailable.');
    }
    final payload = response.data;
    if (payload is! Map || payload['conversations'] is! List) {
      throw const FormatException('Invalid chat inbox response.');
    }
    final rows = (payload['conversations'] as List)
        .whereType<Map>()
        .map((row) => Map<String, dynamic>.from(row))
        .toList(growable: false);
    final rawNextOffset = payload['next_offset'];
    return ChatInboxPage(
      conversations: rows,
      nextOffset: rawNextOffset is num ? rawNextOffset.toInt() : null,
      hasMore: payload['has_more'] == true,
    );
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

    // Reuse an existing direct conversation before creating another one.
    // A database uniqueness constraint/RPC is still required to make this
    // race-safe when both users start a chat at the same time.
    final ownRows = await _client
        .from('chat_members')
        .select('chat_id')
        .eq('user_id', uid);
    final ownChatIds = (ownRows as List)
        .map((row) => row['chat_id'].toString())
        .toList(growable: false);

    if (ownChatIds.isNotEmpty) {
      final otherRows = await _client
          .from('chat_members')
          .select('chat_id')
          .eq('user_id', otherUid)
          .inFilter('chat_id', ownChatIds);
      if ((otherRows as List).isNotEmpty) {
        return otherRows.first['chat_id'].toString();
      }
    }

    final chat = await _client
        .from('chats')
        .insert({'created_by': uid})
        .select('id')
        .single();

    final chatId = chat['id'] as String;
    try {
      await _client.from('chat_members').insert([
        {'chat_id': chatId, 'user_id': uid},
        {'chat_id': chatId, 'user_id': otherUid},
      ]);
    } catch (_) {
      // Do not leave an empty chat if membership creation fails.
      await _client.from('chats').delete().eq('id', chatId);
      rethrow;
    }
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

  /// Marks a received message as read. RLS prevents marking your own message.
  Future<void> markMessageRead({
    required String chatId,
    required String messageId,
  }) async {
    final uid = currentUid;
    await _client.from('message_reads').upsert(
      {
        'message_id': messageId,
        'chat_id': chatId,
        'user_id': uid,
      },
      onConflict: 'message_id,user_id',
      ignoreDuplicates: true,
    );
  }

  /// Realtime stream of read receipts for one chat.
  Stream<List<Map<String, dynamic>>> watchReadReceipts(String chatId) {
    return _client
        .from('message_reads')
        .stream(primaryKey: ['message_id', 'user_id'])
        .eq('chat_id', chatId);
  }

  /// Updates the current user's typing indicator for a chat.
  Future<void> setTyping({
    required String chatId,
    required bool isTyping,
  }) async {
    final uid = currentUid;
    await _client.from('chat_typing').upsert(
      {
        'chat_id': chatId,
        'user_id': uid,
        'is_typing': isTyping,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: 'chat_id,user_id',
    );
  }

  /// Realtime typing state for members of a chat.
  Stream<List<Map<String, dynamic>>> watchTyping(String chatId) {
    return _client
        .from('chat_typing')
        .stream(primaryKey: ['chat_id', 'user_id'])
        .eq('chat_id', chatId);
  }

  /// Publishes this account's online/last-seen state.
  Future<void> setPresence({required bool isOnline}) async {
    final uid = currentUid;
    await _client.from('chat_presence').upsert(
      {
        'user_id': uid,
        'is_online': isOnline,
        'last_seen': DateTime.now().toUtc().toIso8601String(),
      },
      onConflict: 'user_id',
    );
  }

  /// Watches presence rows visible to the current user.
  Stream<List<Map<String, dynamic>>> watchPresence() {
    return _client
        .from('chat_presence')
        .stream(primaryKey: ['user_id']);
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
