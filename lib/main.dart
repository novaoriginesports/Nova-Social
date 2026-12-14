import 'dart:io';
import 'dart:ui' show FontFeature, ImageFilter;

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'firebase_options.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'screens/auth_screen.dart';
import 'screens/notifications_page.dart';
import 'screens/chat_pages.dart';
import 'services/user_profile_service.dart';
import 'services/fcm_service.dart';
import 'services/social_post_service.dart';
import 'services/social_discovery_service.dart';
import 'services/story_service.dart';
import 'services/reel_service.dart';
import 'design/nova_design.dart';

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
      title: 'NOVA SOCIAL',
      debugShowCheckedModeBanner: false,
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF5F5F7),
        colorScheme: ColorScheme.fromSeed(seedColor: NovaColors.violet, brightness: Brightness.light),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: NovaColors.obsidian,
        canvasColor: NovaColors.obsidian,
        cardColor: NovaColors.panel,
        dividerColor: Colors.white.withOpacity(.08),
        colorScheme: ColorScheme.fromSeed(seedColor: NovaColors.violet, brightness: Brightness.dark, surface: NovaColors.panel)
          .copyWith(primary: NovaColors.violet, secondary: NovaColors.cyan, surface: NovaColors.panel),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent, foregroundColor: Colors.white, elevation: 0,
          centerTitle: false, titleTextStyle: TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: Colors.white),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: Colors.white.withOpacity(.045),
          hintStyle: const TextStyle(color: NovaColors.muted, fontSize: 13),
          contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: Colors.white.withOpacity(.08))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: Colors.white.withOpacity(.08))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: const BorderSide(color: NovaColors.violet, width: 1.4)),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: const Color(0xFF1A1728), contentTextStyle: const TextStyle(color: Colors.white),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)), behavior: SnackBarBehavior.floating,
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: NovaColors.panel, indicatorColor: NovaColors.violet.withOpacity(.20), elevation: 0, height: 68,
          labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(fontSize: 10, fontWeight: states.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w500, color: states.contains(WidgetState.selected) ? NovaColors.cyanBright : Colors.white54)),
          iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(color: states.contains(WidgetState.selected) ? NovaColors.cyanBright : Colors.white54, size: 22)),
        ),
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
  final List<Map<String, dynamic>> _posts = [];
  final SocialPostService _postService = SocialPostService();
  bool _feedLoading = true;
  bool _followingFeed = false;
  String? _feedError;

  @override
  void initState() {
    super.initState();
    _loadFeed();
    _loadStories();
  }

  Future<void> _loadFeed() async {
    try {
      final rows = await _postService.loadFeed(followingOnly: _followingFeed);
      if (!mounted) return;
      setState(() { _posts..clear()..addAll(rows); _feedLoading = false; _feedError = null; });
    } catch (error) {
      if (!mounted) return;
      setState(() { _feedLoading = false; _feedError = error.toString(); });
    }
  }

  Future<void> _publishPost(String caption, String? imagePath) async {
    try {
      await _postService.createPost(caption: caption, image: imagePath == null ? null : File(imagePath));
      await _loadFeed();
      if (!mounted) return;
      setState(() => _tab = 0);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your post is live on NOVA.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Post upload failed: $error')));
    }
  }
  final List<Map<String, dynamic>> _stories = [];
  final StoryService _storyService = StoryService();
  bool _storiesLoading = true;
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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 18,
        title: const NovaBrand(compact: true),
        actions: [
          IconButton(tooltip: widget.isDark ? 'Switch to light theme' : 'Switch to dark theme', onPressed: widget.onToggleTheme, icon: Icon(widget.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, color: Colors.white70)),
          IconButton(tooltip: 'Messages', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ChatInboxPage())), icon: const Icon(Icons.forum_outlined, color: Colors.white70)),
          IconButton(tooltip: 'Saved posts', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _SavedPostsPage(posts: List<Map<String, String>>.from(_savedPosts)))), icon: const Icon(Icons.bookmark_border_rounded, color: Colors.white70)),
          NotificationBell(onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsPage()))),
          const SizedBox(width: 5),
        ],
      ),
      body: NovaBackdrop(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, .025), end: Offset.zero).animate(animation), child: child),
          ),
          child: KeyedSubtree(key: ValueKey<int>(_tab), child: _buildTab()),
        ),
      ),
      bottomNavigationBar: NovaBottomNav(selectedIndex: _tab, onSelected: (value) => setState(() => _tab = value)),

    );
  }

  Widget _buildTab() {
    if (_tab == 1) return const _ExplorePage();
    if (_tab == 2) return _CreatePostPage(onPublish: _publishPost);
    if (_tab == 3) return const _ReelsPage();
    if (_tab == 4) return _ProfilePage(posts: _posts.map((p) => {'caption': p['caption']?.toString() ?? '', 'imagePath': '', 'mediaUrl': p['media_url']?.toString() ?? ''}).toList());
    if (_feedLoading) return ListView(padding: const EdgeInsets.all(16), children: const [NovaSkeleton(height: 46, radius: 18), SizedBox(height: 14), NovaSkeleton(height: 92, radius: 22), SizedBox(height: 14), NovaSkeleton(height: 280, radius: 24), SizedBox(height: 14), NovaSkeleton(height: 240, radius: 24)]);
    if (_feedError != null) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.cloud_off_rounded, size: 42, color: Colors.white54),
      const SizedBox(height: 12), const Text('Could not load the NOVA feed.'),
      const SizedBox(height: 6), Text(_feedError!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      const SizedBox(height: 12), FilledButton.icon(onPressed: _loadFeed, icon: const Icon(Icons.refresh), label: const Text('Try again')),
    ])));
    return RefreshIndicator(
      onRefresh: _loadFeed,
      child: ListView(
        key: const PageStorageKey<String>('nova-home-feed'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
        children: [
          const NovaSectionHeading(title: 'Your universe.', subtitle: 'A living feed from the NOVA community.'),
          Row(children: [
            ChoiceChip(
              label: const Text('For you'),
              selected: !_followingFeed,
              onSelected: (selected) {
                if (!selected) return;
                setState(() { _followingFeed = false; _feedLoading = true; });
                _loadFeed();
              },
            ),
            const SizedBox(width: 8),
            ChoiceChip(
              label: const Text('Following'),
              selected: _followingFeed,
              onSelected: (selected) {
                if (!selected) return;
                setState(() { _followingFeed = true; _feedLoading = true; });
                _loadFeed();
              },
            ),
          ]),
          const SizedBox(height: 12),
          SizedBox(
            height: 104,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                GestureDetector(
                  onTap: _addStory,
                  child: SizedBox(width: 76, child: Column(children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFF4D9CFF), Color(0xFF9A7BFF)])),
                      child: const CircleAvatar(radius: 27, backgroundColor: Color(0xFF101827), child: Icon(Icons.add_rounded, size: 27)),
                    ),
                    const SizedBox(height: 6),
                    const Text('Your story', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700)),
                  ])),
                ),
                ..._stories.asMap().entries.map((entry) {
                  final story = entry.value;
                  final profile = Map<String, dynamic>.from(story['profile'] as Map? ?? {});
                  final username = (profile['username'] ?? 'nova').toString();
                  return GestureDetector(
                    onTap: () => _openStory(entry.key),
                    child: SizedBox(width: 76, child: Column(children: [
                      Container(
                        padding: const EdgeInsets.all(2.5),
                        decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFFFF5C8A), Color(0xFF9A7BFF), Color(0xFF4D9CFF)])),
                        child: CircleAvatar(radius: 27, backgroundColor: const Color(0xFF101827), backgroundImage: profile['avatar_url'] == null ? null : NetworkImage(profile['avatar_url'].toString()), child: profile['avatar_url'] == null ? Text(username[0].toUpperCase()) : null),
                      ),
                      const SizedBox(height: 6),
                      Text(username, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 10)),
                    ])),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_posts.isEmpty) const Padding(
            padding: EdgeInsets.symmetric(vertical: 48),
            child: NovaEmptyState(
              icon: Icons.auto_awesome_mosaic_rounded,
              title: 'No posts yet',
              message: 'Be the first to share something with NOVA.',
            ),
          ),
          ..._posts.map((post) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _CloudPostCard(post: post, service: _postService, onRefresh: _loadFeed),
          )),
        ],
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

  Future<void> _loadStories() async {
    try {
      final rows = await _storyService.loadActiveStories();
      if (!mounted) return;
      setState(() { _stories..clear()..addAll(rows); _storiesLoading = false; });
    } catch (error) {
      if (!mounted) return;
      setState(() => _storiesLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Stories could not load: $error')));
    }
  }

  Future<void> _addStory() async {
    try {
      final isVideo = await showModalBottomSheet<bool>(
        context: context,
        backgroundColor: const Color(0xFF151827),
        builder: (sheet) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.photo_rounded), title: const Text('Photo story'), onTap: () => Navigator.pop(sheet, false)),
          ListTile(leading: const Icon(Icons.videocam_rounded), title: const Text('Video story'), onTap: () => Navigator.pop(sheet, true)),
        ])),
      );
      if (isVideo == null || !mounted) return;
      final picked = isVideo
        ? await _storyPicker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(seconds: 60))
        : await _storyPicker.pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 2000);
      if (picked == null || !mounted) return;
      await _storyService.createStory(File(picked.path), video: isVideo);
      await _loadStories();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your story is live for 24 hours.')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not publish story: $error')));
    }
  }

  void _openStory(int index) {
    if (index < 0 || index >= _stories.length) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => _StoryViewerPage(stories: List<Map<String, dynamic>>.from(_stories), initialIndex: index, service: _storyService),
    ));
  }

  void _showNotice(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature module is not connected yet.')),
    );
  }
}




