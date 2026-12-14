import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../design/nova_design.dart';

const _bg = NovaColors.obsidian;
const _card = NovaColors.panel;
const _blue = NovaColors.cyanBright;
const _purple = NovaColors.violet;

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _client = Supabase.instance.client;
  final _items = <Map<String, dynamic>>[];
  RealtimeChannel? _channel;
  String _filter = 'All';
  bool _loading = true;
  bool _busy = false;
  String? _error;
  String? get _userId => _client.auth.currentUser?.id;

  @override
  void initState() { super.initState(); _load(); _subscribe(); }

  void _subscribe() {
    final uid = _userId;
    if (uid == null) return;
    _channel = _client.channel('nova-notifications-' + uid)
      .onPostgresChanges(
        event: PostgresChangeEvent.all, schema: 'public', table: 'notifications',
        filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'recipient_id', value: uid),
        callback: (_) => _load(silent: true),
      ).subscribe();
  }

  Future<void> _load({bool silent = false}) async {
    final uid = _userId;
    if (uid == null) { if (mounted) setState(() { _loading = false; _error = 'Please sign in to view notifications.'; }); return; }
    if (!silent && mounted) setState(() { _loading = true; _error = null; });
    try {
      final rows = await _client.from('notifications')
        .select('id,recipient_id,actor_id,kind,post_id,created_at,is_read,actor:profiles!notifications_actor_id_fkey(username,display_name,avatar_url)')
        .eq('recipient_id', uid).order('created_at', ascending: false).limit(100);
      if (!mounted) return;
      setState(() { _items..clear()..addAll(List<Map<String, dynamic>>.from(rows)); _loading = false; _error = null; });
    } catch (e) { if (!mounted) return; setState(() { _loading = false; _error = e.toString(); }); }
  }

  Future<void> _markRead(Map<String, dynamic> item) async {
    if (item['is_read'] == true) return;
    final uid = _userId; if (uid == null) return;
    final id = item['id'] as String; setState(() => item['is_read'] = true);
    try { await _client.from('notifications').update({'is_read': true}).eq('id', id).eq('recipient_id', uid); }
    catch (e) { if (!mounted) return; setState(() => item['is_read'] = false); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not mark notification read: ' + e.toString()))); }
  }

  Future<void> _markAllRead() async {
    final uid = _userId; if (uid == null || _busy || _unread == 0) return;
    setState(() => _busy = true);
    try {
      await _client.from('notifications').update({'is_read': true}).eq('recipient_id', uid).eq('is_read', false);
      if (!mounted) return; setState(() { for (final item in _items) { item['is_read'] = true; } });
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update notifications: ' + e.toString()))); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  int get _unread => _items.where((item) => item['is_read'] != true).length;
  String _timeAgo(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal(); if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return diff.inMinutes.toString() + 'm ago';
    if (diff.inHours < 24) return diff.inHours.toString() + 'h ago';
    if (diff.inDays < 7) return diff.inDays.toString() + 'd ago';
    return date.day.toString() + '/' + date.month.toString() + '/' + date.year.toString();
  }
  String _description(String kind) {
    switch (kind) { case 'like': return 'liked your post.'; case 'follow': return 'started following you.'; case 'comment': return 'commented on your post.'; default: return 'interacted with you.'; }
  }
  IconData _icon(String kind) {
    switch (kind) { case 'like': return Icons.favorite_rounded; case 'follow': return Icons.person_add_alt_1_rounded; case 'comment': return Icons.chat_bubble_rounded; default: return Icons.notifications_rounded; }
  }
  Color _iconColor(String kind) {
    switch (kind) { case 'like': return const Color(0xFFFF5C8A); case 'follow': return _purple; case 'comment': return _blue; default: return Colors.white70; }
  }

  @override
  void dispose() { if (_channel != null) _client.removeChannel(_channel!); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final visible = _items.where((item) {
      if (_filter == 'All') return true;
      final kind = _filter == 'Likes' ? 'like' : (_filter == 'Follows' ? 'follow' : 'comment');
      return item['kind'] == kind;
    }).toList();
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(backgroundColor: Colors.transparent, surfaceTintColor: Colors.transparent, title: const NovaBrand(compact: true), actions: [
        TextButton(onPressed: _busy || _unread == 0 ? null : _markAllRead, child: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Mark all read')),
        const SizedBox(width: 8),
      ]),
      body: RefreshIndicator(onRefresh: _load, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(14, 12, 14, 28), children: [
        Row(children: [const Expanded(child: Text('Recent activity', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
          if (_unread > 0) Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(color: _purple.withOpacity(.2), borderRadius: BorderRadius.circular(20)), child: Text(_unread.toString() + ' new', style: const TextStyle(fontSize: 11, color: _blue, fontWeight: FontWeight.bold))),
        ]),
        const SizedBox(height: 14),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: ['All', 'Likes', 'Follows', 'Comments'].map((filter) => Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(filter), selected: _filter == filter, onSelected: (_) => setState(() => _filter = filter), selectedColor: _purple, backgroundColor: _card))).toList())),
        const SizedBox(height: 12),
        if (_loading) const Padding(padding: EdgeInsets.all(54), child: Center(child: CircularProgressIndicator()))
        else if (_error != null) _StateMessage(title: 'Notifications could not load', detail: _error!, onRetry: _load)
        else if (visible.isEmpty) const Padding(padding: EdgeInsets.only(top: 64), child: Column(children: [Icon(Icons.notifications_none_rounded, size: 48, color: Colors.white38), SizedBox(height: 12), Text('You are all caught up', style: TextStyle(fontWeight: FontWeight.bold)), SizedBox(height: 5), Text('Likes, follows and comments will show up here.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12))]))
        else ...visible.map(_notificationTile),
      ])),
    );
  }

  Widget _notificationTile(Map<String, dynamic> item) {
    final actor = Map<String, dynamic>.from(item['actor'] as Map? ?? {});
    final name = (actor['display_name'] ?? actor['username'] ?? 'NOVA member').toString();
    final avatar = actor['avatar_url']?.toString();
    final kind = (item['kind'] ?? '').toString(); final read = item['is_read'] == true;
    return InkWell(onTap: () => _markRead(item), borderRadius: BorderRadius.circular(16), child: Container(
      margin: const EdgeInsets.only(bottom: 9), padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(color: read ? Colors.white.withOpacity(.04) : NovaColors.violet.withOpacity(.13), borderRadius: BorderRadius.circular(19), border: Border.all(color: read ? Colors.white.withOpacity(.07) : NovaColors.violet.withOpacity(.35)), boxShadow: read ? const [] : [BoxShadow(color: NovaColors.violet.withOpacity(.08), blurRadius: 18)]),
      child: Row(children: [
        Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: NovaColors.gradient)), child: CircleAvatar(radius: 22, backgroundColor: const Color(0xFF29395A), backgroundImage: avatar == null || avatar.isEmpty ? null : NetworkImage(avatar), child: avatar == null || avatar.isEmpty ? Text(name.isEmpty ? 'N' : name[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold)) : null)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text.rich(TextSpan(children: [TextSpan(text: name, style: const TextStyle(fontWeight: FontWeight.w800)), TextSpan(text: ' ' + _description(kind))])), const SizedBox(height: 5), Text(_timeAgo(item['created_at']), style: const TextStyle(fontSize: 11, color: Colors.white54))])),
        const SizedBox(width: 8), Icon(_icon(kind), color: _iconColor(kind), size: 21),
        if (!read) ...[const SizedBox(width: 8), Container(width: 7, height: 7, decoration: const BoxDecoration(color: _blue, shape: BoxShape.circle))],
      ]),
    ));
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({required this.title, required this.detail, required this.onRetry});
  final String title; final String detail; final Future<void> Function() onRetry;
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 48), child: Column(children: [
    const Icon(Icons.cloud_off_rounded, size: 42, color: Colors.white54), const SizedBox(height: 12),
    Text(title, style: const TextStyle(fontWeight: FontWeight.bold)), const SizedBox(height: 6),
    Text(detail, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 11)), const SizedBox(height: 12),
    FilledButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh_rounded), label: const Text('Try again')),
  ]));
}
class NotificationBell extends StatefulWidget {
  const NotificationBell({super.key, required this.onPressed});
  final VoidCallback onPressed;
  @override
  State<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends State<NotificationBell> {
  final _client = Supabase.instance.client;
  RealtimeChannel? _channel;
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _refreshCount();
    final uid = _client.auth.currentUser?.id;
    if (uid != null) {
      _channel = _client.channel('nova-notification-badge-' + uid)
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'recipient_id', value: uid),
          callback: (_) => _refreshCount(),
        ).subscribe();
    }
  }

  Future<void> _refreshCount() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final rows = await _client.from('notifications').select('id')
        .eq('recipient_id', uid).eq('is_read', false).limit(100);
      if (mounted) setState(() => _unread = rows.length);
    } catch (_) {}
  }

  @override
  void dispose() {
    if (_channel != null) _client.removeChannel(_channel!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: _unread == 0 ? 'Notifications' : 'Notifications, ' + _unread.toString() + ' unread',
    onPressed: widget.onPressed,
    icon: Stack(clipBehavior: Clip.none, children: [
      const Icon(Icons.notifications_none_rounded),
      if (_unread > 0) Positioned(
        right: -7, top: -6,
        child: Container(
          constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(color: const Color(0xFFFF4D78), borderRadius: BorderRadius.circular(10), border: Border.all(color: _bg, width: 1.5)),
          child: Text(_unread > 99 ? '99+' : _unread.toString(), textAlign: TextAlign.center, style: const TextStyle(fontSize: 9, height: 1.35, color: Colors.white, fontWeight: FontWeight.w900)),
        ),
      ),
    ]),
  );
}
