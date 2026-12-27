import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'firebase_options.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'screens/auth_screen.dart';
import 'widgets/liquid_glass.dart';
import 'services/user_profile_service.dart';
import 'services/social_content_service.dart';
import 'services/fcm_service.dart';
import 'services/chat_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.android);
  await Supabase.initialize(
    url: 'https://ahartvfaxzqsxrhlkaio.supabase.co',
    publishableKey: 'sb_publishable_v-GYdlMKAK8HxdBTPSLbiA_dazAWj27',
  );
  runApp(const NovaSocialApp());
}

class NovaSocialApp extends StatefulWidget {
  const NovaSocialApp({super.key});
  @override
  State<NovaSocialApp> createState() => _NovaSocialAppState();
}

class _NovaSocialAppState extends State<NovaSocialApp> {
  bool _isDark = true;

  void _toggleTheme() => setState(() => _isDark = !_isDark);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LUMIO',
      debugShowCheckedModeBanner: false,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF5F5F7),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7650C8), brightness: Brightness.light),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF5F5F7), foregroundColor: Color(0xFF1D1D1F)),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF070A12),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFB8C4FF), brightness: Brightness.dark),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF070A12), foregroundColor: Colors.white),
        useMaterial3: true,
      ),
      home: Builder(
        builder: (context) => AuthScreen(
          onContinue: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => SocialHomePage(isDark: _isDark, onToggleTheme: _toggleTheme)),
          ),
        ),
      ),
    );
  }
}

class SocialHomePage extends StatefulWidget {
  const SocialHomePage({super.key, required this.isDark, required this.onToggleTheme});
  final bool isDark;
  final VoidCallback onToggleTheme;

  @override
  State<SocialHomePage> createState() => _SocialHomePageState();
}

class _SocialHomePageState extends State<SocialHomePage> {
  int _tab = 0;
  final List<Map<String, String>> _draftPosts = [];
  final List<Map<String, String>> _stories = [];
  final List<Map<String, String>> _savedPosts = [];
  final ImagePicker _storyPicker = ImagePicker();
  static const _tabs = ['Home', 'Explore', 'Create', 'Reels', 'Profile'];
  static const _icons = [
    Icons.home_rounded,
    Icons.explore_rounded,
    Icons.add_box_rounded,
    Icons.play_circle_fill_rounded,
    Icons.person_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080A12),
      extendBody: true,
      body: LumioBackdrop(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 16, 14),
                child: Row(
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('LUMIO', style: TextStyle(
                          fontSize: 25, fontWeight: FontWeight.w900,
                          letterSpacing: 2.2, color: Colors.white,
                        )),
                        SizedBox(height: 1),
                        Text('YOUR WORLD, IN MOTION', style: TextStyle(
                          fontSize: 8, letterSpacing: 2.0,
                          fontWeight: FontWeight.w700, color: Color(0xFFB9B7D8),
                        )),
                      ],
                    ),
                    const Spacer(),
                    LiquidGlassSurface(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                      radius: 28,
                      blur: 18,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        _topAction(
                          icon: widget.isDark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
                          tooltip: 'Switch appearance',
                          onPressed: widget.onToggleTheme,
                        ),
                        _topAction(
                          icon: Icons.chat_bubble_outline_rounded,
                          tooltip: 'Messages',
                          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _ChatsPage())),
                        ),
                        _topAction(
                          icon: Icons.bookmark_border_rounded,
                          tooltip: 'Saved posts',
                          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _SavedPostsPage(posts: List<Map<String, String>>.from(_savedPosts)))),
                        ),
                        _topAction(
                          icon: Icons.notifications_none_rounded,
                          tooltip: 'Notifications',
                          onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _NotificationsPage())),
                        ),
                      ]),
                    ),
                  ],
                ),
              ),
              Expanded(child: _buildTab()),
            ],
          ),
        ),
      ),
      bottomNavigationBar: LumioBottomDock(
        selectedIndex: _tab,
        onSelected: (value) => setState(() => _tab = value),
      ),
    );
  }

  Widget _topAction({required IconData icon, required String tooltip, required VoidCallback onPressed}) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints.tightFor(width: 39, height: 40),
      icon: Icon(icon, size: 19, color: const Color(0xFFF1F0FF)),
    );
  }

  Widget _buildTab() {
    if (_tab == 0) return const _HomeFeedPage();
    if (_tab == 1) return const _ExplorePage();
    if (_tab == 2) {
      return _CreatePostPage(onPublish: (caption, imagePath) async {
        try {
          await SocialContentService().createPost(
            caption: caption,
            image: imagePath == null ? null : File(imagePath),
          );
          if (!mounted) return;
          setState(() => _tab = 0);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Your post is live on LUMIO.')),
          );
        } catch (error) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Post could not be published: $error')),
          );
        }
      });
    }
    if (_tab == 3) return const _ReelsPage();
    if (_tab == 4) return const _ProfilePage();

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.auto_awesome_rounded, size: 52, color: Color(0xFFC6D0FF)),
            const SizedBox(height: 18),
            const Text(
              'Your LUMIO world starts here',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your feed will show real posts from people you connect with. No sample accounts or placeholder posts.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60, height: 1.45),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: () => setState(() => _tab = 1),
              icon: const Icon(Icons.explore_outlined),
              label: const Text('Explore LUMIO'),
            ),
          ],
        ),
      ),
    );
  }

  String _postKey(Map<String, String> post) => (post['username'] ?? 'you') + '|' + (post['caption'] ?? '') + '|' + (post['tag'] ?? '') + '|' + (post['imagePath'] ?? '');
  bool _isSaved(Map<String, String> post) => _savedPosts.any((item) => _postKey(item) == _postKey(post));
  void _toggleSaved(Map<String, String> post, bool saved) {
    setState(() {
      _savedPosts.removeWhere((item) => _postKey(item) == _postKey(post));
      if (saved) _savedPosts.add(Map<String, String>.from(post));
    });
  }

  Future<void> _addStory() async {
    try {
      final picked = await _storyPicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 2000,
      );
      if (picked == null || !mounted) return;
      setState(() => _stories.insert(0, {
        'path': picked.path,
        'createdAt': DateTime.now().toIso8601String(),
      }));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your story was added to this device preview.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not add story: $error')),
      );
    }
  }

  void _openStory(int index) {
    if (index < 0 || index >= _stories.length) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _StoryViewerPage(
        stories: List<Map<String, String>>.from(_stories),
        initialIndex: index,
      ),
    ));
  }

  void _showNotice(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature module is not connected yet.')),
    );
  }
}




class _HomeFeedPage extends StatefulWidget {
  const _HomeFeedPage({super.key});
  @override
  State<_HomeFeedPage> createState() => _HomeFeedPageState();
}

class _HomeFeedPageState extends State<_HomeFeedPage> {
  final SocialContentService _service = SocialContentService();
  late Future<List<Map<String, dynamic>>> _feed;

  @override
  void initState() {
    super.initState();
    _feed = _service.loadFeed();
  }

  Future<void> _refresh() async {
    final next = _service.loadFeed();
    setState(() => _feed = next);
    await next;
  }

