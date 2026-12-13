import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'firebase_options.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'screens/auth_screen.dart';
import 'services/user_profile_service.dart';
import 'services/fcm_service.dart';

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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7650C8), brightness: Brightness.light),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFFF5F5F7), foregroundColor: Color(0xFF1D1D1F)),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF090B12),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8B5CF6), brightness: Brightness.dark),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF090B12), foregroundColor: Colors.white),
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
      appBar: AppBar(
        backgroundColor: const Color(0xFF090B12),
        title: const Text('NOVA SOCIAL',
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.4)),
        actions: [
          IconButton(
            tooltip: widget.isDark ? 'Switch to light theme' : 'Switch to dark theme',
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
          ),
          IconButton(
            tooltip: 'Messages',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _ChatsPage())),
            icon: const Icon(Icons.chat_bubble_outline_rounded),
          ),
          IconButton(
            tooltip: 'Saved posts',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _SavedPostsPage(posts: List<Map<String, String>>.from(_savedPosts)))),
            icon: const Icon(Icons.bookmark_border_rounded),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const _NotificationsPage())),
            icon: const Icon(Icons.notifications_none_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: _buildTab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: List.generate(
          _tabs.length,
          (index) => NavigationDestination(
            icon: Icon(_icons[index]),
            label: _tabs[index],
          ),
        ),
      ),
    );
  }

  Widget _buildTab() {
    if (_tab == 1) return const _ExplorePage();
    if (_tab == 2) return _CreatePostPage(onPublish: (caption, imagePath) {
      setState(() {
        _draftPosts.insert(0, {'caption': caption, 'tag': 'NEW POST', 'imagePath': imagePath ?? ''});
        _tab = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post added to this local preview feed.')),
      );
    });
    if (_tab == 3) return const _ReelsPage();
    if (_tab == 4) return _ProfilePage(posts: _draftPosts);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        ..._draftPosts.map((post) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _PostCard(username: 'you', caption: post['caption']!, tag: post['tag']!, imagePath: post['imagePath'], initiallySaved: _isSaved(post), onSaveChanged: (saved) => _toggleSaved(post, saved)),
        )),
        SizedBox(
          height: 104,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _StoryBubble(label: 'Your story', isAdd: true, onTap: _addStory),
              ..._stories.asMap().entries.map((entry) => _StoryBubble(
                label: 'Your story ${entry.key + 1}',
                onTap: () => _openStory(entry.key),
              )),
              _StoryBubble(label: 'Aarav', onTap: () => _showNotice('Aarav story')),
              _StoryBubble(label: 'Meera', onTap: () => _showNotice('Meera story')),
              _StoryBubble(label: 'Kabir', onTap: () => _showNotice('Kabir story')),
              _StoryBubble(label: 'Ishita', onTap: () => _showNotice('Ishita story')),
              _StoryBubble(label: 'Dev', onTap: () => _showNotice('Dev story')),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _PostCard(
          username: 'nova.community',
          caption: 'Welcome to NOVA SOCIAL. Your space to connect, share and discover.',
          tag: 'WELCOME',
          initiallySaved: _isSaved({'username': 'nova.community', 'caption': 'Welcome to NOVA SOCIAL. Your space to connect, share and discover.', 'tag': 'WELCOME', 'imagePath': ''}),
          onSaveChanged: (saved) => _toggleSaved({'username': 'nova.community', 'caption': 'Welcome to NOVA SOCIAL. Your space to connect, share and discover.', 'tag': 'WELCOME', 'imagePath': ''}, saved),
        ),
        const SizedBox(height: 14),
        _PostCard(
          username: 'nova.creators',
          caption: 'A new community is taking shape. Share your ideas and meet your people.',
          tag: 'COMMUNITY',
          initiallySaved: _isSaved({'username': 'nova.creators', 'caption': 'A new community is taking shape. Share your ideas and meet your people.', 'tag': 'COMMUNITY', 'imagePath': ''}),
          onSaveChanged: (saved) => _toggleSaved({'username': 'nova.creators', 'caption': 'A new community is taking shape. Share your ideas and meet your people.', 'tag': 'COMMUNITY', 'imagePath': ''}, saved),
        ),
      ],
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




class _NotificationsPage extends StatefulWidget {
  const _NotificationsPage({super.key});
  @override
  State<_NotificationsPage> createState() => _NotificationsPageState();
}
class _NotificationsPageState extends State<_NotificationsPage> {
  String _filter = 'All';
  final List<Map<String, dynamic>> _items = [
    {'name':'Meera Kapoor','action':'liked your post.','time':'2 min ago','type':'Likes','icon':Icons.favorite_rounded,'color':Colors.pinkAccent,'read':false},
    {'name':'Aarav Sharma','action':'started following you.','time':'18 min ago','type':'Follows','icon':Icons.person_add_alt_1_rounded,'color':Color(0xFF9B72F2),'read':false},
    {'name':'Kabir Singh','action':'commented: “This is awesome!”','time':'1 hour ago','type':'Comments','icon':Icons.chat_bubble_rounded,'color':Color(0xFF55A7E8),'read':false},
    {'name':'Ishita Verma','action':'mentioned you in a comment.','time':'3 hours ago','type':'Comments','icon':Icons.alternate_email_rounded,'color':Color(0xFFEFAD55),'read':true},
    {'name':'Dev Malhotra','action':'liked your reel.','time':'Yesterday','type':'Likes','icon':Icons.play_circle_fill_rounded,'color':Colors.pinkAccent,'read':true},
  ];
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
    return Scaffold(
      appBar: AppBar(title: const Text('Messages', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.all(14), children: [
        TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText:'Search people or conversations',
            prefixIcon:const Icon(Icons.search),
            suffixIcon: _search.text.isEmpty ? null : IconButton(onPressed: () { _search.clear(); setState(() {}); }, icon: const Icon(Icons.close)),
            filled:true, fillColor:Theme.of(context).colorScheme.surfaceContainerHighest,
            border:OutlineInputBorder(borderRadius:BorderRadius.circular(15),borderSide:BorderSide.none),
          ),
        ),
        const SizedBox(height:18),
        const Text('CHATS',style:TextStyle(fontSize:12,letterSpacing:1.5,color:Colors.white54,fontWeight:FontWeight.bold)),
        const SizedBox(height:8),
        if (filtered.isEmpty) const Padding(padding: EdgeInsets.all(28), child: Center(child: Text('No conversations found.'))),
        ...filtered.map((chat) => ListTile(
          contentPadding:const EdgeInsets.symmetric(vertical:6,horizontal:4),
          leading: Stack(children: [
            CircleAvatar(radius:25,backgroundColor:const Color(0xFF49327D),child:Text(chat['name']![0],style:const TextStyle(fontWeight:FontWeight.bold))),
            if (chat['online'] == 'yes') Positioned(right:0,bottom:0,child:Container(width:12,height:12,decoration:BoxDecoration(color:Colors.greenAccent,border:Border.all(color:Theme.of(context).scaffoldBackgroundColor,width:2),shape:BoxShape.circle))),
          ]),
          title:Text(chat['name']!,style:const TextStyle(fontWeight:FontWeight.bold)),
          subtitle:Text(chat['message']!,maxLines:1,overflow:TextOverflow.ellipsis),
          trailing:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
            Text(chat['time']!,style:const TextStyle(color:Colors.white54,fontSize:11)),
            const SizedBox(height:4),
            if (chat['online'] == 'yes') const Text('Online',style:TextStyle(color:Colors.greenAccent,fontSize:10)),
          ]),
          onTap:()=>Navigator.of(context).push(MaterialPageRoute(builder:(_)=>_ChatThreadPage(name:chat['name']!))),
        )),
      ]),
    );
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
  Widget build(BuildContext context)=>Scaffold(
    appBar:AppBar(title:Row(children:[
      const CircleAvatar(radius:17,backgroundColor:Color(0xFF49327D),child:Icon(Icons.person,size:18)),
      const SizedBox(width:10),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(widget.name,style:const TextStyle(fontSize:16,fontWeight:FontWeight.bold)),
        const Text('NOVA member • Demo chat',style:TextStyle(fontSize:11,color:Colors.white54)),
      ])),
    ])),
    body:Column(children:[
      Expanded(child:ListView.builder(padding:const EdgeInsets.all(16),itemCount:_messages.length,itemBuilder:(context,index) {
        final message = _messages[index];
        final isImage = message.startsWith('__image__');
        final outgoing = index.isOdd;
        return Align(
          alignment:outgoing?Alignment.centerRight:Alignment.centerLeft,
          child:Container(
            margin:const EdgeInsets.only(bottom:10),
            padding:const EdgeInsets.all(8),
            constraints:const BoxConstraints(maxWidth:290),
            decoration:BoxDecoration(color:outgoing?const Color(0xFF6845B5):Theme.of(context).colorScheme.surfaceContainerHighest,borderRadius:BorderRadius.circular(17)),
            child:isImage
              ? ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.file(File(message.substring(9)),width:230,height:190,fit:BoxFit.cover))
              : Padding(padding:const EdgeInsets.symmetric(horizontal:7,vertical:5),child:Text(message)),
          ),
        );
      })),
      SafeArea(top:false,child:Padding(
        padding:const EdgeInsets.fromLTRB(8,8,12,10),
        child:Row(children:[
          IconButton(tooltip:'Attach photo',onPressed:_attachImage,icon:const Icon(Icons.image_outlined)),
          Expanded(child:TextField(controller:_input,onSubmitted:(_)=>_send(),textInputAction:TextInputAction.send,decoration:InputDecoration(hintText:'Message…',filled:true,fillColor:Theme.of(context).colorScheme.surfaceContainerHighest,border:OutlineInputBorder(borderRadius:BorderRadius.circular(24),borderSide:BorderSide.none),contentPadding:const EdgeInsets.symmetric(horizontal:18,vertical:12)))),
          const SizedBox(width:8),
          IconButton.filled(onPressed:_send,icon:const Icon(Icons.send_rounded)),
        ]),
      )),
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
  String _category = 'For you';
  final Set<String> _following = {};
  final Set<String> _blocked = {};
  static const List<Map<String, String>> _creators = [
    {'name': 'Aarav Sharma', 'handle': '@aarav', 'bio': 'Gaming • Creator • Good vibes'},
    {'name': 'Meera Kapoor', 'handle': '@meera.k', 'bio': 'Photography & everyday stories'},
    {'name': 'Kabir Singh', 'handle': '@kabir.play', 'bio': 'Esports player | Streamer'},
    {'name': 'Ishita Verma', 'handle': '@ishita.v', 'bio': 'Art, design and lifestyle'},
  ];
  static const List<Map<String, String>> _items = [
    {'title': 'Creative studio', 'creator': '@nova.creators', 'category': 'Art', 'tag': 'CREATE', 'colors': 'purple'},
    {'title': 'Street moments', 'creator': '@urban.frames', 'category': 'Photography', 'tag': 'FRAME', 'colors': 'pink'},
    {'title': 'Gaming zone', 'creator': '@nova.esports', 'category': 'Gaming', 'tag': 'PLAY', 'colors': 'blue'},
    {'title': 'Daily inspiration', 'creator': '@mindful.days', 'category': 'Lifestyle', 'tag': 'INSPIRE', 'colors': 'orange'},
    {'title': 'Music corner', 'creator': '@soundwave', 'category': 'Music', 'tag': 'SOUND', 'colors': 'purple'},
    {'title': 'Design lab', 'creator': '@pixel.lab', 'category': 'Art', 'tag': 'DESIGN', 'colors': 'blue'},
  ];
  @override
  void dispose() { _search.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final matchingCreators = _creators.where((creator) => !_blocked.contains(creator['handle']) && (query.isEmpty || creator.values.any((value) => value.toLowerCase().contains(query)))).toList();
    final hashtags = ['#novasocial', '#gaming', '#photography', '#art', '#music', '#esports', '#creatorlife'];
    final matchingHashtags = hashtags.where((tag) => query.isEmpty || tag.contains(query.startsWith('#') ? query : '#$query')).toList();
    final filtered = _items.where((item) {
      final matchesCategory = _category == 'For you' || item['category'] == _category;
      final matchesQuery = query.isEmpty || item.values.any((value) => value.toLowerCase().contains(query)) || hashtags.any((tag) => tag.contains(query.startsWith('#') ? query : '#$query')) && item['category']!.toLowerCase().contains(query.replaceFirst('#', ''));
      return matchesCategory && matchesQuery;
    }).toList();
    return CustomScrollView(slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
        sliver: SliverToBoxAdapter(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Explore', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            const Text('Discover creators, communities and fresh ideas.', style: TextStyle(color: Colors.white60)),
            const SizedBox(height: 18),
            TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search creators, topics…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _search.text.isEmpty ? null : IconButton(
                  onPressed: () { _search.clear(); setState(() {}); },
                  icon: const Icon(Icons.close_rounded),
                ),
                filled: true, fillColor: const Color(0xFF151827),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(height: 42, child: ListView(
              scrollDirection: Axis.horizontal,
              children: ['For you', 'Art', 'Photography', 'Gaming', 'Lifestyle', 'Music'].map((category) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(category), selected: _category == category,
                  onSelected: (_) => setState(() => _category = category),
                  selectedColor: const Color(0xFF7650C8), backgroundColor: const Color(0xFF151827),
                ),
              )).toList(),
            )),
            const SizedBox(height: 12),
            const Text('Trending hashtags', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 6, children: matchingHashtags.map((tag) => ActionChip(
              label: Text(tag),
              onPressed: () { _search.text = tag; _search.selection = TextSelection.collapsed(offset: _search.text.length); setState(() {}); },
              backgroundColor: const Color(0xFF29213E),
              side: BorderSide.none,
              labelStyle: const TextStyle(color: Color(0xFFD5C4FF), fontSize: 12),
            )).toList()),
            const SizedBox(height: 12),
          ],
        )),
      ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Suggested creators', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            ...matchingCreators.map((creator) {
              final handle = creator['handle']!;
              final isFollowing = _following.contains(handle);
              return Container(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(color: const Color(0xFF151827), borderRadius: BorderRadius.circular(15)),
                child: Row(children: [
                  CircleAvatar(radius: 23, backgroundColor: const Color(0xFF49327D), child: Text(creator['name']![0], style: const TextStyle(fontWeight: FontWeight.bold))),
                  const SizedBox(width: 10),
                  Expanded(child: InkWell(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => _CreatorProfilePage(
                      name: creator['name']!, handle: handle, bio: creator['bio']!,
                      isFollowing: _following.contains(handle),
                      onFollowChanged: (follow) => setState(() { if (follow) { _following.add(handle); } else { _following.remove(handle); } }),
                      onBlocked: () => setState(() { _blocked.add(handle); _following.remove(handle); }),
                    ))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(creator['name']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(handle, style: const TextStyle(fontSize: 11, color: Colors.white60)),
                      Text(creator['bio']!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: Colors.white54)),
                    ]),
                  )),
                  const SizedBox(width: 8),
                  SizedBox(height: 34, child: FilledButton(
                    onPressed: () => setState(() { if (isFollowing) { _following.remove(handle); } else { _following.add(handle); } }),
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 13), backgroundColor: isFollowing ? const Color(0xFF29243A) : const Color(0xFF7650C8)),
                    child: Text(isFollowing ? 'Following' : 'Follow', style: const TextStyle(fontSize: 11)),
                  )),
                ]),
              );
            }),
          ]),
        ),
      ),
      if (filtered.isEmpty && matchingCreators.isEmpty && matchingHashtags.isEmpty)
        const SliverFillRemaining(hasScrollBody: false, child: Center(child: Text('No results found. Try another search.')))
      else
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.88,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              final item = filtered[index];
              final colors = switch (item['colors']) {
                'pink' => const [Color(0xFF7B285D), Color(0xFF24172F)],
                'blue' => const [Color(0xFF214E78), Color(0xFF171C32)],
                'orange' => const [Color(0xFF88502C), Color(0xFF2B1D2A)],
                _ => const [Color(0xFF593B91), Color(0xFF211A3C)],
              };
              return InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => showModalBottomSheet<void>(
                  context: context, backgroundColor: const Color(0xFF151827),
                  builder: (sheetContext) => Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(item['title']!, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(item['creator']!, style: const TextStyle(color: Colors.white60)),
                      const SizedBox(height: 12),
                      Text('Explore ${item['category']} content from the NOVA community.'),
                      const SizedBox(height: 16),
                      SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(sheetContext), child: const Text('Done'))),
                    ]),
                  ),
                ),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  padding: const EdgeInsets.all(14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    Row(children: [
                      const Icon(Icons.auto_awesome_rounded, size: 17, color: Colors.white70),
                      const Spacer(),
                      Text(item['category']!, style: const TextStyle(fontSize: 10, color: Colors.white70)),
                    ]),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(item['tag']!, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
                      const SizedBox(height: 5),
                      Text(item['title']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 3),
                      Text(item['creator']!, style: const TextStyle(fontSize: 11, color: Colors.white70)),
                    ]),
                  ]),
                ),
              );
            }, childCount: filtered.length),
          ),
        ),
    ]);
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

  @override
  Widget build(BuildContext context) {
    final hasText = _captionController.text.trim().isNotEmpty;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text('Create a post', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Write something to share with the NOVA community.', style: TextStyle(color: Colors.white60)),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF151827),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFF39304F)),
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
              const Text('Photo is attached locally for preview. Uploading it for other users requires cloud storage.', style: TextStyle(fontSize: 11, color: Colors.white60)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: hasText ? () => widget.onPublish(_captionController.text.trim(), _selectedImage?.path) : null,
          icon: const Icon(Icons.send_rounded),
          label: const Text('Publish post'),
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: const Color(0xFF7650C8),
          ),
        ),
        const SizedBox(height: 10),
        const Text('Preview posts stay on this device session and are not uploaded to a server.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.white54)),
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
            subtitle: const Text('NOVA SOCIAL'),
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
  final UserProfileService _profileService = UserProfileService();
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
              MaterialPageRoute(builder: (_) => SocialHomePage(isDark: widget.isDark, onToggleTheme: widget.onToggleTheme)),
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
    return ListView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 28), children: [
      Row(children: [
        Stack(alignment: Alignment.bottomRight, children: [
          CircleAvatar(
            radius: 43,
            backgroundColor: const Color(0xFF49327D),
            backgroundImage: avatar != null ? FileImage(File(avatar)) : (_avatarUrl != null && _avatarUrl!.isNotEmpty ? NetworkImage(_avatarUrl!) : null) as ImageProvider?,
            child: avatar == null && (_avatarUrl == null || _avatarUrl!.isEmpty) ? const Icon(Icons.person_rounded, size: 48) : null,
          ),
          Material(
            color: const Color(0xFF8B5CF6),
            shape: const CircleBorder(),
            child: InkWell(onTap: _changePhoto, customBorder: const CircleBorder(), child: const Padding(
              padding: EdgeInsets.all(7), child: Icon(Icons.camera_alt_rounded, size: 15, color: Colors.white),
            )),
          ),
        ]),
        const SizedBox(width: 20),
        Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _ProfileStat(value: widget.posts.length.toString(), label: 'Posts'),
          _ProfileStat(value: _followers.toString(), label: 'Followers'),
          _ProfileStat(value: _following.toString(), label: 'Following'),
        ])),
      ]),
      const SizedBox(height: 18),
      Row(children: [
        Flexible(child: Text(_name, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold))),
        if (_creatorMode) ...[
          const SizedBox(width: 7),
          const Icon(Icons.auto_awesome, size: 16, color: Color(0xFFB69CFF)),
          const SizedBox(width: 4),
          const Text('CREATOR', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFFB69CFF), letterSpacing: 1)),
        ],
      ]),
      if (_verificationRequested) const Padding(
        padding: EdgeInsets.only(top: 5),
        child: Row(children: [Icon(Icons.hourglass_top_rounded, size: 14, color: Colors.amber), SizedBox(width: 5), Text('Verification request preview', style: TextStyle(fontSize: 11, color: Colors.amber))]),
      ),
      const SizedBox(height: 2),
      Text(_username, style: const TextStyle(color: Colors.white60)),
      const SizedBox(height: 8),
      Text(_bio.isEmpty ? 'No bio yet.' : _bio),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: _editProfile, icon: const Icon(Icons.edit_outlined, size: 17), label: const Text('Edit profile'))),
        const SizedBox(width: 10),
        OutlinedButton(onPressed: _openSettings, child: const Icon(Icons.settings_outlined)),
      ]),
      const SizedBox(height: 22),
      const Divider(color: Color(0xFF39304F)),
      const SizedBox(height: 12),
      const Row(children: [Icon(Icons.grid_on_rounded, color: Color(0xFFB69CFF)), SizedBox(width: 8), Text('Your posts', style: TextStyle(fontWeight: FontWeight.bold))]),
      const SizedBox(height: 12),
      if (widget.posts.isEmpty)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 18),
          decoration: BoxDecoration(color: const Color(0xFF151827), borderRadius: BorderRadius.circular(16)),
          child: const Column(children: [
            Icon(Icons.photo_library_outlined, size: 38, color: Colors.white54),
            SizedBox(height: 10),
            Text('No posts yet', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 4),
            Text('Your posts will appear here after you publish.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 12)),
          ]),
        )
      else
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: widget.posts.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 4, mainAxisSpacing: 4),
          itemBuilder: (context, index) {
            final post = widget.posts[index];
            final path = post['imagePath'] ?? '';
            return ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: path.isNotEmpty && File(path).existsSync()
                  ? Image.file(File(path), fit: BoxFit.cover)
                  : Container(color: const Color(0xFF252039), child: const Icon(Icons.image_outlined, color: Colors.white54)),
            );
          },
        ),
      if (_profileLoading) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator())),
      const SizedBox(height: 16),
      const Text('Profile details and photo sync with your Supabase account. Posts and follower counts are still local preview data.', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, color: Colors.white54)),
    ]);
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