class _ChatsPage extends StatefulWidget {
  const _ChatsPage({super.key});
  @override
  State<_ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<_ChatsPage> {
  final TextEditingController _search = TextEditingController();
  static const chats = [
    {'name':'Aarav Sharma','handle':'@aarav','message':'Hey! Welcome to NOVA 👋','time':'2m','online':'yes'},
    {'name':'Meera Kapoor','handle':'@meera.k','message':'That photo looks amazing!','time':'18m','online':'yes'},
    {'name':'Kabir Singh','handle':'@kabir.play','message':'Let’s team up this weekend','time':'1h','online':'no'},
    {'name':'Ishita Verma','handle':'@ishita.v','message':'Thanks for sharing ✨','time':'3h','online':'no'},
  ];
  @override
  void dispose() { _search.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final filtered = chats.where((chat) => chat.values.any((value) => value.toLowerCase().contains(query))).toList();
    return Scaffold(appBar: AppBar(title: const Text('Messages', style: TextStyle(fontWeight: FontWeight.w900))), body: ListView(padding: const EdgeInsets.fromLTRB(16, 10, 16, 24), children: [
      const Text('Stay close.', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, letterSpacing: -0.7)),
      const SizedBox(height: 4), const Text('Your conversations, all in one place.', style: TextStyle(fontSize: 12, color: Colors.white54)),
      const SizedBox(height: 18),
      TextField(controller: _search, onChanged: (_) => setState(() {}), decoration: InputDecoration(hintText: 'Search people or conversations', prefixIcon: const Icon(Icons.search_rounded), suffixIcon: _search.text.isEmpty ? null : IconButton(onPressed: () { _search.clear(); setState(() {}); }, icon: const Icon(Icons.close_rounded)), filled: true, fillColor: const Color(0xFF101827), border: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: Color(0xFF1D2A3C))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(17), borderSide: const BorderSide(color: Color(0xFF1D2A3C))))),
      const SizedBox(height: 20), const Text('RECENT CHATS', style: TextStyle(fontSize: 10, letterSpacing: 1.6, color: Color(0xFF79B8FF), fontWeight: FontWeight.w900)), const SizedBox(height: 9),
      if (filtered.isEmpty) const Padding(padding: EdgeInsets.all(28), child: Center(child: Text('No conversations found.'))),
      ...filtered.map((chat) => Container(margin: const EdgeInsets.only(bottom: 8), decoration: BoxDecoration(color: const Color(0xFF101827), borderRadius: BorderRadius.circular(18), border: Border.all(color: const Color(0xFF1D2A3C))), child: ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
        leading: Stack(children: [
          Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFF4D9CFF), Color(0xFF9A7BFF)])), child: CircleAvatar(radius: 23, backgroundColor: const Color(0xFF17283E), child: Text(chat['name']![0], style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white)))),
          if (chat['online'] == 'yes') Positioned(right: 0, bottom: 0, child: Container(width: 11, height: 11, decoration: BoxDecoration(color: const Color(0xFF57D6A3), border: Border.all(color: const Color(0xFF101827), width: 2), shape: BoxShape.circle))),
        ]),
        title: Text(chat['name']!, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
        subtitle: Padding(padding: const EdgeInsets.only(top: 4), child: Text(chat['message']!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white60))),
        trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(chat['time']!, style: const TextStyle(color: Colors.white38, fontSize: 10)), const SizedBox(height: 5), if (chat['online'] == 'yes') const Text('ONLINE', style: TextStyle(color: Color(0xFF57D6A3), fontSize: 8, letterSpacing: 0.8, fontWeight: FontWeight.w900))]),
        onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _ChatThreadPage(name: chat['name']!))),
      ))),
    ]));
  }

}

class _ChatThreadPage extends StatefulWidget {
  const _ChatThreadPage({required this.name});
  final String name;
  @override
  State<_ChatThreadPage> createState()=>_ChatThreadPageState();
}
class _ChatThreadPageState extends State<_ChatThreadPage> {
  final _input=TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final List<String> _messages=['Hey! Welcome to NOVA 👋'];
  @override
  void dispose(){_input.dispose();super.dispose();}
  void _send(){
    final value=_input.text.trim();
    if(value.isEmpty)return;
    setState(()=>_messages.add(value));
    _input.clear();
  }
  Future<void> _attachImage() async {
    final image = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 82);
    if (image == null || !mounted) return;
    setState(() => _messages.add('__image__${image.path}'));
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Row(children: [
      Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFF4D9CFF), Color(0xFF9A7BFF)])), child: const CircleAvatar(radius: 17, backgroundColor: Color(0xFF17283E), child: Icon(Icons.person_rounded, size: 18))),
      const SizedBox(width: 10), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(widget.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900)), const Text('NOVA MEMBER  ·  DEMO CHAT', style: TextStyle(fontSize: 8, letterSpacing: 1, color: Colors.white54))])),
    ])),
    body: Column(children: [
      Expanded(child: ListView.builder(padding: const EdgeInsets.fromLTRB(14, 18, 14, 14), itemCount: _messages.length, itemBuilder: (context, index) {
        final message = _messages[index]; final isImage = message.startsWith('__image__'); final outgoing = index.isOdd;
        return Align(alignment: outgoing ? Alignment.centerRight : Alignment.centerLeft, child: Container(
          margin: const EdgeInsets.only(bottom: 10), padding: const EdgeInsets.all(8), constraints: const BoxConstraints(maxWidth: 290),
          decoration: BoxDecoration(color: outgoing ? const Color(0xFF173B62) : const Color(0xFF101827), border: Border.all(color: outgoing ? const Color(0xFF285B8B) : const Color(0xFF1D2A3C)), borderRadius: BorderRadius.only(topLeft: const Radius.circular(18), topRight: const Radius.circular(18), bottomLeft: Radius.circular(outgoing ? 18 : 5), bottomRight: Radius.circular(outgoing ? 5 : 18))),
          child: isImage ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(File(message.substring(9)), width: 230, height: 190, fit: BoxFit.cover)) : Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6), child: Text(message, style: const TextStyle(fontSize: 13, height: 1.35))),
        ));
      })),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.fromLTRB(10, 8, 12, 10), child: Row(children: [
        IconButton(tooltip: 'Attach photo', onPressed: _attachImage, icon: const Icon(Icons.add_photo_alternate_outlined, color: Color(0xFF79B8FF))),
        Expanded(child: TextField(controller: _input, onSubmitted: (_) => _send(), textInputAction: TextInputAction.send, decoration: InputDecoration(hintText: 'Write a message…', filled: true, fillColor: const Color(0xFF101827), border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: const BorderSide(color: Color(0xFF1D2A3C))), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: const BorderSide(color: Color(0xFF1D2A3C))), contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12)))),
        const SizedBox(width: 8), Container(decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFF4D9CFF), Color(0xFF7B6DFF)])), child: IconButton(onPressed: _send, color: Colors.white, icon: const Icon(Icons.arrow_upward_rounded))),
      ]))),
    ]),
  );

}

