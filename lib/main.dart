import 'package:flutter/material.dart';
import 'screens/auth_screen.dart';

void main() => runApp(const NovaSocialApp());

class NovaSocialApp extends StatelessWidget {
  const NovaSocialApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NOVA SOCIAL',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF090B12),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B5CF6),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: Builder(
        builder: (context) => AuthScreen(
          onContinue: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => const SocialHomePage()),
          ),
        ),
      ),
    );
  }
}

class SocialHomePage extends StatefulWidget {
  const SocialHomePage({super.key});

  @override
  State<SocialHomePage> createState() => _SocialHomePageState();
}

class _SocialHomePageState extends State<SocialHomePage> {
  int _tab = 0;
  final List<Map<String, String>> _draftPosts = [];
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
            tooltip: 'Messages',
            onPressed: () => _showNotice('Messages'),
            icon: const Icon(Icons.chat_bubble_outline_rounded),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => _showNotice('Notifications'),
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
    if (_tab == 1) return const _PlaceholderPage(title: 'Explore', icon: Icons.explore_rounded, subtitle: 'Discover people and posts');
    if (_tab == 2) return _CreatePostPage(onPublish: (caption) {
      setState(() {
        _draftPosts.insert(0, {'caption': caption, 'tag': 'NEW POST'});
        _tab = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Post added to this local preview feed.')),
      );
    });
    if (_tab == 3) return const _PlaceholderPage(title: 'Reels', icon: Icons.play_circle_fill_rounded, subtitle: 'Short videos will appear here');
    if (_tab == 4) return const _PlaceholderPage(title: 'Your profile', icon: Icons.account_circle_rounded, subtitle: 'Your profile and posts will appear here');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        ..._draftPosts.map((post) => Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _PostCard(username: 'you', caption: post['caption']!, tag: post['tag']!),
        )),
        SizedBox(
          height: 104,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: const [
              _StoryBubble(label: 'Your story', isAdd: true),
              _StoryBubble(label: 'Aarav'),
              _StoryBubble(label: 'Meera'),
              _StoryBubble(label: 'Kabir'),
              _StoryBubble(label: 'Ishita'),
              _StoryBubble(label: 'Dev'),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const _PostCard(
          username: 'nova.community',
          caption: 'Welcome to NOVA SOCIAL. Your space to connect, share and discover.',
          tag: 'WELCOME',
        ),
        const SizedBox(height: 14),
        const _PostCard(
          username: 'nova.creators',
          caption: 'A new community is taking shape. Share your ideas and meet your people.',
          tag: 'COMMUNITY',
        ),
      ],
    );
  }

  void _showNotice(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature module is not connected yet.')),
    );
  }
}

class _CreatePostPage extends StatefulWidget {
  const _CreatePostPage({required this.onPublish});
  final ValueChanged<String> onPublish;

  @override
  State<_CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<_CreatePostPage> {
  final TextEditingController _captionController = TextEditingController();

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
              const Divider(color: Color(0xFF39304F)),
              const Row(children: [
                Icon(Icons.image_outlined, color: Color(0xFFB69CFF)),
                SizedBox(width: 8),
                Expanded(child: Text('Photo and video uploads will be enabled with media storage.', style: TextStyle(fontSize: 12, color: Colors.white60))),
              ]),
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: hasText ? () => widget.onPublish(_captionController.text.trim()) : null,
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
  const _StoryBubble({required this.label, this.isAdd = false});
  final String label;
  final bool isAdd;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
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
              child: Icon(isAdd ? Icons.add_rounded : Icons.person_rounded,
                  size: 28, color: Colors.white70),
            ),
          ),
          const SizedBox(height: 6),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}

class _PostCard extends StatefulWidget {
  const _PostCard({required this.username, required this.caption, required this.tag});
  final String username;
  final String caption;
  final String tag;

  @override
  State<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard> {
  bool _liked = false;
  bool _saved = false;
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
          Container(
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
            child: Center(
              child: Text(widget.tag,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 3)),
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
                onPressed: () => setState(() => _saved = !_saved),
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
