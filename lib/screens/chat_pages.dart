import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/chat_service.dart';
import '../design/nova_design.dart';

const _chatBg = NovaColors.obsidian;
const _chatCard = NovaColors.panel;
const _chatBlue = NovaColors.cyanBright;
const _chatPurple = NovaColors.violet;

class ChatInboxPage extends StatefulWidget {
  const ChatInboxPage({super.key});

  @override
  State<ChatInboxPage> createState() => _ChatInboxPageState();
}

class _ChatInboxPageState extends State<ChatInboxPage> {
  final _client = Supabase.instance.client;
  final _service = ChatService();
  final _search = TextEditingController();
  List<Map<String, dynamic>> _chats = [];
  bool _loading = true;
  String? _error;
  bool _startingChat = false;

  @override
  void initState() {
    super.initState();
    _loadChats();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadChats() async {
    setState(() { _loading = true; _error = null; });
    try {
      final uid = _client.auth.currentUser?.id;
      if (uid == null) throw StateError('Please sign in to view messages.');
      final memberships = await _client.from('chat_members').select('chat_id').eq('user_id', uid);
      final ids = List<Map<String, dynamic>>.from(memberships).map((e) => e['chat_id'] as String).toList();
      final rows = <Map<String, dynamic>>[];
      for (final chatId in ids) {
        final members = await _client.from('chat_members').select('user_id').eq('chat_id', chatId);
        final other = List<Map<String, dynamic>>.from(members).where((m) => m['user_id'] != uid).toList();
        if (other.isEmpty) continue;
        final otherId = other.first['user_id'] as String;
        final profile = await _client.from('profiles').select('id,username,display_name,avatar_url').eq('id', otherId).maybeSingle();
        final chat = await _client.from('chats').select('id,last_message_at').eq('id', chatId).maybeSingle();
        final last = await _client.from('messages').select('body,message_type,created_at,sender_id').eq('chat_id', chatId).order('created_at', ascending: false).limit(1);
        rows.add({
          'chat_id': chatId,
          'profile': profile ?? {'id': otherId, 'username': 'nova_member', 'display_name': 'NOVA member'},
          'last_message': last.isEmpty ? null : last.first,
          'last_message_at': chat?['last_message_at'],
        });
      }
      rows.sort((a,b) => (b['last_message_at'] ?? '').toString().compareTo((a['last_message_at'] ?? '').toString()));
      if (!mounted) return;
      setState(() { _chats = rows; _loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _startNewChat() async {
    if (_startingChat) return;
    setState(() => _startingChat = true);
    try {
      final uid = _client.auth.currentUser?.id;
      if (uid == null) throw StateError('Sign in first.');
      final profiles = await _client.from('profiles').select('id,username,display_name,avatar_url,bio').neq('id', uid).order('created_at', ascending: false).limit(100);
      if (!mounted) return;
      final selected = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        backgroundColor: _chatCard,
        builder: (ctx) => _PeoplePicker(profiles: List<Map<String,dynamic>>.from(profiles)),
      );
      if (selected == null || !mounted) return;
      final chatId = await _service.openChat(
        otherUid: selected['id'] as String,
        otherName: (selected['display_name'] ?? selected['username'] ?? 'NOVA member').toString(),
      );
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ChatThreadPage(
          chatId: chatId,
          name: (selected['display_name'] ?? selected['username'] ?? 'NOVA member').toString(),
          username: (selected['username'] ?? '').toString(),
          avatarUrl: selected['avatar_url']?.toString(),
        ),
      ));
      await _loadChats();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not start chat: $e')));
    } finally {
      if (mounted) setState(() => _startingChat = false);
    }
  }

  String _preview(Map<String, dynamic>? message) {
    if (message == null) return 'Start the conversation';
    if (message['message_type'] == 'image') return '📷 Photo';
    if (message['message_type'] == 'video') return '▶ Video';
    final body = (message['body'] ?? '').toString();
    return body.isEmpty ? 'New message' : body;
  }

  String _timeLabel(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
    if (date == null) return '';
    final now = DateTime.now();
    if (date.year == now.year && date.month == now.month && date.day == now.day) {
      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      return '$hour:${date.minute.toString().padLeft(2, '0')} ${date.hour >= 12 ? 'PM' : 'AM'}';
    }
    final yesterday = now.subtract(const Duration(days: 1));
    if (date.year == yesterday.year && date.month == yesterday.month && date.day == yesterday.day) return 'Yesterday';
    final days = now.difference(date).inDays;
    if (days < 7) return '${days}d ago';
    return '${date.day}/${date.month}';
  }

  @override
  Widget build(BuildContext context) {
    final q = _search.text.trim().toLowerCase();
    final visible = _chats.where((chat) {
      final p = chat['profile'] as Map<String,dynamic>;
      return (p['username'] ?? '').toString().toLowerCase().contains(q) ||
          (p['display_name'] ?? '').toString().toLowerCase().contains(q);
    }).toList();
    return Scaffold(
      backgroundColor: _chatBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: const NovaBrand(compact: true),
        actions: [
          IconButton(onPressed: _startingChat ? null : _startNewChat, tooltip: 'New message',
            icon: _startingChat ? const SizedBox(width:18,height:18,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.edit_outlined)),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadChats,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            const NovaSectionHeading(title: 'Your conversations', subtitle: 'Private conversations, synced with NOVA.'),
            const SizedBox(height: 18),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search conversations',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true, fillColor: Colors.white.withOpacity(.045),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            if (_loading) const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()))
            else if (_error != null) _MessageState(icon: Icons.cloud_off_rounded, title: 'Messages could not load', detail: _error!, action: _loadChats)
            else if (visible.isEmpty) _MessageState(
              icon: Icons.forum_outlined,
              title: q.isEmpty ? 'No conversations yet' : 'No matching conversations',
              detail: q.isEmpty ? 'Start a real conversation with someone in the NOVA community.' : 'Try another name or username.',
              action: _startNewChat,
              actionLabel: 'New message',
            )
            else ...visible.map((chat) {
              final profile = chat['profile'] as Map<String,dynamic>;
              final name = (profile['display_name'] ?? profile['username'] ?? 'NOVA member').toString();
              final username = (profile['username'] ?? '').toString();
              final avatar = profile['avatar_url']?.toString();
              final last = chat['last_message'] as Map<String,dynamic>?;
              return Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: NovaGlassCard(
                padding: EdgeInsets.zero,
                radius: 19,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
                  leading: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _ChatAvatar(name: name, url: avatar, radius: 25),
                      Positioned(
                        right: -1,
                        bottom: -1,
                        child: StreamBuilder<List<Map<String, dynamic>>>(
                          stream: _service.watchPresence(profile['id'].toString()),
                          builder: (context, presence) {
                            final online = presence.data?.isNotEmpty == true && presence.data!.first['is_online'] == true;
                            return Container(
                              width: 12, height: 12,
                              decoration: BoxDecoration(
                                color: online ? const Color(0xFF55DDA0) : Colors.white24,
                                shape: BoxShape.circle,
                                border: Border.all(color: _chatBg, width: 2),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  title: Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                  subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(_preview(last), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 12))),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(_timeLabel(last?['created_at'] ?? chat['last_message_at']), style: const TextStyle(color: Colors.white38, fontSize: 9)),
                      const SizedBox(height: 5),
                      const Icon(Icons.chevron_right_rounded, color: Colors.white38, size: 18),
                    ],
                  ),
                  onTap: () async {
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChatThreadPage(
                      chatId: chat['chat_id'] as String, name: name, username: username, avatarUrl: avatar,
                    )));
                    if (mounted) _loadChats();
                  },
                ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class ChatThreadPage extends StatefulWidget {
  const ChatThreadPage({super.key, required this.chatId, required this.name, required this.username, this.avatarUrl});
  final String chatId, name, username;
  final String? avatarUrl;
  @override
  State<ChatThreadPage> createState() => _ChatThreadPageState();
}

class _ChatThreadPageState extends State<ChatThreadPage> {
  final _service = ChatService();
  final _input = TextEditingController();
  final _picker = ImagePicker();
  bool _sending = false;
  Map<String, dynamic>? _replyTo;
  String? _otherUid;
  Timer? _presenceTimer;
  Timer? _typingTimer;
  final Set<String> _queuedReadIds = <String>{};

  @override
  void initState() {
    super.initState();
    _startPresence();
  }

  Future<void> _startPresence() async {
    try {
      await _service.updatePresence(online: true);
      final uid = _service.currentUid;
      final members = await Supabase.instance.client.from('chat_members').select('user_id').eq('chat_id', widget.chatId);
      final others = List<Map<String, dynamic>>.from(members).where((m) => m['user_id'] != uid).toList();
      if (others.isNotEmpty && mounted) setState(() => _otherUid = others.first['user_id'].toString());
      _presenceTimer = Timer.periodic(const Duration(seconds: 25), (_) {
        _service.updatePresence(online: true).catchError((_) {});
      });
    } catch (_) {}
  }

  void _onTyping(String value) {
    _service.setTyping(chatId: widget.chatId, typing: value.trim().isNotEmpty).catchError((_) {});
    _typingTimer?.cancel();
    if (value.trim().isNotEmpty) {
      _typingTimer = Timer(const Duration(seconds: 3), () {
        _service.setTyping(chatId: widget.chatId, typing: false).catchError((_) {});
      });
    }
  }

  void _markIncomingRead(List<Map<String, dynamic>> messages, String? uid) {
    if (uid == null) return;
    for (final message in messages) {
      final id = message['id']?.toString();
      if (id == null || message['sender_id'] == uid || !_queuedReadIds.add(id)) continue;
      _service.markRead(messageId: id, chatId: widget.chatId).catchError((_) {
        _queuedReadIds.remove(id);
      });
    }
  }

  @override
  void dispose() {
    _presenceTimer?.cancel();
    _typingTimer?.cancel();
    _service.setTyping(chatId: widget.chatId, typing: false).catchError((_) {});
    _service.updatePresence(online: false).catchError((_) {});
    _input.dispose(); super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _input.clear();
    try { await _service.sendText(chatId: widget.chatId, text: text, replyToMessageId: _replyTo?['id']?.toString());
      if (mounted) setState(() => _replyTo = null); }
    catch (e) {
      if (mounted) { _input.text = text; ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Message failed: $e'))); }
    } finally { if (mounted) setState(() => _sending = false); }
  }

  Future<void> _sendPhoto() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 1800);
      if (file == null || !mounted) return;
      setState(() => _sending = true);
      await _service.sendImage(chatId: widget.chatId, image: File(file.path), replyToMessageId: _replyTo?['id']?.toString());
      if (mounted) setState(() => _replyTo = null);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Photo could not send: $e')));
    } finally { if (mounted) setState(() => _sending = false); }
  }

  Future<void> _chooseReaction(String messageId) async {
    const choices = ['❤️', '😂', '😮', '😢', '🔥', '👏'];
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _chatCard,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Wrap(
            spacing: 14,
            children: choices.map((emoji) => InkWell(
              onTap: () => Navigator.pop(context, emoji),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(emoji, style: const TextStyle(fontSize: 28)),
              ),
            )).toList(),
          ),
        ),
      ),
    );
    if (selected != null) await _reactTo(messageId, selected);
  }

  Future<void> _reactTo(String messageId, String reaction) async {
    try { await _service.toggleReaction(messageId: messageId, chatId: widget.chatId, reaction: reaction); }
    catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Reaction failed: $e'))); }
  }

  Future<void> _sendVideo() async {
    try {
      final picked = await _picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 3));
      if (picked == null || !mounted) return;
      setState(() => _sending = true);
      await _service.sendVideo(chatId: widget.chatId, video: File(picked.path), replyToMessageId: _replyTo?['id']?.toString());
      if (mounted) setState(() => _replyTo = null);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Video could not send: $e')));
    } finally { if (mounted) setState(() => _sending = false); }
  }