class _ExplorePage extends StatefulWidget {
  const _ExplorePage({super.key});
  @override
  State<_ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<_ExplorePage> {
  final TextEditingController _search = TextEditingController();
  final SocialDiscoveryService _service = SocialDiscoveryService();
  List<Map<String, dynamic>> _people = [];
  bool _loading = true;
  String? _error;
  final Set<String> _busyIds = {};

  @override
  void initState() {
    super.initState();
    _loadPeople();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadPeople({String query = ''}) async {
    try {
      final people = query.trim().isEmpty
          ? await _service.loadPeople()
          : await _service.searchPeople(query);
      if (!mounted) return;
      setState(() {
        _people = people;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _toggleFollow(Map<String, dynamic> person) async {
    final id = person['id'] as String;
    if (_busyIds.contains(id)) return;
    final wasFollowing = person['is_following'] == true;
    setState(() => _busyIds.add(id));
    try {
      await _service.setFollowing(id, !wasFollowing);
      if (!mounted) return;
      setState(() {
        final index = _people.indexWhere((item) => item['id'] == id);
        if (index >= 0) {
          _people[index]['is_following'] = !wasFollowing;
          final count = (_people[index]['follower_count'] as int?) ?? 0;
          _people[index]['follower_count'] = count + (wasFollowing ? -1 : 1);
        }
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Follow update failed: $error')),
      );
    } finally {
      if (mounted) setState(() => _busyIds.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final people = _people.where((person) {
      final username = (person['username'] ?? '').toString().toLowerCase();
      final name = (person['display_name'] ?? '').toString().toLowerCase();
      final bio = (person['bio'] ?? '').toString().toLowerCase();
      return query.isEmpty || username.contains(query) || name.contains(query) || bio.contains(query);
    }).toList();

    return RefreshIndicator(
      onRefresh: _loadPeople,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
        children: [
          const Text('Explore', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          const Text('Discover real NOVA members and creators.',
              style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 18),
          TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            onSubmitted: (value) => _loadPeople(query: value),
            decoration: InputDecoration(
              hintText: 'Search username, name or bio…',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _search.clear();
                        _loadPeople();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: Colors.white.withOpacity(.045),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide(color: Colors.white.withOpacity(.08)),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const NovaSectionHeading(title: 'People to discover', subtitle: 'Find your next creative connection.'),
          const SizedBox(height: 10),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 70),
              child: Column(children: const [NovaSkeleton(height: 82), SizedBox(height: 12), NovaSkeleton(height: 82), SizedBox(height: 12), NovaSkeleton(height: 82)]),
            )
          else if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 42),
              child: Column(
                children: [
                  const Icon(Icons.cloud_off_rounded, size: 42, color: Colors.white54),
                  const SizedBox(height: 10),
                  const Text('Could not load creators.'),
                  const SizedBox(height: 6),
                  Text(_error!, textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white54, fontSize: 11)),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _loadPeople,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Try again'),
                  ),
                ],
              ),
            )
          else if (people.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 60),
              child: NovaEmptyState(
                icon: Icons.groups_2_rounded,
                title: query.isEmpty ? 'No other NOVA members yet' : 'No matching creators',
                message: 'New members will appear here when they create a profile.',
              ),
            )
          else
            ...people.map((person) {
              final id = person['id'] as String;
              final username = (person['username'] ?? 'nova_creator').toString();
              final name = (person['display_name'] ?? username).toString();
              final bio = (person['bio'] ?? '').toString();
              final avatar = person['avatar_url']?.toString();
              final following = person['is_following'] == true;
              final busy = _busyIds.contains(id);
              final followers = (person['follower_count'] as int?) ?? 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: NovaGlassCard(
                padding: const EdgeInsets.all(13),
                radius: 20,
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 25,
                      backgroundColor: const Color(0xFF49327D),
                      backgroundImage: avatar == null || avatar.isEmpty
                          ? null
                          : NetworkImage(avatar),
                      child: avatar == null || avatar.isEmpty
                          ? Text(name.isEmpty ? 'N' : name[0].toUpperCase(),
                              style: const TextStyle(fontWeight: FontWeight.bold))
                          : null,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => _CreatorProfilePage(
                                userId: id,
                                onBlocked: () => setState(() => _people.removeWhere((item) => item['id'] == id)),
                              ),
                            )),
                            child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          ),
                          Text('@$username', maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: Colors.white60)),
                          if (bio.isNotEmpty) ...[
                            const SizedBox(height: 3),
                            Text(bio, maxLines: 2, overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 11, color: Colors.white54)),
                          ],
                          const SizedBox(height: 4),
                          Text('$followers followers',
                              style: const TextStyle(fontSize: 10, color: Color(0xFF79B8FF))),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 35,
                      child: OutlinedButton(
                        onPressed: busy ? null : () => _toggleFollow(person),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          backgroundColor: following ? const Color(0xFF29243A) : NovaColors.violet,
                          foregroundColor: Colors.white,
                          side: BorderSide(
                            color: following ? const Color(0xFF51436E) : Colors.transparent,
                          ), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                        ),
                        child: busy
                            ? const SizedBox(width: 14, height: 14,
                                child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(following ? 'Following' : 'Follow',
                                style: const TextStyle(fontSize: 11)),
                      ),
                    ),
                  ],
                ),
                ),
              );
            }),
        ],
      ),
    );
  }
}


class _CreatorProfilePage extends StatefulWidget {
  const _CreatorProfilePage({required this.userId, required this.onBlocked});
  final String userId;
  final VoidCallback onBlocked;
  @override
  State<_CreatorProfilePage> createState() => _CreatorProfilePageState();
}

class _CreatorProfilePageState extends State<_CreatorProfilePage> {
  final SocialDiscoveryService _service = SocialDiscoveryService();
  Map<String, dynamic>? _data;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await _service.loadPublicProfile(widget.userId);
      if (!mounted) return;
      setState(() { _data = data; _loading = false; _error = null; });
    } catch (error) {
      if (!mounted) return;
      setState(() { _loading = false; _error = error.toString(); });
    }
  }

  Future<void> _toggleFollow() async {
    if (_data == null || _busy) return;
    final wasFollowing = _data!['is_following'] == true;
    setState(() => _busy = true);
    try {
      await _service.setFollowing(widget.userId, !wasFollowing);
      if (!mounted) return;
      setState(() {
        _data!['is_following'] = !wasFollowing;
        _data!['followers'] = ((_data!['followers'] as num?)?.toInt() ?? 0) + (wasFollowing ? -1 : 1);
      });
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Follow update failed: $error')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _blockCreator() async {
    final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
      title: const Text('Block this account?'),
      content: const Text('Blocking is not connected to the backend yet. No account data will be changed.'),
      actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Continue'))],
    ));
    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Block feature is not active yet.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return Scaffold(appBar: AppBar(title: const Text('Creator profile')), body: const Center(child: CircularProgressIndicator()));
    if (_error != null || _data == null) return Scaffold(
      appBar: AppBar(title: const Text('Creator profile')),
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.cloud_off_rounded, size: 42), const SizedBox(height: 10),
        const Text('Could not load this profile.'), const SizedBox(height: 8),
        Text(_error ?? 'Unknown error', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        const SizedBox(height: 12), FilledButton.icon(onPressed: _load, icon: const Icon(Icons.refresh), label: const Text('Retry')),
      ]))),
    );

    final profile = _data!['profile'] as Map<String, dynamic>;
    final posts = List<Map<String, dynamic>>.from(_data!['posts'] as List);
    final name = (profile['display_name'] ?? profile['username'] ?? 'NOVA Creator').toString();
    final handle = '@${profile['username'] ?? 'nova_creator'}';
    final avatar = profile['avatar_url']?.toString();
    final following = _data!['is_following'] == true;
    return Scaffold(
      appBar: AppBar(title: const Text('Creator profile')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const SizedBox(height: 10),
          Center(child: CircleAvatar(radius: 48, backgroundColor: const Color(0xFF49327D),
            backgroundImage: avatar == null || avatar.isEmpty ? null : NetworkImage(avatar),
            child: avatar == null || avatar.isEmpty ? Text(name.isEmpty ? 'N' : name[0].toUpperCase(), style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold)) : null)),
          const SizedBox(height: 14),
          Center(child: Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
          const SizedBox(height: 4),
          Center(child: Text(handle, style: const TextStyle(color: Colors.white60))),
          const SizedBox(height: 12),
          Center(child: Text((profile['bio'] ?? '').toString(), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70))),
          const SizedBox(height: 22),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _ProfileStat(value: posts.length.toString(), label: 'POSTS'),
            _ProfileStat(value: (_data!['followers'] ?? 0).toString(), label: 'FOLLOWERS'),
            _ProfileStat(value: (_data!['following'] ?? 0).toString(), label: 'FOLLOWING'),
          ]),
          const SizedBox(height: 20),
          FilledButton.icon(onPressed: _busy ? null : _toggleFollow,
            icon: _busy ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(following ? Icons.check_rounded : Icons.person_add_alt_1_rounded),
            label: Text(following ? 'Following' : 'Follow')),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: _blockCreator, icon: const Icon(Icons.block_rounded, size: 17), label: const Text('Block')),
          const SizedBox(height: 24),
          const Text('Posts', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          if (posts.isEmpty) const Padding(
            padding: EdgeInsets.symmetric(vertical: 28),
            child: NovaEmptyState(
              icon: Icons.photo_library_rounded,
              title: 'No posts yet',
              message: 'This creator has not shared anything yet.',
              compact: true,
            ),
          )
          else ...posts.map((post) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _CloudPostCard(
              key: ValueKey('creator-post-${post['id']}'),
              post: post,
              service: SocialPostService(),
              onRefresh: _load,
            ),
          )),
        ]),
      ),
    );
  }
}

class _CreatePostPage extends StatefulWidget {
  const _CreatePostPage({required this.onPublish});
  final void Function(String caption, String? imagePath) onPublish;

  @override
  State<_CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<_CreatePostPage> {
  final TextEditingController _captionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  XFile? _selectedImage;
  bool _pickingImage = false;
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

  Future<void> _captureSnap() async {
    setState(() => _pickingImage = true);
    try {
      final image = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85, maxWidth: 2000);
      if (image != null && mounted) setState(() => _selectedImage = image);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Camera could not open: $error')));
    } finally { if (mounted) setState(() => _pickingImage = false); }
  }

