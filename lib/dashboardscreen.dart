// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/MessageScreen.dart';
import 'package:my_project1/accountscreen.dart';
import 'package:my_project1/addfriends.dart';
import 'package:my_project1/homescreen.dart';
import 'package:my_project1/postscreen.dart';

// ignore: must_be_immutable
/// Main shell of the app.
/// Hosts four pages (Feed, People, Post, Settings) with a floating 3D
/// glassmorphic bottom dock, live friend-request badge, and lifecycle-driven
/// online presence tracking.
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
    (Icons.add_a_photo_outlined, Icons.add_a_photo_rounded, 'Post'),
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
      await FirebaseFirestore.instance
          .collection('Users')
          .doc(widget.user!.uid)
          .update({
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
      duration: const Duration(milliseconds: 340),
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
          // Branded top bar for Feed tab (other tabs render their own VibeHeader)
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            child: _currentIndex == 0
                ? Container(
                    decoration: BoxDecoration(
                      gradient: vibe.diagonalGradient,
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(24),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: vibe.gradientEnd.withValues(alpha: 0.25),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 10, 14),
                        child: Row(
                          children: [
                            const Vibe3DEmblem(size: 32, showRings: false),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Vibe',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  if (_username != null &&
                                      _username!.isNotEmpty)
                                    Text(
                                      'Hi, $_username 👋',
                                      style: GoogleFonts.poppins(
                                        color:
                                            Colors.white.withValues(alpha: 0.8),
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.25),
                                ),
                              ),
                              child: IconButton(
                                tooltip: 'Messages',
                                icon: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    color: Colors.white,
                                    size: 21),
                                onPressed: () => Navigator.push(
                                  context,
                                  SlidePageRoute(
                                    page: MessgaeScreenPage(user: widget.user),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
                blur: 18,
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
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: isActive ? vibe.primaryGradient : null,
                            borderRadius: BorderRadius.circular(20),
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
                                    scale: isActive ? 1.12 : 1.0,
                                    duration: const Duration(milliseconds: 220),
                                    child: Icon(
                                      isActive ? activeIcon : inactiveIcon,
                                      size: 22,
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
                                          color: AppColors.accent,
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
                                    style: GoogleFonts.poppins(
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