  String _timeLabel(dynamic value) {
    if (value == null) return '';
    final date = DateTime.tryParse(value.toString())?.toLocal();
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return diff.inMinutes.toString() + 'm ago';
    if (diff.inDays < 1) return diff.inHours.toString() + 'h ago';
    return diff.inDays.toString() + 'd ago';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _feed,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.cloud_off_rounded, size: 48, color: Colors.white54),
              const SizedBox(height: 12),
              const Text('Your feed could not load', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(snapshot.error.toString(), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white60)),
              const SizedBox(height: 14),
              OutlinedButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh), label: const Text('Try again')),
            ]),
          ));
        }
        final posts = snapshot.data ?? [];
        if (posts.isEmpty) {
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(22, 48, 22, 120),
              children: [
                const SizedBox(height: 42),
                const Icon(Icons.auto_awesome_rounded, size: 42, color: Color(0xFFD9D7FF)),
                const SizedBox(height: 24),
                const Text('A fresh feed.\nA world to discover.', textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 29, height: 1.08, fontWeight: FontWeight.w900, letterSpacing: -0.8)),
                const SizedBox(height: 12),
                const Text('Your LUMIO story begins with the people you follow and the moments you share.',
                  textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFB8B6C9), height: 1.5, fontSize: 14)),
                const SizedBox(height: 30),
                LiquidGlassSurface(
                  radius: 30, blur: 20,
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 26),
                  child: Column(children: [
                    Container(
                      width: 76, height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                          colors: [Color(0xFFB6B8FF), Color(0xFF8B7CFF), Color(0xFF65D8E8)]),
                        boxShadow: [BoxShadow(color: Color(0xFF8B7CFF).withValues(alpha: .28), blurRadius: 30, spreadRadius: 2)],
                      ),
                      child: const Icon(Icons.add_rounded, size: 38, color: Color(0xFF10111B)),
                    ),
                    const SizedBox(height: 18),
                    const Text('Be the first to share', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 7),
                    const Text('No sample accounts. No pretend activity. Just real people and real posts.',
                      textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFB8B6C9), height: 1.45)),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _ExplorePage())),
                      icon: const Icon(Icons.explore_rounded),
                      label: const Text('Discover people'),
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFFD5D3FF), foregroundColor: const Color(0xFF17152B)),
                    ),
                  ]),
                ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
            itemCount: posts.length,
            itemBuilder: (context, index) {
              final post = posts[index];
              final profile = post['profiles'] is Map
                  ? Map<String, dynamic>.from(post['profiles'] as Map)
                  : <String, dynamic>{};
              final name = (profile['display_name'] as String?)?.trim();
              final username = (profile['username'] as String?) ?? 'lumio_user';
              final shownName = name == null || name.isEmpty ? username : name;
              final avatarUrl = profile['avatar_url'] as String?;
              final mediaUrl = post['resolved_media_url'] as String?;
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .065),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: Colors.white.withValues(alpha: .13)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF49327D),
                      backgroundImage: avatarUrl == null || avatarUrl.isEmpty ? null : NetworkImage(avatarUrl),
                      child: avatarUrl == null || avatarUrl.isEmpty ? Text(shownName.isEmpty ? '?' : shownName[0].toUpperCase()) : null,
                    ),
                    title: Text(shownName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('@' + username + ' · ' + _timeLabel(post['created_at']),
                        style: const TextStyle(fontSize: 11, color: Colors.white60)),
                  ),
                  if (mediaUrl != null && mediaUrl.isNotEmpty)
                    Image.network(
                      mediaUrl,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox(
                        height: 180,
                        child: Center(child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 36)),
                      ),
                    ),
                  if ((post['caption'] as String?)?.isNotEmpty == true)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
                      child: Text(post['caption'] as String, style: const TextStyle(height: 1.4)),
                    ),
                ]),
              );
            },
          ),
        );
      },
    );
  }
}