  @override
  Widget build(BuildContext context) {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    return Scaffold(
      backgroundColor: _chatBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: Row(children: [
          _ChatAvatar(name: widget.name, url: widget.avatarUrl, radius: 18),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)),
            if (_otherUid == null)
              Text(widget.username.isEmpty ? 'NOVA MEMBER' : '@${widget.username}', style: const TextStyle(fontSize: 10, color: Colors.white54))
            else
              StreamBuilder<List<Map<String, dynamic>>>(
                stream: _service.watchPresence(_otherUid!),
                builder: (context, snap) {
                  final row = snap.data?.isNotEmpty == true ? snap.data!.first : null;
                  final online = row?['is_online'] == true;
                  return Text(online ? '● Online' : (row?['last_seen'] == null ? '@${widget.username}' : 'Last seen recently'),
                    style: TextStyle(fontSize: 10, color: online ? const Color(0xFF55DDA0) : Colors.white54));
                },
              ),
          ])),
        ]),
      ),
      body: Column(children: [
        if (_otherUid != null)
          StreamBuilder<List<Map<String, dynamic>>>(
            stream: _service.watchTyping(widget.chatId),
            builder: (context, snap) {
              final typing = (snap.data ?? []).any((r) => r['user_id'] == _otherUid && r['is_typing'] == true && DateTime.tryParse(r['updated_at']?.toString() ?? '')?.isAfter(DateTime.now().subtract(const Duration(seconds: 8))) == true);
              return SizedBox(height: 22, child: typing ? const Align(alignment: Alignment.centerLeft, child: Padding(padding: EdgeInsets.only(left: 18), child: Text('Typing…', style: TextStyle(color: _chatBlue, fontSize: 11, fontWeight: FontWeight.w700)))) : null);
            },
          ),
        Expanded(child: StreamBuilder<List<Map<String,dynamic>>>(
          stream: _service.watchMessages(widget.chatId),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('Could not load messages: ${snapshot.error}', textAlign: TextAlign.center));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final messages = snapshot.data!;
            if (messages.isEmpty) return const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.waving_hand_rounded, size: 42, color: _chatPurple),
              SizedBox(height: 12), Text('Say hello 👋', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              SizedBox(height: 5), Text('Your messages will appear here on both devices.', style: TextStyle(color: Colors.white54, fontSize: 11)),
            ]));
            _markIncomingRead(messages, uid);
            return StreamBuilder<List<Map<String, dynamic>>>(
              stream: _service.watchReadReceipts(widget.chatId),
              builder: (context, readSnapshot) {
                final reads = readSnapshot.data ?? <Map<String, dynamic>>[];
                return ListView.builder(
              reverse: true,
              padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[messages.length - 1 - index];
                final mine = message['sender_id'] == uid;
                final image = message['message_type'] == 'image';
                final video = message['message_type'] == 'video';
                final mediaUrl = message['media_url']?.toString() ?? '';
                return StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _service.watchReactions(widget.chatId),
                  builder: (context, reactionSnapshot) {
                    final reactions = (reactionSnapshot.data ?? []).where((r) => r['message_id'] == message['id']).toList();
                    return Align(
                  alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 290),
                    margin: const EdgeInsets.only(bottom: 9),
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: mine ? null : _chatCard,
                      gradient: mine ? const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [NovaColors.violet, NovaColors.purple]) : null,
                      border: Border.all(color: mine ? NovaColors.cyan.withOpacity(.35) : Colors.white.withOpacity(.08)),
                      borderRadius: BorderRadius.only(topLeft: const Radius.circular(18), topRight: const Radius.circular(18), bottomLeft: Radius.circular(mine ? 18 : 5), bottomRight: Radius.circular(mine ? 5 : 18)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        if (image || video)
                          FutureBuilder<String>(future: _service.resolveMediaUrl(mediaUrl), builder: (context, s) {
                            if (!s.hasData) return const SizedBox(width: 180, height: 100, child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
                            return video ? _ChatVideoPreview(url: s.data!) : ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.network(s.data!, width: 220, fit: BoxFit.cover));
                          })
                        else
                          Text((message['body'] ?? '').toString(), style: const TextStyle(fontSize: 13, height: 1.35)),
                        if (message['reply_to_message_id'] != null) const Text('↪ Reply', style: TextStyle(color: _chatBlue, fontSize: 10)),
                        if (reactions.isNotEmpty) Wrap(spacing: 3, children: reactions.map((r) => Text(r['reaction'].toString(), style: const TextStyle(fontSize: 14))).toList()),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          IconButton(visualDensity: VisualDensity.compact, onPressed: () => setState(() => _replyTo = message), icon: const Icon(Icons.reply, size: 16)),
                          IconButton(visualDensity: VisualDensity.compact, onPressed: () => _chooseReaction(message['id'].toString()), icon: const Icon(Icons.add_reaction_outlined, size: 16)),
                        ]),
                        if (mine) ...[
                          const SizedBox(height: 4),
                          Text(
                            reads.any((receipt) => receipt['message_id'] == message['id'] && receipt['user_id'] != uid) ? 'Seen' : 'Sent',
                            style: TextStyle(fontSize: 9, color: reads.any((receipt) => receipt['message_id'] == message['id'] && receipt['user_id'] != uid) ? _chatBlue : Colors.white54, fontWeight: FontWeight.w700),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
                  },
                );
              },
            );
              },
            );
          },
        )),
        if (_replyTo != null) Container(color: _chatCard, padding: const EdgeInsets.all(8), child: Row(children: [const Icon(Icons.reply, color: _chatBlue), Expanded(child: Text('Replying to selected message', style: const TextStyle(fontSize: 11))), IconButton(onPressed: () => setState(() => _replyTo = null), icon: const Icon(Icons.close))])),
        SafeArea(top: false, child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 12, 10),
          child: Row(children: [
            IconButton(onPressed: _sending ? null : _sendPhoto, icon: const Icon(Icons.add_photo_alternate_outlined, color: _chatBlue)),
            IconButton(onPressed: _sending ? null : _sendVideo, icon: const Icon(Icons.video_library_outlined, color: _chatPurple)),
            Expanded(child: TextField(
              controller: _input, onChanged: _onTyping, onSubmitted: (_) => _send(), textInputAction: TextInputAction.send,
              decoration: InputDecoration(hintText: 'Write a message…', filled: true, fillColor: _chatCard,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)),
            )),
            const SizedBox(width: 8),
            IconButton.filled(onPressed: _sending ? null : _send, icon: _sending ? const SizedBox(width:16,height:16,child:CircularProgressIndicator(strokeWidth:2)) : const Icon(Icons.arrow_upward_rounded)),
          ]),
        )),
      ]),
    );
  }
}