  @override
  Widget build(BuildContext context) {
    final hasText = _captionController.text.trim().isNotEmpty;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 34),
      children: [
        const NovaSectionHeading(title: 'Creator hub', subtitle: 'Make something worth remembering.'),
        const SizedBox(height: 20),
        NovaGlassCard(
          padding: const EdgeInsets.all(20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              height: 150, width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF35166A), Color(0xFF15172F), Color(0xFF07516A)]),
              ),
              child: Stack(children: [
                Positioned(right: 16, top: 10, child: Icon(Icons.auto_awesome_rounded, size: 90, color: Colors.white.withOpacity(.10))),
                const Positioned(left: 18, bottom: 18, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('NOVA / CREATE', style: TextStyle(color: NovaColors.cyanBright, fontSize: 9, letterSpacing: 2, fontWeight: FontWeight.w900)),
                  SizedBox(height: 7),
                  Text('Your next big\nmoment starts here.', style: TextStyle(color: Colors.white, fontSize: 22, height: 1.1, fontWeight: FontWeight.w900)),
                ])),
              ]),
            ),
            const SizedBox(height: 18),
            const Text('Choose your medium', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _CreateChoice(icon: Icons.photo_library_rounded, title: 'Gallery', subtitle: 'Upload a moment', colors: const [NovaColors.violet, NovaColors.purple], onTap: _pickingImage ? null : _chooseImage)),
              const SizedBox(width: 10),
              Expanded(child: _CreateChoice(icon: Icons.camera_alt_rounded, title: 'Snap', subtitle: 'Capture now', colors: const [NovaColors.cyan, NovaColors.cyanBright], onTap: _pickingImage ? null : _captureSnap)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _CreateChoice(icon: Icons.wifi_tethering_rounded, title: 'Live stream', subtitle: 'Coming soon', colors: const [NovaColors.pink, NovaColors.violet], onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Live streaming is not enabled yet.'))))),
              const SizedBox(width: 10),
              Expanded(child: _CreateChoice(icon: Icons.graphic_eq_rounded, title: 'Audio drop', subtitle: 'Coming soon', colors: const [NovaColors.cyan, NovaColors.violet], onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Audio drops are not enabled yet.'))))),
            ]),
          ]),
        ),
        const SizedBox(height: 16),
        NovaGlassCard(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Compose your post', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            TextField(
              controller: _captionController, minLines: 3, maxLines: 7, maxLength: 500,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(hintText: 'What are you bringing into the universe?', border: InputBorder.none),
            ),
            if (_selectedImage != null) ...[
              ClipRRect(borderRadius: BorderRadius.circular(18), child: Image.file(File(_selectedImage!.path), height: 210, width: double.infinity, fit: BoxFit.cover)),
              Align(alignment: Alignment.centerRight, child: TextButton.icon(onPressed: () => setState(() => _selectedImage = null), icon: const Icon(Icons.close_rounded), label: const Text('Remove media'))),
            ],
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.shield_outlined, size: 15, color: NovaColors.cyanBright),
              const SizedBox(width: 7),
              const Expanded(child: Text('Your post is published through your connected NOVA account.', style: TextStyle(fontSize: 10, color: NovaColors.muted))),
              if (_pickingImage) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            ]),
            const SizedBox(height: 14),
            SizedBox(width: double.infinity, child: NovaGradientButton(label: 'Publish to NOVA', icon: Icons.arrow_upward_rounded, onPressed: hasText ? () => widget.onPublish(_captionController.text.trim(), _selectedImage?.path) : null)),
          ]),
        ),
        const SizedBox(height: 14),
        const NovaGlassCard(
          child: Row(children: [
            Icon(Icons.auto_awesome_rounded, color: NovaColors.cyanBright, size: 25),
            SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('NOVA Creator', style: TextStyle(fontWeight: FontWeight.w800)),
              SizedBox(height: 3),
              Text('A home for the people who make the internet interesting.', style: TextStyle(fontSize: 11, color: NovaColors.muted)),
            ])),
            Icon(Icons.arrow_forward_ios_rounded, size: 13, color: NovaColors.muted),
          ]),
        ),
      ],
    );
  }
}

class _CreateChoice extends StatelessWidget {
  const _CreateChoice({required this.icon, required this.title, required this.subtitle, required this.colors, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Color> colors;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(19),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19),
          color: Colors.white.withOpacity(.035),
          border: Border.all(color: colors.first.withOpacity(.35)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(width: 38, height: 38, decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), gradient: LinearGradient(colors: colors), boxShadow: [BoxShadow(color: colors.first.withOpacity(.22), blurRadius: 15)]), child: Icon(icon, color: Colors.white, size: 20)),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(color: NovaColors.muted, fontSize: 10)),
        ]),
      ),
    ),
  );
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
                gradient: const LinearGradient(colors: NovaColors.gradient),
                boxShadow: [BoxShadow(color: NovaColors.violet.withOpacity(.28), blurRadius: 14, spreadRadius: 1)],
                border: Border.all(color: NovaColors.cyan.withOpacity(.45), width: 1),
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
  const _StoryViewerPage({required this.stories, required this.initialIndex, required this.service});
  final List<Map<String, dynamic>> stories;
  final int initialIndex;
  final StoryService service;
  @override
  State<_StoryViewerPage> createState() => _StoryViewerPageState();
}

class _StoryViewerPageState extends State<_StoryViewerPage> {
  late final PageController _controller;
  late int _index;
  int _views = 0;
  bool _loadingViews = false;
  static const _reactions = ['❤️','🔥','😂','😍','👏'];

  Map<String, dynamic> get _current => widget.stories[_index];
  Map<String, dynamic> get _profile => Map<String, dynamic>.from(_current['profile'] as Map? ?? {});
  bool get _isOwner => _current['user_id'] == Supabase.instance.client.auth.currentUser?.id;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: widget.initialIndex);
    _markCurrentSeen();
    _loadViews();
  }

  Future<void> _markCurrentSeen() async {
    try { await widget.service.markSeen(_current['id'].toString()); } catch (_) {}
  }

  Future<void> _loadViews() async {
    if (!_isOwner) { if (mounted) setState(() => _views = 0); return; }
    setState(() => _loadingViews = true);
    try {
      final count = await widget.service.viewCount(_current['id'].toString());
      if (mounted) setState(() { _views = count; _loadingViews = false; });
    } catch (_) {
      if (mounted) setState(() => _loadingViews = false);
    }
  }

  Future<void> _onPageChanged(int value) async {
    setState(() { _index = value; _views = 0; });
    await _markCurrentSeen();
    await _loadViews();
  }

  @override
  void dispose() { _controller.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final profile = _profile;
    final username = (profile['username'] ?? 'nova_creator').toString();
    final avatar = profile['avatar_url']?.toString();
    final caption = (_current['caption'] ?? '').toString();
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.stories.length,
            onPageChanged: _onPageChanged,
            itemBuilder: (context, index) => TweenAnimationBuilder<double>(
              key: ValueKey('story-media-$index'),
              tween: Tween<double>(begin: .94, end: 1),
              duration: const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              builder: (context, scale, child) => Transform.scale(
                scale: scale,
                child: child,
              ),
              child: Center(
                child: widget.stories[index]['media_type'] == 'video'
                  ? _StoryVideoPlayer(url: widget.stories[index]['media_url'].toString())
                  : InteractiveViewer(child: Image.network(
                      widget.stories[index]['media_url'].toString(),
                      fit: BoxFit.contain, width: double.infinity, height: double.infinity,
                      errorBuilder: (_, __, ___) => const Center(child: Text('This story image is no longer available.')),
                    )),
              ),
            ),
          ),
          Positioned(
            top: 12, left: 16, right: 16,
            child: Row(children: List.generate(widget.stories.length, (i) => Expanded(
              child: Container(
                height: 3, margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(color: i <= _index ? Colors.white : Colors.white38, borderRadius: BorderRadius.circular(8)),
              ),
            ))),
          ),
          Positioned(
            top: 25, left: 14, right: 8,
            child: Row(children: [
              CircleAvatar(radius: 17, backgroundImage: avatar == null ? null : NetworkImage(avatar),
                child: avatar == null ? Text(username.isEmpty ? 'N' : username[0].toUpperCase()) : null),
              const SizedBox(width: 9),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('@$username', style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(_isOwner ? 'Your story' : 'NOVA story', style: const TextStyle(fontSize: 10, color: Colors.white70)),
              ])),
              if (_isOwner) Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.visibility_outlined, size: 17, color: Colors.white70),
                const SizedBox(width: 4),
                Text(_loadingViews ? '…' : '$_views', style: const TextStyle(fontSize: 12)),
              ]),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
            ]),
          ),
          if (caption.isNotEmpty)
            Positioned(left: 18, right: 18, bottom: _isOwner ? 86 : 76,
              child: Text(caption, maxLines: 4, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, shadows: [Shadow(color: Colors.black87, blurRadius: 8)]))),
          if (!_isOwner)
            Positioned(
              bottom: 22, left: 16, right: 16,
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: _reactions.map((emoji) => InkWell(
                borderRadius: BorderRadius.circular(28),
                onTap: () async {
                  try {
                    await widget.service.react(_current['id'].toString(), emoji);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Reacted $emoji')));
                  } catch (error) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Reaction failed: $error')));
                  }
                },
                child: Padding(padding: const EdgeInsets.all(8), child: Text(emoji, style: const TextStyle(fontSize: 27))),
              )).toList()),
            ),
          if (_index > 0)
            Positioned(left: 0, top: 80, bottom: 30, width: 70,
              child: GestureDetector(behavior: HitTestBehavior.translucent,
                onTap: () => _controller.previousPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut))),
          if (_index < widget.stories.length - 1)
            Positioned(right: 0, top: 80, bottom: 30, width: 70,
              child: GestureDetector(behavior: HitTestBehavior.translucent,
                onTap: () => _controller.nextPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut))),
        ]),
      ),
    );
  }
}

class _StoryVideoPlayer extends StatefulWidget {
  const _StoryVideoPlayer({required this.url});
  final String url;
  @override
  State<_StoryVideoPlayer> createState() => _StoryVideoPlayerState();
}