class _NotificationsPage extends StatefulWidget {
  const _NotificationsPage({super.key});
  @override
  State<_NotificationsPage> createState() => _NotificationsPageState();
}
class _NotificationsPageState extends State<_NotificationsPage> {
  String _filter = 'All';
  final List<Map<String, dynamic>> _items = [];
  void _markAllRead() => setState(() {
    for (final item in _items) { item['read'] = true; }
  });
  @override
  Widget build(BuildContext context) {
    final unread = _items.where((item) => item['read'] == false).length;
    final visibleItems = _filter == 'All' ? _items : _items.where((item) => item['type'] == _filter).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(tooltip: 'Clear notifications', onPressed: _items.isEmpty ? null : () => setState(_items.clear), icon: const Icon(Icons.delete_outline_rounded)),
          TextButton(onPressed: unread == 0 ? null : _markAllRead, child: const Text('Mark all read')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
        children: [
          Row(children: [
            const Expanded(child: Text('Recent activity', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            if (unread > 0) Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFF7650C8), borderRadius: BorderRadius.circular(20)),
              child: Text('$unread new', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            ),
          ]),
          const SizedBox(height: 14),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: ['All', 'Likes', 'Follows', 'Comments'].map((filter) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(label: Text(filter), selected: _filter == filter,
              onSelected: (_) => setState(() => _filter = filter),
              selectedColor: const Color(0xFF7650C8), backgroundColor: const Color(0xFF151827)),
          )).toList())),
          const SizedBox(height: 12),
          if (visibleItems.isEmpty) const Padding(padding: EdgeInsets.only(top: 50), child: Center(child: Text('No notifications in this filter.'))),
          ...visibleItems.asMap().entries.map((entry) {
            final item = entry.value;
            return InkWell(
              borderRadius: BorderRadius.circular(15),
              onTap: () => setState(() => item['read'] = true),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: item['read'] == true ? const Color(0xFF101522) : const Color(0xFF1B2032),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white.withOpacity(0.045)),
                ),
                child: Row(children: [
                  CircleAvatar(radius: 23, backgroundColor: const Color(0xFF49327D),
                    child: Text(item['name'].toString()[0], style: const TextStyle(fontWeight: FontWeight.bold))),
                  const SizedBox(width: 11),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text.rich(TextSpan(children: [
                      TextSpan(text: item['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                      TextSpan(text: ' ' + item['action'].toString()),
                    ])),
                    const SizedBox(height: 4),
                    Text(item['time'], style: const TextStyle(fontSize: 11, color: Colors.white54)),
                  ])),
                  const SizedBox(width: 8),
                  Icon(item['icon'] as IconData, color: item['color'] as Color, size: 21),
                  if (item['read'] == false) ...[
                    const SizedBox(width: 7),
                    Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFF9B72F2), shape: BoxShape.circle)),
                  ],
                ]),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ChatsPage extends StatefulWidget {
  const _ChatsPage({super.key});
  @override
  State<_ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<_ChatsPage> {
  static const int _pageSize = 30;
  final TextEditingController _search = TextEditingController();
  final ChatService _chatService = ChatService();
  final List<Map<String, dynamic>> _conversations = [];
  int? _nextOffset;
  bool _hasMore = false;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _loadFirstPage();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _preview(Map<String, dynamic> chat) {
    final body = (chat['last_message_body'] as String?)?.trim();
    if (body != null && body.isNotEmpty) return body;
    if (chat['last_message_type'] == 'image') return 'Photo';
    return 'Start a conversation';
  }

  String _timeLabel(dynamic value) {
    if (value is! String) return '';
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return '';
    final now = DateTime.now();
    if (date.year == now.year && date.month == now.month && date.day == now.day) {
      final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
      return '$hour:${date.minute.toString().padLeft(2, '0')}';
    }
    return '${date.day}/${date.month}';
  }

  Future<void> _loadFirstPage() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
        _conversations.clear();
        _nextOffset = null;
        _hasMore = false;
      });
    }
    try {
      final page = await _chatService.loadInbox(offset: 0, limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _conversations.addAll(page.conversations);
        _nextOffset = page.nextOffset;
        _hasMore = page.hasMore;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore || _nextOffset == null) return;
    setState(() => _loadingMore = true);
    try {
      final page = await _chatService.loadInbox(
        offset: _nextOffset!,
        limit: _pageSize,
      );
      if (!mounted) return;
      final knownIds = _conversations.map((row) => row['chat_id'].toString()).toSet();
      final freshRows = page.conversations
          .where((row) => !knownIds.contains(row['chat_id'].toString()))
          .toList();
      setState(() {
        _conversations.addAll(freshRows);
        _nextOffset = page.nextOffset;
        _hasMore = page.hasMore;
        _loadingMore = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load more conversations: $error')),
      );
    }
  }

  Future<void> _refresh() => _loadFirstPage();

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final conversations = _conversations.where((chat) {
      final name = (chat['display_name'] ?? '').toString().toLowerCase();
      final username = (chat['username'] ?? '').toString().toLowerCase();
      return name.contains(query) || username.contains(query);
    }).toList(growable: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages', style: TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: 'Refresh conversations',
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search people or conversations',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty ? null : IconButton(
                  onPressed: () { _search.clear(); setState(() {}); },
                  icon: const Icon(Icons.close),
                ),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.cloud_off_rounded, size: 42, color: Colors.white54),
                            const SizedBox(height: 12),
                            const Text('Could not load your conversations.'),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _refresh,
                              icon: const Icon(Icons.refresh),
                              label: const Text('Try again'),
                            ),
                          ]),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _refresh,
                        child: conversations.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: const [
                                  SizedBox(height: 90),
                                  Icon(Icons.forum_outlined, size: 54, color: Colors.white38),
                                  SizedBox(height: 16),
                                  Center(child: Text('No conversations found')),
                                  SizedBox(height: 6),
                                  Center(child: Text('Start a chat with someone you follow.',
                                    style: TextStyle(color: Colors.white54))),
                                ],
                              )
                            : ListView.separated(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                itemCount: conversations.length + (_hasMore ? 1 : 0),
                                separatorBuilder: (_, index) =>
                                    index >= conversations.length - 1
                                        ? const SizedBox.shrink()
                                        : const Divider(height: 1, indent: 68),
                                itemBuilder: (context, index) {
                                  if (index >= conversations.length) {
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 16),
                                      child: Center(
                                        child: _loadingMore
                                            ? const CircularProgressIndicator()
                                            : OutlinedButton.icon(
                                                onPressed: _loadMore,
                                                icon: const Icon(Icons.expand_more_rounded),
                                                label: const Text('Load more conversations'),
                                              ),
                                      ),
                                    );
                                  }
                                  final chat = conversations[index];
                                  final name = (chat['display_name'] ?? 'NOVA user').toString();
                                  final username = (chat['username'] ?? '').toString();
                                  final avatar = (chat['avatar_url'] ?? '').toString();
                                  final initial = name.isNotEmpty ? name.substring(0, 1).toUpperCase() : 'N';
                                  return ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
                                    leading: CircleAvatar(
                                      radius: 25,
                                      backgroundColor: const Color(0xFF49327D),
                                      backgroundImage: avatar.startsWith('https://') ? NetworkImage(avatar) : null,
                                      child: avatar.startsWith('https://')
                                          ? null
                                          : Text(initial, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    ),
                                    title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    subtitle: Text(
                                      username.isEmpty ? _preview(chat) : '@$username • ${_preview(chat)}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    trailing: Text(
                                      _timeLabel(chat['last_message_at']),
                                      style: const TextStyle(color: Colors.white54, fontSize: 11),
                                    ),
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => _ChatThreadPage(
                                          chatId: chat['chat_id'].toString(),
                                          otherUserId: chat['other_user_id'].toString(),
                                          otherName: name,
                                          avatarUrl: avatar,
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _ChatThreadPage extends StatefulWidget {
  const _ChatThreadPage({
    required this.chatId,
    required this.otherUserId,
    required this.otherName,
    required this.avatarUrl,
  });

  final String chatId;
  final String otherUserId;
  final String otherName;
  final String avatarUrl;

  @override
  State<_ChatThreadPage> createState() => _ChatThreadPageState();
}

class _ChatThreadPageState extends State<_ChatThreadPage> with WidgetsBindingObserver {
  final ChatService _service = ChatService();
  final TextEditingController _composer = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final ImagePicker _picker = ImagePicker();
  final Set<String> _readMarked = <String>{};
  bool _sending = false;
  bool _uploadingImage = false;
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _service.setPresence(isOnline: true).catchError((_) {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final online = state == AppLifecycleState.resumed;
    _service.setPresence(isOnline: online).catchError((_) {});
    if (!online && _isTyping) {
      _isTyping = false;
      _service.setTyping(chatId: widget.chatId, isTyping: false).catchError((_) {});
    }
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _composer.clear();
    try {
      await _service.setTyping(chatId: widget.chatId, isTyping: false);
      await _service.sendText(chatId: widget.chatId, text: text);
    } catch (_) {
      if (mounted) {
        _composer.text = text;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Message could not be sent. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickAndSendImage() async {
    if (_uploadingImage) return;
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 82,
      maxWidth: 1800,
    );
    if (picked == null || !mounted) return;
    setState(() => _uploadingImage = true);
    try {
      await _service.sendImage(chatId: widget.chatId, image: File(picked.path));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo could not be sent. Check storage access and try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  void _onComposerChanged(String value) {
    final next = value.trim().isNotEmpty;
    if (next == _isTyping) return;
    _isTyping = next;
    _service.setTyping(chatId: widget.chatId, isTyping: next).catchError((_) {});
  }

  Widget _messageImage(String reference) {
    return FutureBuilder<String>(
      future: _service.resolveImageUrl(reference),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const SizedBox(
            width: 190, height: 130,
            child: Center(child: Icon(Icons.broken_image_outlined)),
          );
        }
        if (!snapshot.hasData) {
          return const SizedBox(
            width: 190, height: 130,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          );
        }
        return ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            snapshot.data!,
            width: 220,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox(
              width: 190, height: 130,
              child: Center(child: Icon(Icons.broken_image_outlined)),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _service.setPresence(isOnline: false).catchError((_) {});
    _composer.dispose();
    if (_isTyping) {
      _service.setTyping(chatId: widget.chatId, isTyping: false).catchError((_) {});
    }
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myUid = _service.currentUid;
    final avatar = widget.avatarUrl;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundImage: avatar.startsWith('https://') ? NetworkImage(avatar) : null,
              child: avatar.startsWith('https://')
                  ? null
                  : Text(widget.otherName.isEmpty ? 'N' : widget.otherName.substring(0, 1).toUpperCase()),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _service.watchTyping(widget.chatId),
                builder: (context, snapshot) {
                  final typing = (snapshot.data ?? []).any((row) =>
                    row['user_id'] == widget.otherUserId && row['is_typing'] == true);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.otherName, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      StreamBuilder<List<Map<String, dynamic>>>(
                        stream: _service.watchPresence(),
                        builder: (context, presenceSnapshot) {
                          final rows = (presenceSnapshot.data ?? []).where(
                            (row) => row['user_id'] == widget.otherUserId);
                          final row = rows.isEmpty ? null : rows.first;
                          final online = row?['is_online'] == true;
                          final lastSeen = DateTime.tryParse((row?['last_seen'] ?? '').toString())?.toLocal();
                          final status = typing ? 'typing…' : online ? 'Online' :
                            lastSeen == null ? 'Offline' : 'Last seen ${lastSeen.hour.toString().padLeft(2, '0')}:${lastSeen.minute.toString().padLeft(2, '0')}';
                          return Text(status, style: TextStyle(fontSize: 11,
                            color: typing || online ? Colors.greenAccent : Colors.white54));
                        },
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _service.watchReadReceipts(widget.chatId),
              builder: (context, receiptSnapshot) {
                final receipts = receiptSnapshot.data ?? const <Map<String, dynamic>>[];
                return StreamBuilder<List<Map<String, dynamic>>>(
                  stream: _service.watchMessages(widget.chatId),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) return const Center(child: Text('Unable to load messages.'));
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final messages = snapshot.data!;
                    for (final message in messages) {
                      final id = message['id']?.toString();
                      if (message['sender_id'] != myUid && id != null && _readMarked.add(id)) {
                        _service.markMessageRead(chatId: widget.chatId, messageId: id).catchError((_) {});
                      }
                    }
                    if (messages.isEmpty) return const Center(child: Text('Say hello and start the conversation.',
                      style: TextStyle(color: Colors.white54)));
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
                    });
                    return ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(14, 18, 14, 18),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        final mine = message['sender_id'] == myUid;
                        final body = (message['body'] ?? '').toString();
                        final isImage = message['message_type'] == 'image';
                        final messageId = message['id']?.toString();
                        final isRead = mine && messageId != null && receipts.any((receipt) =>
                          receipt['message_id']?.toString() == messageId &&
                          receipt['user_id']?.toString() == widget.otherUserId);
                        final created = DateTime.tryParse((message['created_at'] ?? '').toString())?.toLocal();
                        final time = created == null ? '' :
                          '${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
                        return Align(
                          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                            decoration: BoxDecoration(
                              color: mine ? const Color(0xFF6841B8) :
                                Theme.of(context).colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(17), topRight: const Radius.circular(17),
                                bottomLeft: Radius.circular(mine ? 17 : 5),
                                bottomRight: Radius.circular(mine ? 5 : 17)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (isImage && (message['media_url'] ?? '').toString().isNotEmpty)
                                  _messageImage(message['media_url'].toString())
                                else if (body.isNotEmpty)
                                  Padding(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    child: Text(body)),
                                if (time.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Row(mainAxisSize: MainAxisSize.min, children: [
                                    Text(time, style: const TextStyle(fontSize: 10, color: Colors.white60)),
                                    if (mine) ...[
                                      const SizedBox(width: 5),
                                      Text(isRead ? 'Seen' : 'Sent', style: TextStyle(fontSize: 10,
                                        color: isRead ? Colors.lightBlueAccent : Colors.white60)),
                                    ],
                                  ]),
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
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 10),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Send photo',
                    onPressed: _uploadingImage ? null : _pickAndSendImage,
                    icon: _uploadingImage
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.image_outlined),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _composer,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: _onComposerChanged,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Message...',
                        filled: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: _sending
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.send_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExplorePage extends StatefulWidget {
  const _ExplorePage({super.key});
  @override
  State<_ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<_ExplorePage> {
  final TextEditingController _search = TextEditingController();
  final SocialContentService _service = SocialContentService();
  Future<List<Map<String, dynamic>>>? _results;
  Set<String> _following = {};
  bool _followingLoaded = false;
  final Set<String> _busy = {};

  @override
  void initState() {
    super.initState();
    _results = _service.searchProfiles('');
    _loadFollowing();
  }

  Future<void> _loadFollowing() async {
    try {
      final ids = await _service.loadFollowingIds();
      if (!mounted) return;
      setState(() {
        _following = ids;
        _followingLoaded = true;
      });
    } catch (_) {
      if (mounted) setState(() => _followingLoaded = true);
    }
  }

  void _searchProfiles(String value) {
    setState(() => _results = _service.searchProfiles(value));
  }

  Future<void> _toggleFollow(String userId) async {
    if (_busy.contains(userId)) return;
    setState(() => _busy.add(userId));
    try {
      final followed = await _service.toggleFollow(userId);
      if (!mounted) return;
      setState(() {
        if (followed) {
          _following.add(userId);
        } else {
          _following.remove(userId);
        }
        _busy.remove(userId);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _busy.remove(userId));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Follow update failed: $error')),
      );
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
      children: [
        const Text('Explore', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900)),
        const SizedBox(height: 5),
        const Text('Find real people on LUMIO.', style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 18),
        TextField(
          controller: _search,
          onChanged: _searchProfiles,
          decoration: InputDecoration(
            hintText: 'Search by name or username',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: _search.text.isEmpty ? null : IconButton(
              onPressed: () {
                _search.clear();
                _searchProfiles('');
              },
              icon: const Icon(Icons.close_rounded),
            ),
            filled: true,
            fillColor: Colors.white.withValues(alpha: .075),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 18),
        FutureBuilder<List<Map<String, dynamic>>>(
          future: _results,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.only(top: 70),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(child: Text('Could not load people: ' + snapshot.error.toString(), textAlign: TextAlign.center)),
              );
            }
            final people = snapshot.data ?? [];
            if (people.isEmpty) {
              return const Padding(
                padding: EdgeInsets.only(top: 70),
                child: Column(children: [
                  Icon(Icons.people_outline_rounded, size: 48, color: Colors.white54),
                  SizedBox(height: 12),
                  Text('No people found', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 5),
                  Text('Try another search, or invite people to join LUMIO.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
                ]),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_search.text.trim().isEmpty ? 'People on LUMIO' : 'Search results',
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                ...people.map((person) {
                  final id = person['id'] as String;
                  final displayName = (person['display_name'] as String?)?.trim();
                  final username = (person['username'] as String?) ?? 'lumio_user';
                  final name = displayName == null || displayName.isEmpty ? username : displayName;
                  final avatarUrl = person['avatar_url'] as String?;
                  final following = _following.contains(id);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 9),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .065),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: .12)),
                    ),
                    child: Row(children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: const Color(0xFF49327D),
                        backgroundImage: avatarUrl == null || avatarUrl.isEmpty ? null : NetworkImage(avatarUrl),
                        child: avatarUrl == null || avatarUrl.isEmpty
                            ? Text(name.isEmpty ? '?' : name[0].toUpperCase())
                            : null,
                      ),
                      const SizedBox(width: 11),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text('@' + username, style: const TextStyle(fontSize: 12, color: Colors.white60)),
                          if ((person['bio'] as String?)?.isNotEmpty == true)
                            Text(person['bio'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: Colors.white54)),
                        ],
                      )),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: !_followingLoaded || _busy.contains(id) ? null : () => _toggleFollow(id),
                        child: _busy.contains(id)
                            ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(following ? 'Following' : 'Follow'),
                      ),
                    ]),
                  );
                }),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _CreatorProfilePage extends StatefulWidget {
  const _CreatorProfilePage({required this.name, required this.handle, required this.bio, required this.isFollowing, required this.onFollowChanged, required this.onBlocked});
  final String name, handle, bio;
  final bool isFollowing;
  final ValueChanged<bool> onFollowChanged;
  final VoidCallback onBlocked;
  @override
  State<_CreatorProfilePage> createState() => _CreatorProfilePageState();
}
class _CreatorProfilePageState extends State<_CreatorProfilePage> {
  late bool _following = widget.isFollowing;
  void _toggleFollow() {
    setState(() => _following = !_following);
    widget.onFollowChanged(_following);
  }

  Future<void> _blockCreator() async {
    final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Block this account?'),
      content: Text('You will no longer see ${widget.handle} in Explore suggestions. You can unblock them later when account management is added.'),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Block'))],
    ));
    if (confirmed == true && mounted) {
      widget.onBlocked();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${widget.handle} blocked in this preview.')));
      Navigator.of(context).pop();
    }
  }

  Future<void> _reportCreator() async {
    const reasons = ['Spam', 'Harassment or bullying', 'Hate speech', 'Violence or dangerous content', 'Scam or impersonation', 'Other'];
    final reason = await showDialog<String>(context: context, builder: (dialogContext) => SimpleDialog(
      title: const Text('Report account'),
      children: reasons.map((value) => SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, value), child: Text(value))).toList(),
    ));
    if (reason != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Report noted: $reason. This is a local preview; it has not been sent.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Creator profile')),
    body: ListView(padding: const EdgeInsets.all(22), children: [
      const SizedBox(height: 18),
      Center(child: CircleAvatar(radius: 48, backgroundColor: const Color(0xFF49327D), child: Text(widget.name[0], style: const TextStyle(fontSize: 38, fontWeight: FontWeight.bold)))),
      const SizedBox(height: 14),
      Center(child: Text(widget.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
      const SizedBox(height: 4),
      Center(child: Text(widget.handle, style: const TextStyle(color: Colors.white60))),
      const SizedBox(height: 12),
      Center(child: Text(widget.bio, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
      const SizedBox(height: 22),
      Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: const [
        _ProfileStat(value: '12', label: 'Posts'),
        _ProfileStat(value: '1.2K', label: 'Followers'),
        _ProfileStat(value: '340', label: 'Following'),
      ]),
      const SizedBox(height: 22),
      FilledButton.icon(onPressed: _toggleFollow, icon: Icon(_following ? Icons.check_rounded : Icons.person_add_alt_1_rounded), label: Text(_following ? 'Following' : 'Follow')),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: _blockCreator, icon: const Icon(Icons.block_rounded, size: 17), label: const Text('Block'))),
        const SizedBox(width: 10),
        Expanded(child: OutlinedButton.icon(onPressed: _reportCreator, icon: const Icon(Icons.flag_outlined, size: 17), label: const Text('Report'))),
      ]),
      const SizedBox(height: 24),
      const Divider(color: Color(0xFF39304F)),
      const SizedBox(height: 12),
      const Text('Posts', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      Container(height: 150, decoration: BoxDecoration(color: const Color(0xFF151827), borderRadius: BorderRadius.circular(16)), child: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.grid_on_rounded, size: 32, color: Colors.white54), SizedBox(height: 8), Text('Creator posts preview', style: TextStyle(color: Colors.white60))]))),
      const SizedBox(height: 14),
      const Text('Demo creator profile. Follow state is stored only while this screen is running; real accounts and follower counts need backend integration.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.white54)),
    ]),
  );
}

class _CreatePostPage extends StatefulWidget {
  const _CreatePostPage({required this.onPublish});
  final Future<void> Function(String caption, String? imagePath) onPublish;

  @override
  State<_CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<_CreatePostPage> {
  final TextEditingController _captionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  XFile? _selectedImage;
  bool _pickingImage = false;
  bool _publishing = false;
  Future<void> _publish() async {
    if (_publishing) return;
    setState(() => _publishing = true);
    try {
      await widget.onPublish(_captionController.text.trim(), _selectedImage?.path);
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }
  Future<void> _chooseImage() async {
    setState(() => _pickingImage = true);
    try {
      final image = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 2000);
      if (image != null && mounted) setState(() => _selectedImage = image);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open gallery: $error')));
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasText = _captionController.text.trim().isNotEmpty;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Create a post', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('A thought, a moment, a frame — make it yours.', style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFB7B7D0).withValues(alpha: .075),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: Colors.white.withValues(alpha: .15)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(children: [
                CircleAvatar(backgroundColor: Color(0xFF49327D), child: Icon(Icons.person)),
                SizedBox(width: 10),
                Text('Your profile', style: TextStyle(fontWeight: FontWeight.bold)),
              ]),
              const SizedBox(height: 16),
              TextField(
                controller: _captionController,
                minLines: 5,
                maxLines: 9,
                maxLength: 500,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'What would you like to share?',
                  border: InputBorder.none,
                ),
              ),
              if (_selectedImage != null) ...[
                ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(_selectedImage!.path), height: 190, width: double.infinity, fit: BoxFit.cover)),
                Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: () => setState(() => _selectedImage = null), icon: const Icon(Icons.close_rounded), label: const Text('Remove photo'))),
              ],
              const Divider(color: Color(0xFF39304F)),
              OutlinedButton.icon(
                onPressed: _pickingImage ? null : _chooseImage,
                icon: _pickingImage ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.photo_library_outlined),
                label: Text(_selectedImage == null ? 'Choose photo from gallery' : 'Change photo'),
              ),
              const Text('Your photo and caption upload to your LUMIO account when you publish.', style: TextStyle(fontSize: 11, color: Colors.white60)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: hasText && !_publishing ? _publish : null,
          icon: _publishing ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send_rounded),
          label: Text(_publishing ? 'Publishing…' : 'Publish post'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: const Color(0xFFD5D3FF), foregroundColor: const Color(0xFF17152B),
          ),
        ),
        const SizedBox(height: 10),
        const Text('Published posts are stored in your LUMIO account and can appear in the community feed.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.white54)),
      ],
    );
  }
}

