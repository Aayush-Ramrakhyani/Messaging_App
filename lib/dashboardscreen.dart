// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/MessageScreen.dart';
import 'package:my_project1/accountscreen.dart';
import 'package:my_project1/addfriends.dart';
import 'package:my_project1/homescreen.dart';
import 'package:my_project1/postscreen.dart';
import 'package:my_project1/saved_posts_screen.dart';

// ignore: must_be_immutable
/// Main shell of the app.
/// Hosts Feed, People, Post, and Settings with a rich curved gradient top bar
/// and a floating Liquid-Glass bottom navigation dock.
class Dashboard extends StatefulWidget {
  final User? user;
  const Dashboard({super.key, required this.user});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> with WidgetsBindingObserver {
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  String? _username;

  static const _navItems = [
    (Icons.home_outlined, Icons.home_rounded, 'Feed'),
    (Icons.group_outlined, Icons.group_rounded, 'People'),
    (Icons.add_box_outlined, Icons.add_box_rounded, 'Post'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Settings'),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadUsername();
    _setOnline(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _setOnline(false);
    _pageController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _setOnline(true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _setOnline(false);
    }
  }

  Future<void> _setOnline(bool isOnline) async {
    if (widget.user == null) return;
    try {
      final ref = FirebaseFirestore.instance
          .collection('Users')
          .doc(widget.user!.uid);
      if (isOnline) {
        final snap = await ref.get();
        final showOnline = snap.data()?['privacyShowOnline'] as bool? ?? true;
        if (!showOnline) return;
      }
      await ref.update({
        'isOnline': isOnline,
        'lastSeen': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }

  Future<void> _loadUsername() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(widget.user!.uid)
          .get();
      if (!mounted) return;
      setState(() => _username = doc.data()?['name'] as String? ?? '');
    } catch (_) {}
  }

  void _onSelectTab(int index) {
    if (index == _currentIndex) return;
    HapticFeedback.selectionClick();
    setState(() => _currentIndex = index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final uid = widget.user?.uid;

    return Scaffold(
      extendBody: true,
      body: Column(
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: _currentIndex == 0
                ? VibeHeader(
                    title: 'Vibe',
                    subtitle: _username != null && _username!.isNotEmpty
                        ? 'Hi, $_username'
                        : 'Feed & Active Friends',
                    showBack: false,
                    leading: const Vibe3DEmblem(size: 30, showRings: false),
                    actions: [
                      if (uid != null) ...[
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                            ),
                          ),
                          child: IconButton(
                            tooltip: 'Saved Posts',
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                                Icons.bookmarks_outlined,
                                color: Colors.white,
                                size: 20),
                            onPressed: () => Navigator.push(
                              context,
                              SlidePageRoute(
                                page: SavedPostsScreen(
                                  myId: uid,
                                  myUsername: _username ?? '',
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.3),
                              ),
                            ),
                            child: IconButton(
                              tooltip: 'Messages',
                              padding: EdgeInsets.zero,
                              icon: const Icon(
                                  Icons.chat_bubble_outline_rounded,
                                  color: Colors.white,
                                  size: 20),
                              onPressed: () => Navigator.push(
                                context,
                                SlidePageRoute(
                                  page: MessgaeScreenPage(user: widget.user),
                                ),
                              ),
                            ),
                          ),
                          if (uid != null)
                            Positioned(
                              right: -4,
                              top: -4,
                              child: StreamBuilder<QuerySnapshot>(
                                stream: FirebaseFirestore.instance
                                    .collection('conversations')
                                    .where('participants', arrayContains: uid)
                                    .snapshots(),
                                builder: (context, convSnap) {
                                  int totalUnread = 0;
                                  for (final doc in convSnap.data?.docs ?? []) {
                                    final d =
                                        doc.data() as Map<String, dynamic>;
                                    final map =
                                        (d['unreadCounts'] as Map?) ?? {};
                                    totalUnread +=
                                        (map[uid] as num?)?.toInt() ?? 0;
                                  }
                                  if (totalUnread <= 0) {
                                    return const SizedBox.shrink();
                                  }
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: vibe.accent,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: vibe.cardBg, width: 1.5),
                                    ),
                                    child: Text(
                                      totalUnread > 99
                                          ? '99+'
                                          : '$totalUnread',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                        ],
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: PageView(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                const MyHomeScreen(),
                MyAddFriends(user: widget.user),
                MyPostScreen(user: widget.user, showBackButton: false),
                AccountScreen(user: widget.user),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
          child: StreamBuilder<QuerySnapshot>(
            stream: uid != null
                ? FirebaseFirestore.instance
                    .collection('Friends')
                    .where('receiver_id', isEqualTo: uid)
                    .where('status', isEqualTo: 'pending')
                    .snapshots()
                : const Stream.empty(),
            builder: (context, reqSnap) {
              final pendingCount = reqSnap.data?.docs.length ?? 0;

              return GlassContainer(
                borderRadius: 28,
                blur: 22,
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: List.generate(_navItems.length, (i) {
                    final (inactiveIcon, activeIcon, label) = _navItems[i];
                    final isActive = _currentIndex == i;
                    final showBadge = i == 1 && pendingCount > 0;

                    return Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _onSelectTab(i),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 9),
                          decoration: BoxDecoration(
                            gradient: isActive ? vibe.diagonalGradient : null,
                            borderRadius: BorderRadius.circular(20),
                            border: isActive
                                ? Border.all(
                                    color: Colors.white.withValues(alpha: 0.26),
                                    width: 0.8,
                                  )
                                : null,
                            boxShadow: isActive ? vibe.buttonShadow : [],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  AnimatedScale(
                                    scale: isActive ? 1.1 : 1.0,
                                    duration: const Duration(milliseconds: 200),
                                    child: Icon(
                                      isActive ? activeIcon : inactiveIcon,
                                      size: 21,
                                      color: isActive
                                          ? Colors.white
                                          : vibe.textSecondary,
                                    ),
                                  ),
                                  if (showBadge)
                                    Positioned(
                                      right: -5,
                                      top: -4,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 4, vertical: 1),
                                        decoration: BoxDecoration(
                                          color: vibe.accent,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          border: Border.all(
                                              color: vibe.cardBg, width: 1.5),
                                        ),
                                        child: Text(
                                          pendingCount > 9
                                              ? '9+'
                                              : '$pendingCount',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (isActive) ...[
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
