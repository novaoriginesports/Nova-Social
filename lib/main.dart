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
    if (_tab == 2) return const _PlaceholderPage(title: 'Create', icon: Icons.add_a_photo_rounded, subtitle: 'Share something with your community');
    if (_tab == 3) return const _PlaceholderPage(title: 'Reels', icon: Icons.play_circle_fill_rounded, subtitle: 'Short videos will appear here');
    if (_tab == 4) return const _PlaceholderPage(title: 'Your profile', icon: Icons.account_circle_rounded, subtitle: 'Your profile and posts will appear here');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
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

class _PostCard extends StatelessWidget {
  const _PostCard({required this.username, required this.caption, required this.tag});
  final String username;
  final String caption;
  final String tag;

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
            title: Text(username, style: const TextStyle(fontWeight: FontWeight.bold)),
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
              child: Text(tag,
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 3)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(children: [
              IconButton(onPressed: () {}, icon: const Icon(Icons.favorite_border_rounded)),
              IconButton(onPressed: () {}, icon: const Icon(Icons.mode_comment_outlined)),
              IconButton(onPressed: () {}, icon: const Icon(Icons.send_rounded)),
              const Spacer(),
              IconButton(onPressed: () {}, icon: const Icon(Icons.bookmark_border_rounded)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Text(caption, style: const TextStyle(height: 1.4)),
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