class _StoryBubble extends StatelessWidget {
  const _StoryBubble({required this.label, required this.onTap, this.isAdd = false});
  final String label;
  final bool isAdd;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFFEC4899)]),
                border: Border.all(color: const Color(0xFF8B5CF6), width: 1),
              ),
              child: CircleAvatar(
                radius: 28,
                backgroundColor: const Color(0xFF202437),
                child: Icon(isAdd ? Icons.add_rounded : Icons.play_arrow_rounded,
                    size: 28, color: Colors.white70),
              ),
            ),
            const SizedBox(height: 6),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    );
  }
}


class _StoryViewerPage extends StatefulWidget {
  const _StoryViewerPage({required this.stories, required this.initialIndex});
  final List<Map<String, String>> stories;
  final int initialIndex;

  @override
  State<_StoryViewerPage> createState() => _StoryViewerPageState();
}

class _StoryViewerPageState extends State<_StoryViewerPage> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _controller,
              itemCount: widget.stories.length,
              onPageChanged: (value) => setState(() => _index = value),
              itemBuilder: (context, index) => Center(
                child: InteractiveViewer(
                  child: Image.file(
                    File(widget.stories[index]['path']!),
                    fit: BoxFit.contain,
                    width: double.infinity,
                    height: double.infinity,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Text('This story image is no longer available.'),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 12, left: 16, right: 16,
              child: Row(
                children: List.generate(widget.stories.length, (i) => Expanded(
                  child: Container(
                    height: 3,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: i <= _index ? Colors.white : Colors.white38,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                )),
              ),
            ),
            Positioned(
              top: 25, left: 14, right: 8,
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 17,
                    backgroundColor: Color(0xFF49327D),
                    child: Icon(Icons.person, size: 18),
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text('Your story', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            if (_index > 0)
              Positioned(
                left: 0, top: 80, bottom: 30, width: 70,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => _controller.previousPage(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                  ),
                ),
              ),
            if (_index < widget.stories.length - 1)
              Positioned(
                right: 0, top: 80, bottom: 30, width: 70,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => _controller.nextPage(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SavedPostsPage extends StatelessWidget {
  const _SavedPostsPage({required this.posts});
  final List<Map<String, String>> posts;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Saved posts', style: TextStyle(fontWeight: FontWeight.w800))),
    body: posts.isEmpty
      ? Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: const [
          Icon(Icons.bookmark_border_rounded, size: 58, color: Colors.white54),
          SizedBox(height: 12),
          Text('No saved posts yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          SizedBox(height: 6),
          Text('Tap the bookmark icon on any post to save it here.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
        ])))
      : ListView(padding: const EdgeInsets.all(14), children: posts.reversed.map((post) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _PostCard(username: post['username'] ?? 'NOVA creator', caption: post['caption'] ?? '', tag: post['tag'] ?? 'POST', imagePath: post['imagePath'], initiallySaved: true),
        )).toList()),
  );
}

class _PostCard extends StatefulWidget {
  const _PostCard({required this.username, required this.caption, required this.tag, this.imagePath, this.initiallySaved = false, this.onSaveChanged});
  final bool initiallySaved;
  final ValueChanged<bool>? onSaveChanged;
  final String username;
  final String caption;
  final String tag;
  final String? imagePath;

  @override
  State<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard> {
  bool _liked = false;
  late bool _saved = widget.initiallySaved;
  final List<String> _comments = [];

  Future<void> _openComments() async {
    final controller = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151827),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          18, 18, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 18,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Comments', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (_comments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('Be the first to comment.', style: TextStyle(color: Colors.white60)),
              )
            else
              ..._comments.map((comment) => ListTile(
                dense: true,
                leading: const CircleAvatar(radius: 15, child: Icon(Icons.person, size: 17)),
                title: Text(comment),
              )),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    autofocus: true,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submitComment(controller, sheetContext),
                    decoration: const InputDecoration(
                      hintText: 'Write a comment…',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Post comment',
                  onPressed: () => _submitComment(controller, sheetContext),
                  icon: const Icon(Icons.send_rounded, color: Color(0xFFB69CFF)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  void _openPostDetail() {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => _PostDetailPage(
      username: widget.username,
      caption: widget.caption,
      tag: widget.tag,
      imagePath: widget.imagePath,
      initialComments: List<String>.from(_comments),
      initiallyLiked: _liked,
      onCommentsChanged: (comments) { if (mounted) setState(() { _comments..clear()..addAll(comments); }); },
      onLikeChanged: (liked) { if (mounted) setState(() => _liked = liked); },
    )));
  }

  void _submitComment(TextEditingController controller, BuildContext sheetContext) {
    final value = controller.text.trim();
    if (value.isEmpty) return;
    setState(() => _comments.add(value));
    Navigator.of(sheetContext).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Comment added on this preview.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF151827),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0xFF49327D), child: Icon(Icons.person)),
            title: Text(widget.username, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('LUMIO'),
            trailing: const Icon(Icons.more_horiz_rounded),
          ),
          GestureDetector(
            onTap: _openPostDetail,
            child: Container(
              height: 190,
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF34245E), Color(0xFF151827), Color(0xFF5B2858)],
                ),
              ),
              child: widget.imagePath != null && widget.imagePath!.isNotEmpty
                  ? ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.file(File(widget.imagePath!), width: double.infinity, height: 190, fit: BoxFit.cover))
                  : Center(child: Text(widget.tag, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 3))),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(children: [
              IconButton(
                tooltip: _liked ? 'Unlike' : 'Like',
                onPressed: () => setState(() => _liked = !_liked),
                icon: Icon(_liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: _liked ? Colors.pinkAccent : null),
              ),
              IconButton(
                tooltip: 'Comments',
                onPressed: _openComments,
                icon: const Icon(Icons.mode_comment_outlined),
              ),
              IconButton(
                tooltip: 'Share',
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Sharing will be enabled with the backend.')),
                ),
                icon: const Icon(Icons.send_rounded),
              ),
              const Spacer(),
              IconButton(
                tooltip: _saved ? 'Remove bookmark' : 'Save post',
                onPressed: () {
                  setState(() => _saved = !_saved);
                  widget.onSaveChanged?.call(_saved);
                },
                icon: Icon(_saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    color: _saved ? const Color(0xFFB69CFF) : null),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${_liked ? 1 : 0} likes  ·  ${_comments.length} comments',
                    style: const TextStyle(fontSize: 12, color: Colors.white60)),
                const SizedBox(height: 6),
                Text(widget.caption, style: const TextStyle(height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}


class _PostDetailPage extends StatefulWidget {
  const _PostDetailPage({required this.username, required this.caption, required this.tag, required this.imagePath, required this.initialComments, required this.initiallyLiked, required this.onCommentsChanged, required this.onLikeChanged});
  final String username, caption, tag;
  final String? imagePath;
  final List<String> initialComments;
  final bool initiallyLiked;
  final ValueChanged<List<String>> onCommentsChanged;
  final ValueChanged<bool> onLikeChanged;
  @override
  State<_PostDetailPage> createState() => _PostDetailPageState();
}
class _PostDetailPageState extends State<_PostDetailPage> {
  late final List<String> _comments = List<String>.from(widget.initialComments);
  late bool _liked = widget.initiallyLiked;
  final TextEditingController _comment = TextEditingController();
  @override
  void dispose() { _comment.dispose(); super.dispose(); }
  void _sendComment() {
    final value = _comment.text.trim();
    if (value.isEmpty) return;
    setState(() => _comments.add(value));
    widget.onCommentsChanged(List<String>.from(_comments));
    _comment.clear();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Post')),
    body: Column(children: [
      Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(contentPadding: EdgeInsets.zero, leading: const CircleAvatar(backgroundColor: Color(0xFF49327D), child: Icon(Icons.person)), title: Text(widget.username, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: const Text('LUMIO')),
        const SizedBox(height: 8),
        ClipRRect(borderRadius: BorderRadius.circular(16), child: widget.imagePath != null && widget.imagePath!.isNotEmpty
          ? Image.file(File(widget.imagePath!), height: 300, width: double.infinity, fit: BoxFit.cover)
          : Container(height: 220, decoration: const BoxDecoration(gradient: LinearGradient(colors: [Color(0xFF34245E), Color(0xFF5B2858)])), child: Center(child: Text(widget.tag, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 3))))),
        Row(children: [
          IconButton(onPressed: () { setState(() => _liked = !_liked); widget.onLikeChanged(_liked); }, icon: Icon(_liked ? Icons.favorite : Icons.favorite_border, color: _liked ? Colors.pinkAccent : null)),
          Text(_liked ? '1 like' : '0 likes'),
          const SizedBox(width: 18),
          const Icon(Icons.mode_comment_outlined, size: 19),
          const SizedBox(width: 6),
          Text('${_comments.length} comments'),
        ]),
        Text(widget.caption, style: const TextStyle(height: 1.5)),
        const SizedBox(height: 20),
        const Text('Comments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (_comments.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Text('No comments yet. Be the first!', style: TextStyle(color: Colors.white60))),
        ..._comments.map((comment) => ListTile(contentPadding: EdgeInsets.zero, leading: const CircleAvatar(radius: 16, child: Icon(Icons.person, size: 17)), title: const Text('You', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)), subtitle: Text(comment))),
      ])),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 10), child: Row(children: [
        Expanded(child: TextField(controller: _comment, textInputAction: TextInputAction.send, onSubmitted: (_) => _sendComment(), decoration: InputDecoration(hintText: 'Add a comment…', filled: true, fillColor: const Color(0xFF151827), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12)))),
        const SizedBox(width: 8),
        IconButton.filled(onPressed: _sendComment, icon: const Icon(Icons.send_rounded)),
      ]))),
    ]),
  );
}