class _StoryVideoPlayerState extends State<_StoryVideoPlayer> {
  late final VideoPlayerController _controller;
  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url))
      ..initialize().then((_) { if (mounted) setState(() {}); })
      ..setLooping(true)
      ..play();
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (!_controller.value.isInitialized) return const Center(child: CircularProgressIndicator());
    return GestureDetector(
      onTap: () => setState(() => _controller.value.isPlaying ? _controller.pause() : _controller.play()),
      child: AspectRatio(aspectRatio: _controller.value.aspectRatio, child: VideoPlayer(_controller)),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(color: const Color(0xFF101827), borderRadius: BorderRadius.circular(23), border: Border.all(color: const Color(0xFF1D2A3C)), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.18), blurRadius: 22, offset: const Offset(0, 10))]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.fromLTRB(14, 13, 12, 12), child: Row(children: [
          Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFF4D9CFF), Color(0xFF9A7BFF)])), child: const CircleAvatar(radius: 19, backgroundColor: Color(0xFF14243A), child: Icon(Icons.person_rounded, color: Colors.white, size: 20))),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.username, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 2), const Text('NOVA COMMUNITY  ·  JUST NOW', style: TextStyle(fontSize: 9, letterSpacing: 1, color: Colors.white54, fontWeight: FontWeight.w700)),
          ])),
          IconButton(onPressed: _openPostDetail, icon: const Icon(Icons.more_horiz_rounded, color: Colors.white70)),
        ])),
        GestureDetector(onTap: _openPostDetail, child: Container(
          height: 224, width: double.infinity, margin: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(17), gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF142C49), Color(0xFF17172D), Color(0xFF30234D)])),
          child: widget.imagePath != null && widget.imagePath!.isNotEmpty
            ? ClipRRect(borderRadius: BorderRadius.circular(17), child: Image.file(File(widget.imagePath!), width: double.infinity, height: 224, fit: BoxFit.cover))
            : Stack(children: [
                Positioned(right: -18, top: -28, child: Container(width: 150, height: 150, decoration: BoxDecoration(shape: BoxShape.circle, color: NovaColors.violet.withOpacity(0.13)))),
                Positioned(left: 18, bottom: 15, child: Text('NOVA / ' + widget.tag, style: const TextStyle(fontSize: 10, color: Colors.white54, letterSpacing: 2, fontWeight: FontWeight.w800))),
                Center(child: Text(widget.tag, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, letterSpacing: 4, color: Colors.white))),
              ]),
        )),
        Padding(padding: const EdgeInsets.fromLTRB(9, 7, 9, 0), child: Row(children: [
          AnimatedScale(scale: _liked ? 1.12 : 1, duration: const Duration(milliseconds: 160), curve: Curves.easeOutBack, child: IconButton(tooltip: _liked ? 'Unlike' : 'Like', onPressed: () => setState(() => _liked = !_liked), icon: Icon(_liked ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: _liked ? const Color(0xFFFF648A) : Colors.white))),
          IconButton(tooltip: 'Comments', onPressed: _openComments, icon: const Icon(Icons.mode_comment_outlined)),
          IconButton(tooltip: 'Share', onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sharing will be enabled with the backend.'))), icon: const Icon(Icons.near_me_outlined)),
          const Spacer(),
          IconButton(tooltip: _saved ? 'Remove bookmark' : 'Save post', onPressed: () { setState(() => _saved = !_saved); widget.onSaveChanged?.call(_saved); }, icon: Icon(_saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, color: _saved ? const Color(0xFF79B8FF) : Colors.white)),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text((_liked ? '1' : '0') + ' likes  ·  ' + _comments.length.toString() + ' comments', style: const TextStyle(fontSize: 11, color: Colors.white54, fontWeight: FontWeight.w600)),
          const SizedBox(height: 7), Text(widget.caption, style: const TextStyle(height: 1.45, fontSize: 13)),
        ])),
      ]),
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
        ListTile(contentPadding: EdgeInsets.zero, leading: const CircleAvatar(backgroundColor: Color(0xFF49327D), child: Icon(Icons.person)), title: Text(widget.username, style: const TextStyle(fontWeight: FontWeight.bold)), subtitle: const Text('NOVA SOCIAL')),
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
  final ReelService _service = ReelService();
  final PageController _pages = PageController();
  final ImagePicker _picker = ImagePicker();
  final List<Map<String, dynamic>> _reels = [];
  VideoPlayerController? _video;
  int _index = 0;
  bool _loading = true;
  bool _uploading = false;
  bool _muted = false;
  bool _showPlaybackHint = false;
  int _hintToken = 0;
  String? _error;
  @override
  void initState() { super.initState(); _loadReels(); }
  @override
  void dispose() { _pages.dispose(); _video?.dispose(); super.dispose(); }

  Future<void> _loadReels() async {
    try {
      final rows = await _service.loadReels();
      if (!mounted) return;
      setState(() { _reels..clear()..addAll(rows); _loading = false; _error = null; _index = 0; });
      if (_reels.isNotEmpty) await _loadVideo(0);
    } catch (error) {
      if (mounted) setState(() { _loading = false; _error = error.toString(); });
    }
  }

  Future<void> _loadVideo(int index) async {
    if (index < 0 || index >= _reels.length) return;
    final url = _reels[index]['media_url']?.toString();
    if (url == null || url.isEmpty) return;
    final old = _video; _video = null; await old?.dispose();
    if (!mounted) return;
    final next = VideoPlayerController.networkUrl(Uri.parse(url));
    try {
      await next.initialize();
      if (!mounted) { await next.dispose(); return; }
      next.setLooping(true); await next.setVolume(_muted ? 0 : 1); await next.play();
      setState(() => _video = next);
    } catch (error) {
      await next.dispose();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Reel playback failed: $error')));
    }
  }

  Future<void> _addReel() async {
    try {
      final picked = await _picker.pickVideo(source: ImageSource.gallery, maxDuration: const Duration(minutes: 3));
      if (picked == null || !mounted) return;
      if (picked.path.split('.').last.toLowerCase() != 'mp4') {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please choose an MP4 video for Reels.')));
        return;
      }
      final caption = TextEditingController();
      final publish = await showDialog<bool>(context: context, builder: (dialog) => AlertDialog(
        title: const Text('Publish Reel'),
        content: TextField(controller: caption, maxLength: 2200, maxLines: 3, decoration: const InputDecoration(hintText: 'Write a caption…')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialog, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialog, true), child: const Text('Share Reel')),
        ],
      ));
      if (publish != true || !mounted) { caption.dispose(); return; }
      setState(() => _uploading = true);
      await _service.createReel(File(picked.path), caption.text.trim());
      caption.dispose(); await _loadReels();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Your Reel is live on NOVA.')));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Reel upload failed: $error')));
    } finally { if (mounted) setState(() => _uploading = false); }
  }

  Future<void> _toggleLike(Map<String, dynamic> reel) async {
    final liked = reel['liked_by_me'] == true;
    try {
      await _service.toggleLike(reel['id'].toString(), liked);
      if (!mounted) return;
      setState(() { reel['liked_by_me'] = !liked; reel['like_count'] = ((reel['like_count'] as int?) ?? 0) + (liked ? -1 : 1); });
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Like failed: $error')));
    }
  }

  Future<void> _comment(Map<String, dynamic> reel) async {
    final controller = TextEditingController();
    final body = await showDialog<String>(context: context, builder: (dialog) => AlertDialog(
      title: const Text('Comment on Reel'),
      content: TextField(controller: controller, autofocus: true, maxLength: 2000, maxLines: 3, decoration: const InputDecoration(hintText: 'Write a comment…')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(dialog, controller.text.trim()), child: const Text('Post')),
      ],
    ));
    controller.dispose();
    if (body == null || body.trim().isEmpty) return;
    try {
      await _service.addComment(reel['id'].toString(), body);
      if (mounted) setState(() => reel['comment_count'] = ((reel['comment_count'] as int?) ?? 0) + 1);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Comment failed: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Padding(padding: EdgeInsets.all(18), child: Column(children: [NovaSkeleton(height: 190), SizedBox(height: 14), NovaSkeleton(height: 190)]));
    if (_error != null) return Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [
      const Icon(Icons.cloud_off_rounded, size: 44, color: Colors.white54), const SizedBox(height: 10),
      const Text('Reels could not load'), const SizedBox(height: 6),
      Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      const SizedBox(height: 12), FilledButton.icon(onPressed: _loadReels, icon: const Icon(Icons.refresh), label: const Text('Retry')),
    ])));
    return Scaffold(backgroundColor: Colors.black, body: Stack(children: [
      if (_reels.isEmpty)
        Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.video_library_outlined, size: 62, color: Colors.white54), const SizedBox(height: 12),
          const Text('No Reels yet', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6), const Text('Be the first to share a video with NOVA.', style: TextStyle(color: Colors.white60)),
          const SizedBox(height: 18), FilledButton.icon(onPressed: _uploading ? null : _addReel, icon: const Icon(Icons.add), label: const Text('Publish first Reel')),
        ]))
      else
        PageView.builder(
          controller: _pages, scrollDirection: Axis.vertical, itemCount: _reels.length,
          onPageChanged: (index) { _hintToken++; setState(() { _index = index; _showPlaybackHint = false; }); _loadVideo(index); },
          itemBuilder: (context, index) {
            final reel = _reels[index];
            final author = Map<String, dynamic>.from(reel['profiles'] as Map? ?? {});
            final username = (author['username'] ?? 'nova_creator').toString();
            final caption = (reel['caption'] ?? '').toString();
            final video = index == _index ? _video : null;
            return Stack(fit: StackFit.expand, children: [
              if (video != null && video.value.isInitialized)
                GestureDetector(
                  onTap: () async {
                    if (video.value.isPlaying) { await video.pause(); } else { await video.play(); }
                    final token = ++_hintToken;
                    if (mounted) setState(() => _showPlaybackHint = true);
                    await Future.delayed(const Duration(milliseconds: 720));
                    if (mounted && token == _hintToken) setState(() => _showPlaybackHint = false);
                  },
                  child: FittedBox(fit: BoxFit.cover, child: SizedBox(width: video.value.size.width, height: video.value.size.height, child: VideoPlayer(video))),
                )
              else const ColoredBox(color: Color(0xFF080B12), child: Center(child: Icon(Icons.play_circle_outline, size: 58, color: Colors.white38))),
              const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x77000000), Colors.transparent, Color(0xDD000000)], stops: [0, .42, 1]))),
              if (_showPlaybackHint) Center(child: IgnorePointer(child: TweenAnimationBuilder<double>(tween: Tween(begin: .55, end: 1), duration: const Duration(milliseconds: 260), builder: (_, scale, child) => Transform.scale(scale: scale, child: child), child: Container(width: 74, height: 74, decoration: BoxDecoration(color: Colors.black.withOpacity(.42), shape: BoxShape.circle, border: Border.all(color: Colors.white24)), child: Icon(video?.value.isPlaying == true ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 42, color: Colors.white))))),
              Positioned(left: 16, right: 82, bottom: 34, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: NovaColors.gradient)), child: CircleAvatar(radius: 17, backgroundImage: author['avatar_url'] == null ? null : NetworkImage(author['avatar_url'].toString()), child: author['avatar_url'] == null ? const Icon(Icons.person, size: 17) : null)),
                  const SizedBox(width: 9), Text('@$username', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 14)),
                ]),
                if (caption.isNotEmpty) ...[const SizedBox(height: 10), Text(caption, maxLines: 4, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, height: 1.3))],
              ])),
              Positioned(right: 12, bottom: 42, child: Column(children: [
                AnimatedScale(scale: reel['liked_by_me'] == true ? 1.16 : 1, duration: const Duration(milliseconds: 180), curve: Curves.easeOutBack, child: IconButton(onPressed: () => _toggleLike(reel), icon: Icon(reel['liked_by_me'] == true ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: reel['liked_by_me'] == true ? NovaColors.pink : Colors.white, size: 32))),
                Text((reel['like_count'] ?? 0).toString(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                IconButton(onPressed: () => _comment(reel), icon: const Icon(Icons.mode_comment_outlined, color: Colors.white, size: 29)),
                Text((reel['comment_count'] ?? 0).toString(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              ])),
              if (video != null && video.value.isInitialized)
                Positioned(left: 0, right: 0, bottom: 0, child: VideoProgressIndicator(video, allowScrubbing: true, colors: const VideoProgressColors(playedColor: NovaColors.cyanBright, bufferedColor: Colors.white30, backgroundColor: Colors.white12))),
            ]);
          },
        ),
      Positioned(top: 12, left: 16, right: 12, child: SafeArea(bottom: false, child: Row(children: [
        const Text('NOVA REELS', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, letterSpacing: 1.8)), const Spacer(),
        if (_reels.isNotEmpty) IconButton(tooltip: _muted ? 'Unmute' : 'Mute', onPressed: () async { setState(() => _muted = !_muted); await _video?.setVolume(_muted ? 0 : 1); }, icon: Icon(_muted ? Icons.volume_off_rounded : Icons.volume_up_rounded, color: Colors.white)),
        if (_uploading) const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
        else IconButton(onPressed: _addReel, icon: const Icon(Icons.add_circle_outline_rounded, size: 29)),
      ]))),
    ]));
  }
}