class _ChatVideoPreview extends StatefulWidget {
  const _ChatVideoPreview({required this.url});
  final String url;
  @override
  State<_ChatVideoPreview> createState() => _ChatVideoPreviewState();
}
class _ChatVideoPreviewState extends State<_ChatVideoPreview> {
  late final VideoPlayerController _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
  @override
  void initState() {
    super.initState();
    _controller.initialize().then((_) { if (mounted) setState(() {}); });
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => SizedBox(width: 220, height: 150, child: _controller.value.isInitialized
    ? Stack(alignment: Alignment.center, children: [
        ClipRRect(borderRadius: BorderRadius.circular(12), child: VideoPlayer(_controller)),
        IconButton.filled(onPressed: () => setState(() { _controller.value.isPlaying ? _controller.pause() : _controller.play(); }),
          icon: Icon(_controller.value.isPlaying ? Icons.pause : Icons.play_arrow)),
      ])
    : const Center(child: CircularProgressIndicator(strokeWidth: 2)));
}

class _PeoplePicker extends StatefulWidget {
  const _PeoplePicker({required this.profiles});
  final List<Map<String,dynamic>> profiles;
  @override
  State<_PeoplePicker> createState() => _PeoplePickerState();
}
class _PeoplePickerState extends State<_PeoplePicker> {
  final _search = TextEditingController();
  @override
  void dispose() { _search.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final q = _search.text.toLowerCase().trim();
    final rows = widget.profiles.where((p) => (p['username'] ?? '').toString().toLowerCase().contains(q) || (p['display_name'] ?? '').toString().toLowerCase().contains(q)).toList();
    return SafeArea(child: Padding(
      padding: EdgeInsets.only(left:16,right:16,top:18,bottom:MediaQuery.of(context).viewInsets.bottom+16),
      child: SizedBox(height: MediaQuery.of(context).size.height*.72, child: Column(children: [
        const Text('New message', style: TextStyle(fontSize:19,fontWeight:FontWeight.w900)),
        const SizedBox(height:14),
        TextField(controller:_search,onChanged:(_)=>setState(()=>{}),decoration:const InputDecoration(prefixIcon:Icon(Icons.search),hintText:'Find a NOVA creator')),
        const SizedBox(height:10),
        Expanded(child: rows.isEmpty ? const Center(child:Text('No creators found')) : ListView.builder(itemCount:rows.length,itemBuilder:(context,index){
          final p=rows[index]; final name=(p['display_name']??p['username']??'NOVA member').toString();
          return ListTile(leading:_ChatAvatar(name:name,url:p['avatar_url']?.toString(),radius:22),title:Text(name),subtitle:Text('@${p['username']??''}',style:const TextStyle(color:Colors.white54)),onTap:()=>Navigator.pop(context,p));
        })),
      ])),
    ));
  }
}

class _ChatAvatar extends StatelessWidget {
  const _ChatAvatar({required this.name, this.url, required this.radius});
  final String name; final String? url; final double radius;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: const Color(0xFF263B5A),
    backgroundImage: url == null || url!.isEmpty ? null : NetworkImage(url!),
    child: url == null || url!.isEmpty ? Text(name.isEmpty ? 'N' : name[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w900)) : null,
  );
}

class _MessageState extends StatelessWidget {
  const _MessageState({required this.icon, required this.title, required this.detail, required this.action, this.actionLabel = 'Try again'});
  final IconData icon; final String title, detail, actionLabel; final VoidCallback action;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical:46,horizontal:18), child: Column(children:[
    Icon(icon,size:44,color:_chatPurple), const SizedBox(height:12),
    Text(title,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:16)),
    const SizedBox(height:6), Text(detail,textAlign:TextAlign.center,style:const TextStyle(color:Colors.white54,fontSize:12)),
    const SizedBox(height:14), FilledButton(onPressed:action,child:Text(actionLabel)),
  ]));
}