class _ReelsPage extends StatefulWidget {
  const _ReelsPage({super.key});
  @override
  State<_ReelsPage> createState() => _ReelsPageState();
}
class _ReelsPageState extends State<_ReelsPage> {
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _videos = [];
  VideoPlayerController? _controller;
  int _index = 0;
  bool _loading = false;
  bool _liked = false;
  @override
  void dispose() { _controller?.dispose(); super.dispose(); }
  Future<void> _addVideo() async {
    try {
      final video = await _picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 3));
      if (video == null || !mounted) return;
      setState(() => _videos.add(video));
      if (_videos.length == 1) _loadVideo(0);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not select video: $error')));
    }
  }
  Future<void> _loadVideo(int index) async {
    if (index < 0 || index >= _videos.length) return;
    setState(() { _index = index; _loading = true; _liked = false; });
    final previous = _controller;
    _controller = null;
    await previous?.dispose();
    final next = VideoPlayerController.file(File(_videos[index].path));
    try {
      await next.initialize();
      if (!mounted) { await next.dispose(); return; }
      next.setLooping(true);
      await next.play();
      setState(() { _controller = next; _loading = false; });
    } catch (error) {
      await next.dispose();
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Video could not play: $error')));
    }
  }
  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(fit: StackFit.expand, children: [
        if (_videos.isEmpty)
          Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.video_library_outlined, size: 64, color: Colors.white54),
            const SizedBox(height: 14),
            const Text('Your Reels space', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            const Text('Choose a video from your gallery to preview.', style: TextStyle(color: Colors.white60)),
            const SizedBox(height: 18),
            FilledButton.icon(onPressed: _addVideo, icon: const Icon(Icons.add), label: const Text('Add your first Reel')),
          ]))
        else if (_loading || controller == null)
          const Center(child: CircularProgressIndicator())
        else
          GestureDetector(
            onTap: () { if (controller.value.isPlaying) { controller.pause(); } else { controller.play(); } setState(() {}); },
            child: Center(child: AspectRatio(aspectRatio: controller.value.aspectRatio, child: VideoPlayer(controller))),
          ),
        Positioned(top: 18, left: 18, right: 18, child: Row(children: [
          const Text('REELS', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2)),
          const Spacer(),
          IconButton(onPressed: _addVideo, icon: const Icon(Icons.add_circle_outline, size: 28)),
        ])),
        if (_videos.isNotEmpty && controller != null && !_loading)
          Positioned(right: 14, bottom: 100, child: Column(children: [
            IconButton(onPressed: () => setState(() => _liked = !_liked), icon: Icon(_liked ? Icons.favorite : Icons.favorite_border, color: _liked ? Colors.pinkAccent : Colors.white, size: 32)),
            Text(_liked ? 'Liked' : 'Like', style: const TextStyle(fontSize: 11)),
            const SizedBox(height: 18),
            IconButton(onPressed: _addVideo, icon: const Icon(Icons.video_call_outlined, size: 30)),
            const Text('Add', style: TextStyle(fontSize: 11)),
          ])),
        if (_videos.length > 1)
          Positioned(left: 14, bottom: 24, child: Row(children: [
            IconButton(onPressed: _index > 0 ? () => _loadVideo(_index - 1) : null, icon: const Icon(Icons.skip_previous_rounded)),
            Text('\${_index + 1} / \${_videos.length}'),
            IconButton(onPressed: _index < _videos.length - 1 ? () => _loadVideo(_index + 1) : null, icon: const Icon(Icons.skip_next_rounded)),
          ])),
        if (controller != null && controller.value.isInitialized)
          Positioned(left: 0, right: 0, bottom: 0, child: VideoProgressIndicator(controller, allowScrubbing: true, colors: const VideoProgressColors(playedColor: Color(0xFF9B72F2), bufferedColor: Colors.white30, backgroundColor: Colors.white12))),
      ]),
    );
  }
}