class _ProfilePage extends StatefulWidget {
  const _ProfilePage({required this.posts});
  final List<Map<String, String>> posts;
  @override
  State<_ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<_ProfilePage> {
  String _name = 'NOVA Creator';
  String _username = '@nova_user';
  String _bio = 'Welcome to my NOVA SOCIAL profile ✨';
  String? _avatarPath;
  String? _avatarUrl;
  bool _profileLoading = true;
  double _profileScrollOffset = 0;
  final UserProfileService _profileService = UserProfileService();
  final SocialPostService _insightsService = SocialPostService();
  Map<String, dynamic>? _creatorInsights;
  List<Map<String, String>> _myPosts = [];
  bool _myPostsLoading = true;
  bool _insightsLoading = true;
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
    _loadCreatorInsights();
    _loadMyPosts();
  }

  Future<void> _loadCloudProfile() async {
    try {
      final data = await _profileService.loadOrCreate();
      if (!mounted) return;
      setState(() {
        _name = (data['display_name'] as String?)?.isNotEmpty == true ? data['display_name'] as String : _name;
        final handle = (data['username'] as String?) ?? _username.replaceFirst('@', '');
        _username = handle.startsWith('@') ? handle : '@$handle';
        _bio = (data['bio'] as String?) ?? _bio;
        _avatarUrl = data['avatar_url'] as String?;
        _profileLoading = false;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _profileLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Profile sync failed: $error')));
      }
    }
  }

  Future<void> _loadCreatorInsights() async {
    try {
      final data = await _insightsService.loadCreatorInsights();
      if (!mounted) return;
      setState(() {
        _creatorInsights = data;
        _insightsLoading = false;
        _followers = (data['followers'] as num?)?.toInt() ?? 0;
        _following = (data['following'] as num?)?.toInt() ?? 0;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _insightsLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Creator insights could not load: $error')),
      );
    }
  }


  Future<void> _loadMyPosts() async {
    try {
      final rows = await _insightsService.loadMyPosts();
      if (!mounted) return;
      setState(() {
        _myPosts = rows.map((post) => <String, String>{
          'caption': post['caption']?.toString() ?? '',
          'imagePath': '',
          'mediaUrl': post['media_url']?.toString() ?? '',
        }).toList();
        _myPostsLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _myPostsLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Your posts could not load: $error')),
      );
    }
  }

  Future<void> _changePhoto() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 82, maxWidth: 900);
    if (picked == null || !mounted) return;
    setState(() => _avatarPath = picked.path);
    try {
      final url = await _profileService.uploadAvatar(File(picked.path));
      if (mounted) setState(() => _avatarUrl = url);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile photo synced to NOVA.')));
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
        _name = name.text.trim().isEmpty ? 'NOVA Creator' : name.text.trim();
        final handle = username.text.trim().replaceAll(' ', '');
        _username = handle.isEmpty ? '@nova_user' : (handle.startsWith('@') ? handle : '@$handle');
        _bio = bio.text.trim();
      });
      try {
        await _profileService.save(displayName: _name, username: _username, bio: _bio);
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile saved to your NOVA account.')));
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
    final choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Switch account'),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'NOVA Creator'), child: const ListTile(contentPadding: EdgeInsets.zero, leading: CircleAvatar(child: Icon(Icons.person)), title: Text('NOVA Creator'), subtitle: Text('@nova_user'))),
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'NOVA Guest'), child: const ListTile(contentPadding: EdgeInsets.zero, leading: CircleAvatar(child: Icon(Icons.person_outline)), title: Text('NOVA Guest'), subtitle: Text('@nova_guest'))),
          SimpleDialogOption(onPressed: () => Navigator.pop(dialogContext, 'add'), child: const ListTile(contentPadding: EdgeInsets.zero, leading: Icon(Icons.add_circle_outline), title: Text('Add another account'))),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'add') {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Add account will be available after authentication is connected.')));
      return;
    }
    setState(() {
      _name = choice;
      _username = choice == 'NOVA Guest' ? '@nova_guest' : '@nova_user';
      _bio = 'Welcome to my NOVA SOCIAL profile ✨';
      _avatarPath = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Switched to $choice (local preview).')));
  }

  Future<void> _confirmLogout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will be signed out of your NOVA SOCIAL account on this device.'),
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
          const ListTile(title: Text('Account management', style: TextStyle(fontWeight: FontWeight.bold)), subtitle: Text('Manage your NOVA SOCIAL account.')),
          ListTile(leading: const Icon(Icons.switch_account_outlined), title: const Text('Switch account'), subtitle: const Text('Change the active preview profile'), onTap: () { Navigator.pop(sheetContext); _switchAccount(); }),
          ListTile(leading: const Icon(Icons.logout_rounded), title: const Text('Log out'), onTap: () { Navigator.pop(sheetContext); _confirmLogout(); }),
          ListTile(leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent), title: const Text('Delete account', style: TextStyle(color: Colors.redAccent)), subtitle: const Text('Requires secure account verification'), onTap: () { Navigator.pop(sheetContext); _requestDeleteAccount(); }),
          const Divider(color: Color(0xFF39304F)),
          const ListTile(leading: Icon(Icons.info_outline), title: Text('About NOVA SOCIAL'), subtitle: Text('Your space. Your people. Your story.')),
          const Padding(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4), child: Text('Settings are local preview preferences. Notifications, two-factor authentication and data controls will take effect after app services are connected.', style: TextStyle(fontSize: 11, color: Colors.white54))),
        ],
      ))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final avatar = _avatarPath;
    final ImageProvider? avatarImage = avatar != null ? FileImage(File(avatar)) : (_avatarUrl != null && _avatarUrl!.isNotEmpty ? NetworkImage(_avatarUrl!) : null) as ImageProvider?;
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        final nextOffset = notification.metrics.pixels;
        if ((nextOffset - _profileScrollOffset).abs() >= 14) {
          setState(() => _profileScrollOffset = nextOffset);
        }
        return false;
      },
      child: Stack(children: [
        Positioned.fill(child: IgnorePointer(child: Stack(children: [
          Positioned(top: 18, left: -72, child: ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 58, sigmaY: 58), child: Container(width: 190, height: 190, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x668B5CF6))))),
          Positioned(top: 270, right: -88, child: ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 64, sigmaY: 64), child: Container(width: 210, height: 210, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x4406B6D4))))),
          Positioned(bottom: 80, left: 30, child: ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 70, sigmaY: 70), child: Container(width: 150, height: 150, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x338B5CF6))))),
        ]))),
        ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 30), children: [
      Transform.translate(
        offset: Offset(0, -(_profileScrollOffset * .055).clamp(0.0, 16.0)),
        child: ClipRRect(borderRadius: BorderRadius.circular(28), child: BackdropFilter(filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24), child: Container(padding: const EdgeInsets.fromLTRB(18, 20, 18, 18), decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), color: Colors.white.withOpacity(.045), border: Border.all(color: Colors.white.withOpacity(.10)), boxShadow: [BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(.10), blurRadius: 32, spreadRadius: -12)]), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Stack(alignment: Alignment.bottomRight, children: [
            Container(padding: const EdgeInsets.all(3), decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Color(0xFF4D9CFF), Color(0xFF9A7BFF)])), child: CircleAvatar(radius: 42, backgroundColor: const Color(0xFF13243B), backgroundImage: avatarImage, child: avatarImage == null ? const Icon(Icons.person_rounded, size: 44) : null)),
            Material(color: const Color(0xFF4D9CFF), shape: const CircleBorder(), child: InkWell(onTap: _changePhoto, customBorder: const CircleBorder(), child: const Padding(padding: EdgeInsets.all(7), child: Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white)))),
          ]),
          const Spacer(), _ProfileStat(value: _myPosts.length.toString(), label: 'POSTS'), const SizedBox(width: 18), _ProfileStat(value: _followers.toString(), label: 'FOLLOWERS'), const SizedBox(width: 18), _ProfileStat(value: _following.toString(), label: 'FOLLOWING'),
        ]),
        const SizedBox(height: 18),
        Row(children: [Flexible(child: Text(_name, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, letterSpacing: -0.4))), if (_creatorMode) ...[const SizedBox(width: 7), const Icon(Icons.verified_rounded, size: 17, color: Color(0xFF79B8FF))]]),
        const SizedBox(height: 3), Text(_username, style: const TextStyle(color: Color(0xFF91B9E5), fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 10), Text(_bio.isEmpty ? 'No bio yet.' : _bio, style: const TextStyle(height: 1.4, color: Colors.white70)),
        if (_verificationRequested) const Padding(padding: EdgeInsets.only(top: 8), child: Row(children: [Icon(Icons.hourglass_top_rounded, size: 14, color: Colors.amber), SizedBox(width: 5), Text('Verification request preview', style: TextStyle(fontSize: 11, color: Colors.amber))])),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF06B6D4)]),
                boxShadow: [
                  BoxShadow(color: const Color(0xFF8B5CF6).withOpacity(.28), blurRadius: 20, offset: const Offset(0, 7)),
                  BoxShadow(color: const Color(0xFF06B6D4).withOpacity(.16), blurRadius: 18, offset: const Offset(0, 2)),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _editProfile,
                  borderRadius: BorderRadius.circular(14),
                  child: const SizedBox(
                    height: 46,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.edit_rounded, size: 16),
                        SizedBox(width: 8),
                        Text('Edit profile', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .2)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 9), OutlinedButton(onPressed: _openSettings, style: OutlinedButton.styleFrom(minimumSize: const Size(48, 44), side: const BorderSide(color: Color(0xFF49617F))), child: const Icon(Icons.tune_rounded)),
        ]),
      ]))))),
      const SizedBox(height: 18),
      _CreatorInsightsPanel(
        insights: _creatorInsights,
        loading: _insightsLoading,
        onRefresh: _loadCreatorInsights,
      ),
      const SizedBox(height: 24),
      Row(children: [const Expanded(child: Text('Your posts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900))), Text(_myPosts.length.toString() + ' ITEMS', style: const TextStyle(fontSize: 9, letterSpacing: 1.2, color: Colors.white54, fontWeight: FontWeight.w800))]),
      const SizedBox(height: 13),
      if (_myPostsLoading)
        const Padding(padding: EdgeInsets.all(28), child: Center(child: CircularProgressIndicator()))
      else if (_myPosts.isEmpty)
        Container(padding: const EdgeInsets.symmetric(vertical: 38, horizontal: 18), decoration: BoxDecoration(color: const Color(0xFF101827), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF1D2A3C))), child: const Column(children: [
          Icon(Icons.grid_on_rounded, size: 34, color: Color(0xFF79B8FF)), SizedBox(height: 12), Text('Your story starts here', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)), SizedBox(height: 5), Text('Share a moment and it will appear on your profile.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white54, fontSize: 12)),
        ]))
      else
        GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: _myPosts.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 6, mainAxisSpacing: 6), itemBuilder: (context, index) {
          final post = _myPosts[index]; final path = post['imagePath'] ?? ''; final media = post['mediaUrl'] ?? '';
          return ClipRRect(borderRadius: BorderRadius.circular(13), child: path.isNotEmpty && File(path).existsSync() ? Image.file(File(path), fit: BoxFit.cover) : media.isNotEmpty ? Image.network(media, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: NovaColors.panel, child: const Icon(Icons.broken_image_outlined, color: NovaColors.cyanBright))) : Container(color: NovaColors.panel, child: const Icon(Icons.image_outlined, color: NovaColors.cyanBright)));
        }),
      if (_profileLoading) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
      const SizedBox(height: 16), const Text('Your profile details and avatar sync with your NOVA account.', textAlign: TextAlign.center, style: TextStyle(fontSize: 10, color: Colors.white38)),
        ]),
      ]),
    );
  }

}

class _CreatorInsightsPanel extends StatelessWidget {
  const _CreatorInsightsPanel({
    required this.insights,
    required this.loading,
    required this.onRefresh,
  });

  final Map<String, dynamic>? insights;
  final bool loading;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFF101827),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF29334A)),
        ),
        child: const Row(children: [
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          SizedBox(width: 12),
          Text('Loading creator insights…', style: TextStyle(color: Colors.white70)),
        ]),
      );
    }
    if (insights == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF101827),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFF29334A)),
        ),
        child: Row(children: [
          const Expanded(child: Text('Creator insights are unavailable right now.', style: TextStyle(color: Colors.white70))),
          IconButton(onPressed: onRefresh, icon: const Icon(Icons.refresh_rounded)),
        ]),
      );
    }

    final posts = (insights!['posts'] as num?)?.toInt() ?? 0;
    final followers = (insights!['followers'] as num?)?.toInt() ?? 0;
    final likes = (insights!['likes'] as num?)?.toInt() ?? 0;
    final comments = (insights!['comments'] as num?)?.toInt() ?? 0;
    final top = insights!['top_post'] as Map<String, dynamic>?;
    Widget metric(String label, int value, IconData icon, Color color) {
      return Expanded(child: _CreatorMetricCard(label: label, value: value, icon: icon, color: color));
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        color: const Color(0xCC0B0D18),
        border: Border.all(color: Colors.white.withOpacity(.10)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('CREATOR STUDIO', style: TextStyle(fontSize: 9, letterSpacing: 1.7, color: Color(0xFF8EDFFF), fontWeight: FontWeight.w900)),
            SizedBox(height: 4),
            Text('Your performance', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          ])),
          IconButton(tooltip: 'Refresh insights', onPressed: onRefresh, icon: const Icon(Icons.refresh_rounded, color: Colors.white70)),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          metric('Posts', posts, Icons.grid_view_rounded, const Color(0xFF8EDFFF)),
          const SizedBox(width: 8),
          metric('Followers', followers, Icons.people_alt_outlined, const Color(0xFFB69CFF)),
          const SizedBox(width: 8),
          metric('Likes', likes, Icons.favorite_border_rounded, const Color(0xFFFF7DAE)),
          const SizedBox(width: 8),
          metric('Comments', comments, Icons.mode_comment_outlined, const Color(0xFF8EDFFF)),
        ]),
        const SizedBox(height: 13),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(color: Colors.black.withOpacity(.18), borderRadius: BorderRadius.circular(16)),
          child: top == null
              ? const Row(children: [
                  Icon(Icons.auto_awesome_outlined, color: Color(0xFF8EDFFF), size: 19),
                  SizedBox(width: 9),
                  Expanded(child: Text('Publish your first post to see your top performer.', style: TextStyle(fontSize: 11, color: Colors.white70))),
                ])
              : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('TOP PERFORMING POST', style: TextStyle(fontSize: 9, letterSpacing: 1.2, color: Color(0xFF8EDFFF), fontWeight: FontWeight.w900)),
                  const SizedBox(height: 6),
                  Text(
                    (top['caption'] as String).isEmpty ? 'Untitled post' : top['caption'] as String,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${top['likes']} likes  ·  ${top['comments']} comments  ·  ${top['interactions']} interactions',
                    style: const TextStyle(fontSize: 10, color: Colors.white60),
                  ),
                ]),
        ),
        const SizedBox(height: 8),
        const Text('Live totals from your NOVA posts, follows, likes and comments. Reach and impressions are not tracked yet.', style: TextStyle(fontSize: 9, color: Colors.white38, height: 1.35)),
      ]),
    );
  }
}


class _CreatorMetricCard extends StatefulWidget {
  const _CreatorMetricCard({required this.label, required this.value, required this.icon, required this.color});
  final String label;
  final int value;
  final IconData icon;
  final Color color;

  @override
  State<_CreatorMetricCard> createState() => _CreatorMetricCardState();
}