class _ProfilePage extends StatefulWidget {
  const _ProfilePage({super.key});
  @override
  State<_ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<_ProfilePage> {
  String _name = 'LUMIO Creator';
  String _username = '@nova_user';
  String _bio = 'Welcome to my LUMIO profile ✨';
  String? _avatarPath;
  String? _avatarUrl;
  bool _profileLoading = true;
  final UserProfileService _profileService = UserProfileService();
  final SocialContentService _contentService = SocialContentService();
  List<Map<String, dynamic>> _posts = [];
  int _followers = 0;
  int _following = 0;
  bool _privateAccount = false;
  bool _showActivity = true;
  bool _allowMentions = true;
  bool _pushLikes = true;
  bool _pushComments = true;
  bool _pushFollows = true;
  bool _twoFactorPreview = false;
  bool _autoplayVideos = true;
  bool _dataSaver = false;
  bool _creatorMode = true;
  bool _verificationRequested = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadCloudProfile();
  }

  Future<void> _loadCloudProfile() async {
    try {
      final data = await _profileService.loadOrCreate();
      final stats = await _contentService.loadMyStats();
      final posts = await _contentService.loadMyPosts();
      if (!mounted) return;
      setState(() {
        _name = (data['display_name'] as String?)?.isNotEmpty == true ? data['display_name'] as String : _name;
        final handle = (data['username'] as String?) ?? _username.replaceFirst('@', '');
        _username = handle.startsWith('@') ? handle : '@$handle';
        _bio = (data['bio'] as String?) ?? _bio;
        _avatarUrl = data['avatar_url'] as String?;
        _followers = stats['followers'] ?? 0;
        _following = stats['following'] ?? 0;
        _posts = posts;
        _profileLoading = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _profileLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Profile sync failed: $error')));
      }
    }
  }

  Future<void> _changePhoto() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 900);
    if (picked == null || !mounted) return;
    setState(() => _avatarPath = picked.path);
    try {
      final url = await _profileService.uploadAvatar(File(picked.path));
      if (mounted) setState(() => _avatarUrl = url);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile photo synced to LUMIO.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Photo upload failed: $error')));
    }
  }

  Future<void> _editProfile() async {
    final name = TextEditingController(text: _name);
    final username = TextEditingController(text: _username);
    final bio = TextEditingController(text: _bio);
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit profile'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, maxLength: 40, decoration: const InputDecoration(labelText: 'Display name')),
          TextField(controller: username, maxLength: 24, decoration: const InputDecoration(labelText: 'Username')),
          TextField(controller: bio, maxLength: 150, maxLines: 3, decoration: const InputDecoration(labelText: 'Bio')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save')),
        ],
      ),
    );
    if (saved == true && mounted) {
      setState(() {
        _name = name.text.trim().isEmpty ? 'LUMIO Creator' : name.text.trim();
        final handle = username.text.trim().replaceAll(' ', '');
        _username = handle.isEmpty ? '@nova_user' : (handle.startsWith('@') ? handle : '@$handle');
        _bio = bio.text.trim();
      });
      try {
        await _profileService.save(displayName: _name, username: _username, bio: _bio);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved to your LUMIO account.')));
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not save profile: $error')));
      }
    }
    name.dispose();
    username.dispose();
    bio.dispose();
  }

  Future<void> _requestVerification() async {
    final sent = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Request verification'),
      content: const Text('Verification is not available yet. In the full app, you will be able to submit identity and creator details for review.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Close')),
        FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Request preview')),
      ],
    ));
    if (sent == true && mounted) {
      setState(() => _verificationRequested = true);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Verification interest saved in this preview only.')));
    }
  }

  Future<void> _switchAccount() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Multiple account switching is not available yet. Sign out to use another account.')),
    );
  }

  Future<void> _confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will be signed out of your LUMIO account on this device.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Got it')),
        ],
      ),
    );
    if (confirm == true && mounted) {
      try {
        await FcmService.instance.unregisterCurrentDevice();
        await Supabase.instance.client.auth.signOut();
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => AuthScreen(
            onContinue: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const NovaSocialApp()),
            ),
          )),
          (route) => false,
        );
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sign out failed: $error')));
        }
      }
    }
  }

  Future<void> _requestDeleteAccount() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text('Account deletion is not available in this build. Your account and cloud data will remain unchanged.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Understood')),
        ],
      ),
    );
    if (confirm == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Account deletion requires secure backend verification. No data was deleted.')));
    }
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF151827),
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(builder: (context, updateSheet) => SafeArea(child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 18),
        children: [
          const ListTile(title: Text('Profile settings', style: TextStyle(fontWeight: FontWeight.bold))),
          ListTile(leading: const Icon(Icons.person_outline), title: const Text('Edit profile'), onTap: () { Navigator.pop(sheetContext); _editProfile(); }),
          ListTile(leading: const Icon(Icons.photo_camera_outlined), title: const Text('Change profile photo'), onTap: () { Navigator.pop(sheetContext); _changePhoto(); }),
          const Divider(color: Color(0xFF39304F)),
          const ListTile(title: Text('Privacy controls', style: TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('Choose what others can see.')),
          SwitchListTile(
            secondary: const Icon(Icons.lock_outline),
            title: const Text('Private account'),
            subtitle: const Text('Only approved followers can see your posts (preview setting).'),
            value: _privateAccount,
            onChanged: (value) { setState(() => _privateAccount = value); updateSheet(() {}); },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.circle, size: 16),
            title: const Text('Show activity status'),
            subtitle: const Text('Let others see when you are active.'),
            value: _showActivity,
            onChanged: (value) { setState(() => _showActivity = value); updateSheet(() {}); },
          ),
          SwitchListTile(
            secondary: const Icon(Icons.alternate_email_rounded),
            title: const Text('Allow mentions'),
            subtitle: const Text('Allow people to mention your username.'),
            value: _allowMentions,
            onChanged: (value) { setState(() => _allowMentions = value); updateSheet(() {}); },
          ),
          const Divider(color: Color(0xFF39304F)),
          const ListTile(title: Text('Creator account', style: TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('Creator tools and verification status.')),
          SwitchListTile(
            secondary: const Icon(Icons.auto_awesome_outlined),
            title: const Text('Creator mode'),
            subtitle: const Text('Show creator account tools on your profile.'),
            value: _creatorMode,
            onChanged: (value) { setState(() => _creatorMode = value); updateSheet(() {}); },
          ),
          ListTile(
            leading: const Icon(Icons.verified_outlined, color: Color(0xFF64A8FF)),
            title: const Text('Verification'),
            subtitle: Text(_verificationRequested ? 'Request noted in this preview' : 'Not verified'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () { Navigator.pop(sheetContext); _requestVerification(); },
          ),
          const Divider(color: Color(0xFF39304F)),
          const ListTile(title: Text('Notifications', style: TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('Choose which alerts you want to preview.')),
          SwitchListTile(secondary: const Icon(Icons.favorite_outline), title: const Text('Likes'), value: _pushLikes, onChanged: (value) { setState(() => _pushLikes = value); updateSheet(() {}); }),
          SwitchListTile(secondary: const Icon(Icons.mode_comment_outlined), title: const Text('Comments'), value: _pushComments, onChanged: (value) { setState(() => _pushComments = value); updateSheet(() {}); }),
          SwitchListTile(secondary: const Icon(Icons.person_add_alt), title: const Text('New followers'), value: _pushFollows, onChanged: (value) { setState(() => _pushFollows = value); updateSheet(() {}); }),
          const Divider(color: Color(0xFF39304F)),
          const ListTile(title: Text('Security', style: TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('Account protection options.')),
          SwitchListTile(secondary: const Icon(Icons.verified_user_outlined), title: const Text('Two-factor authentication'), subtitle: const Text('Preview only; no verification is configured.'), value: _twoFactorPreview, onChanged: (value) { setState(() => _twoFactorPreview = value); updateSheet(() {}); }),
          const Divider(color: Color(0xFF39304F)),
          const ListTile(title: Text('App preferences', style: TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('Control media and data usage.')),
          SwitchListTile(secondary: const Icon(Icons.play_circle_outline), title: const Text('Autoplay videos'), value: _autoplayVideos, onChanged: (value) { setState(() => _autoplayVideos = value); updateSheet(() {}); }),
          SwitchListTile(secondary: const Icon(Icons.data_saver_off), title: const Text('Data saver'), subtitle: const Text('Reduce media data usage (preview setting).'), value: _dataSaver, onChanged: (value) { setState(() => _dataSaver = value); updateSheet(() {}); }),
          const Divider(color: Color(0xFF39304F)),
          const ListTile(title: Text('Account management', style: TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('Manage your LUMIO account.')),
          ListTile(leading: const Icon(Icons.switch_account_outlined), title: const Text('Switch account'), subtitle: const Text('Change the active preview profile'), onTap: () { Navigator.pop(sheetContext); _switchAccount(); }),
          ListTile(leading: const Icon(Icons.logout_rounded), title: const Text('Log out'), onTap: () { Navigator.pop(sheetContext); _confirmLogout(); }),
          ListTile(leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent), title: const Text('Delete account', style: TextStyle(color: Colors.redAccent)), subtitle: const Text('Requires secure account verification'), onTap: () { Navigator.pop(sheetContext); _requestDeleteAccount(); }),
          const Divider(color: Color(0xFF39304F)),
          const ListTile(leading: Icon(Icons.info_outline), title: Text('About LUMIO'), subtitle: Text('Your space. Your people. Your story.')),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4), child: Text('Settings are local preview preferences. Notifications, two-factor authentication and data controls will take effect after app services are connected.', style: TextStyle(fontSize: 11, color: Colors.white54))),
        ],
      ))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final avatar = _avatarPath;
    ImageProvider<Object>? avatarImage;
    if (avatar != null && avatar.isNotEmpty) {
      avatarImage = FileImage(File(avatar)) as ImageProvider<Object>;
    } else if (_avatarUrl != null && _avatarUrl!.isNotEmpty) {
      avatarImage = NetworkImage(_avatarUrl!) as ImageProvider<Object>;
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 125),
      children: [
        LiquidGlassSurface(
          radius: 30, blur: 20,
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Stack(alignment: Alignment.bottomRight, children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(colors: [Color(0xFFDAD8FF), Color(0xFF9D8DFF), Color(0xFF6ED8E8)]),
                    boxShadow: [BoxShadow(color: const Color(0xFF9B8CFF).withValues(alpha: .25), blurRadius: 24)],
                  ),
                  child: CircleAvatar(
                    radius: 42, backgroundColor: const Color(0xFF29263E),
                    backgroundImage: avatarImage,
                    child: avatarImage == null ? const Icon(Icons.person_rounded, size: 45, color: Color(0xFFDAD8FF)) : null,
                  ),
                ),
                Material(
                  color: const Color(0xFFD5D3FF), shape: const CircleBorder(),
                  child: InkWell(onTap: _changePhoto, customBorder: const CircleBorder(),
                    child: const Padding(padding: EdgeInsets.all(7), child: Icon(Icons.camera_alt_rounded, size: 15, color: Color(0xFF17152B)))),
                ),
              ]),
              const SizedBox(width: 16),
              Expanded(child: Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  _ProfileStat(value: _posts.length.toString(), label: 'Posts'),
                  _ProfileStat(value: _followers.toString(), label: 'Followers'),
                  _ProfileStat(value: _following.toString(), label: 'Following'),
                ]),
              )),
            ]),
            const SizedBox(height: 20),
            Row(children: [
              Flexible(child: Text(_name, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: -.45))),
              if (_creatorMode) ...[
                const SizedBox(width: 8), const Icon(Icons.auto_awesome_rounded, size: 16, color: Color(0xFFD0C8FF)),
                const SizedBox(width: 4), const Text('CREATOR', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Color(0xFFD0C8FF), letterSpacing: 1.3)),
              ],
            ]),
            if (_verificationRequested) const Padding(
              padding: EdgeInsets.only(top: 5),
              child: Row(children: [Icon(Icons.hourglass_top_rounded, size: 14, color: Colors.amber), SizedBox(width: 5), Text('Verification request preview', style: TextStyle(fontSize: 11, color: Colors.amber))]),
            ),
            const SizedBox(height: 3),
            Text(_username, style: const TextStyle(color: Color(0xFFB8B6C9), fontSize: 13)),
            const SizedBox(height: 10),
            Text(_bio.isEmpty ? 'No bio yet.' : _bio, style: const TextStyle(fontSize: 14, height: 1.4)),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(child: FilledButton.icon(
                onPressed: _editProfile, icon: const Icon(Icons.edit_rounded, size: 17), label: const Text('Edit profile'),
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48), backgroundColor: const Color(0xFFD5D3FF), foregroundColor: const Color(0xFF17152B)),
              )),
              const SizedBox(width: 10),
              LiquidGlassSurface(radius: 16, padding: EdgeInsets.zero, blur: 12,
                child: IconButton(onPressed: _openSettings, icon: const Icon(Icons.tune_rounded), tooltip: 'Profile settings')),
            ]),
          ]),
        ),
        const SizedBox(height: 26),
        Row(children: [
          const Icon(Icons.grid_view_rounded, color: Color(0xFFD0C8FF), size: 21),
          const SizedBox(width: 9),
          const Text('Your moments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: -.25)),
          const Spacer(),
          Text(_posts.length.toString() + ' POSTS', style: const TextStyle(fontSize: 9, letterSpacing: 1.2, fontWeight: FontWeight.w800, color: Color(0xFFAAA8BC))),
        ]),
        const SizedBox(height: 13),
        if (_posts.isEmpty)
          LiquidGlassSurface(
            radius: 26, blur: 16, padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
            child: Column(children: [
              Container(width: 62, height: 62,
                decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: .07), border: Border.all(color: Colors.white.withValues(alpha: .13))),
                child: const Icon(Icons.photo_library_outlined, size: 28, color: Color(0xFFC8C5E2))),
              const SizedBox(height: 14),
              const Text('Your gallery is waiting', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 5),
              const Text('Share your first moment and it will live here.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFB8B6C9), fontSize: 12, height: 1.4)),
            ]),
          )
        else
          GridView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: _posts.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 5, mainAxisSpacing: 5),
            itemBuilder: (context, index) {
              final post = _posts[index];
              final mediaUrl = post['resolved_media_url'] as String?;
              return ClipRRect(borderRadius: BorderRadius.circular(13),
                child: mediaUrl != null && mediaUrl.isNotEmpty
                  ? Image.network(mediaUrl, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: const Color(0xFF252039), child: const Icon(Icons.broken_image_outlined, color: Colors.white54)))
                  : Container(color: const Color(0xFF252039), padding: const EdgeInsets.all(8), child: Center(child: Text((post['caption'] as String?) ?? '', maxLines: 4, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center))),
              );
            },
          ),
        if (_profileLoading) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
        const SizedBox(height: 18),
        const Text('Synced with your LUMIO account', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, letterSpacing: .4, color: Color(0xFF9290A4))),
      ],
    );
  }
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label});
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Column(children: [
    Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    const SizedBox(height: 3),
    Text(label, style: const TextStyle(fontSize: 11, color: Colors.white60)),
  ]);
}

class _PlaceholderPage extends StatelessWidget {
  const _PlaceholderPage({required this.title, required this.icon, required this.subtitle});
  final String title;
  final IconData icon;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 64, color: const Color(0xFFB69CFF)),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white60)),
            const SizedBox(height: 18),
            const Text('Coming in the next development step',
                style: TextStyle(color: Color(0xFFB69CFF), fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