class _CreatorMetricCardState extends State<_CreatorMetricCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) => MouseRegion(
    onEnter: (_) => setState(() => _hovered = true),
    onExit: (_) => setState(() => _hovered = false),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 190),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(0, _hovered ? -4 : 0, 0),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(_hovered ? .075 : .045),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: widget.color.withOpacity(_hovered ? .34 : .15)),
        boxShadow: _hovered ? [BoxShadow(color: widget.color.withOpacity(.12), blurRadius: 18, spreadRadius: -5)] : const [],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(widget.icon, color: widget.color, size: 17),
        const SizedBox(height: 9),
        Text(widget.value.toString(), style: const TextStyle(fontFamily: 'monospace', fontSize: 19, fontWeight: FontWeight.w900, fontFeatures: [FontFeature.tabularFigures()])),
        const SizedBox(height: 2),
        Text(widget.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: Colors.white60)),
      ]),
    ),
  );
}

class NovaEmptyState extends StatefulWidget {
  const NovaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool compact;

  @override
  State<NovaEmptyState> createState() => _NovaEmptyStateState();
}

class _NovaEmptyStateState extends State<NovaEmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.compact ? 104.0 : 132.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: size + 28,
          height: size + 28,
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedBuilder(
                animation: _pulse,
                builder: (context, child) => Transform.scale(
                  scale: .82 + (_pulse.value * .28),
                  child: Opacity(
                    opacity: .20 + (_pulse.value * .22),
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(
                          colors: [
                            Color(0x778B5CF6),
                            Color(0x3306B6D4),
                            Colors.transparent,
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF8B5CF6).withOpacity(.32),
                            blurRadius: 34,
                            spreadRadius: 8,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0x338B5CF6),
                      Color(0x1A8B5CF6),
                      Color(0x0006B6D4),
                    ],
                  ),
                  border: Border.all(
                    color: const Color(0x668B5CF6),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF8B5CF6).withOpacity(.16),
                      blurRadius: 28,
                      spreadRadius: -5,
                    ),
                    BoxShadow(
                      color: const Color(0xFF06B6D4).withOpacity(.10),
                      blurRadius: 34,
                      offset: const Offset(8, 10),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      top: size * .18,
                      child: Container(
                        width: size * .42,
                        height: size * .16,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: Colors.white.withOpacity(.07),
                        ),
                      ),
                    ),
                    ShaderMask(
                      shaderCallback: (bounds) => const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFE9D5FF),
                          Color(0xFF9B7BFF),
                          Color(0xFF67E8F9),
                        ],
                      ).createShader(bounds),
                      child: Icon(
                        widget.icon,
                        size: widget.compact ? 42 : 52,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: widget.compact ? 10 : 14),
        Text(
          widget.title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            letterSpacing: -.25,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 6),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 270),
          child: Text(
            widget.message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ),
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
    NovaAnimatedNumber(value: int.tryParse(value) ?? 0, style: const TextStyle(fontFamily: 'monospace', fontSize: 18, fontWeight: FontWeight.w900, color: Colors.white, fontFeatures: [FontFeature.tabularFigures()])),
    const SizedBox(height: 3),
    Text(label, style: const TextStyle(fontSize: 11, color: Colors.white60)),
  ]);
}


class _CloudPostCard extends StatefulWidget {
  const _CloudPostCard({super.key, required this.post, required this.service, required this.onRefresh});
  final Map<String, dynamic> post;
  final SocialPostService service;
  final Future<void> Function() onRefresh;
  @override
  State<_CloudPostCard> createState() => _CloudPostCardState();
}

class _CloudPostCardState extends State<_CloudPostCard> {
  late final RealtimeChannel _interactionChannel;

  @override
  void initState() {
    super.initState();
    _interactionChannel = widget.service.watchPostInteractions(
      widget.post['id'].toString(),
      _refreshInteractionSummary,
    );
  }

  Future<void> _refreshInteractionSummary() async {
    try {
      final summary = await widget.service.loadInteractionSummary(widget.post['id'].toString());
      if (!mounted) return;
      setState(() {
        _liked = summary['liked_by_me'] == true;
        _likes = (summary['like_count'] as num).toInt();
        _comments = (summary['comment_count'] as num).toInt();
      });
    } catch (_) {
      // Keep the last known counts if a transient Realtime refresh fails.
    }
  }

  @override
  void dispose() {
    _interactionChannel.unsubscribe();
    super.dispose();
  }

  late bool _liked = widget.post['liked_by_me'] == true;
  late int _likes = (widget.post['like_count'] as num?)?.toInt() ?? 0;
  late int _comments = (widget.post['comment_count'] as num?)?.toInt() ?? 0;
  bool _busy = false;

  Future<void> _toggleLike() async {
    if (_busy) return;
    setState(() { _busy = true; });
    try {
      final next = await widget.service.toggleLike(widget.post['id'].toString(), _liked);
      if (!mounted) return;
      setState(() { _liked = next; _likes += next ? 1 : -1; });
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Like failed: $error')));
    } finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _commentsSheet() async {
    final controller = TextEditingController();
    List<Map<String, dynamic>> rows = [];
    var loading = true;
    await showModalBottomSheet<void>(
      context: context, isScrollControlled: true, backgroundColor: const Color(0xFF101827),
      builder: (sheetContext) => StatefulBuilder(builder: (context, update) {
        Future<void> load() async {
          try { final data = await widget.service.loadComments(widget.post['id'].toString()); rows = data; }
          catch (error) { if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Comments failed: $error'))); }
          if (context.mounted) update(() => loading = false);
        }
        if (loading) { WidgetsBinding.instance.addPostFrameCallback((_) => load()); }
        return SafeArea(child: Padding(
          padding: EdgeInsets.only(left: 16, right: 16, top: 18, bottom: MediaQuery.of(context).viewInsets.bottom + 12),
          child: SizedBox(height: MediaQuery.of(context).size.height * .62, child: Column(children: [
            const Text('Comments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            Expanded(child: loading ? const Center(child: CircularProgressIndicator()) : rows.isEmpty
              ? const Center(child: Text('No comments yet. Start the conversation.'))
              : ListView(children: rows.map((row) {
                final profile = row['profiles'] as Map<String, dynamic>? ?? {};
                final name = (profile['display_name'] ?? profile['username'] ?? 'NOVA member').toString();
                final isMine = row['user_id']?.toString() == widget.service.currentUserId;
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(name),
                  subtitle: Text(row['body']?.toString() ?? ''),
                  trailing: isMine ? IconButton(
                    tooltip: 'Delete your comment',
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54, size: 19),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: const Text('Delete comment?'),
                          content: const Text('This comment will be removed.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
                            TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
                          ],
                        ),
                      );
                      if (confirmed != true) return;
                      try {
                        await widget.service.deleteComment(row['id'].toString());
                        final refreshed = await widget.service.loadComments(widget.post['id'].toString());
                        update(() { rows = refreshed; _comments = refreshed.length; });
                      } catch (error) {
                        if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Delete failed: $error')));
                      }
                    },
                  ) : null,
                );
              }).toList())),
            Row(children: [
              Expanded(child: TextField(controller: controller, decoration: const InputDecoration(hintText: 'Write a comment…'))),
              IconButton.filled(onPressed: () async {
                final text = controller.text.trim(); if (text.isEmpty) return;
                try {
                  await widget.service.addComment(widget.post['id'].toString(), text);
                  controller.clear();
                  final data = await widget.service.loadComments(widget.post['id'].toString());
                  update(() { rows = data; loading = false; });
                  if (mounted) setState(() => _comments = data.length);
                } catch (error) {
                  if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Comment failed: $error')));
                }
              }, icon: const Icon(Icons.send_rounded)),
            ]),
          ])),
        ));
      }),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.post['profiles'] as Map<String, dynamic>? ?? {};
    final username = (profile['username'] ?? profile['display_name'] ?? 'NOVA member').toString();
    final caption = widget.post['caption']?.toString() ?? '';
    final mediaUrl = widget.post['media_url']?.toString() ?? '';
    final avatar = profile['avatar_url']?.toString() ?? '';
    return NovaGlassCard(padding: EdgeInsets.zero, radius: 24, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(padding: const EdgeInsets.only(top: 5), child: ListTile(
          leading: Container(padding: const EdgeInsets.all(2), decoration: const BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: NovaColors.gradient)), child: CircleAvatar(backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null, child: avatar.isEmpty ? const Icon(Icons.person) : null)),
          title: Text(username, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          subtitle: const Text('NOVA MEMBER', style: TextStyle(fontSize: 9, letterSpacing: 1, color: Colors.white54)),
          trailing: const Icon(Icons.more_horiz_rounded, color: NovaColors.muted),
        )),
        if (mediaUrl.isNotEmpty)
          ClipRRect(borderRadius: BorderRadius.circular(18), child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Image.network(mediaUrl, width: double.infinity, height: 240, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(height: 180, color: const Color(0xFF17283E), child: const Center(child: Icon(Icons.broken_image_outlined)))),
          )),
        Padding(padding: const EdgeInsets.fromLTRB(8, 5, 8, 0), child: Row(children: [
          IconButton(onPressed: _toggleLike, icon: Icon(_liked ? Icons.favorite_rounded : Icons.favorite_border_rounded, color: _liked ? NovaColors.pink : Colors.white)),
          Text('$_likes', style: const TextStyle(fontSize: 11, color: NovaColors.muted, fontWeight: FontWeight.w700)),
          IconButton(onPressed: _commentsSheet, icon: const Icon(Icons.mode_comment_outlined, color: Colors.white70)),
          Text('$_comments', style: const TextStyle(fontSize: 11, color: Colors.white70)),
          const Spacer(),
          IconButton(onPressed: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Share link is not configured yet.'))), icon: const Icon(Icons.share_outlined, color: NovaColors.cyanBright)),
        ])),
        if (caption.isNotEmpty) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 18), child: Text(caption, style: const TextStyle(height: 1.45, fontSize: 13))),
      ]));
  }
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
