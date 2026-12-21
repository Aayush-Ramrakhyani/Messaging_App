// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/myfriends.dart';

/// Unified People Hub:
/// • Discover tab — 3D cover-flow carousel + searchable directory of new people.
/// • Requests tab — 3D swipeable stack via [RequestsDeckView] with live badge.
class MyAddFriends extends StatefulWidget {
  final User? user;
  const MyAddFriends({super.key, required this.user});

  @override
  State<MyAddFriends> createState() => _MyAddFriendsScreenState();
}

class _MyAddFriendsScreenState extends State<MyAddFriends> {
  final TextEditingController _searchController = TextEditingController();
  final PageController _carouselController =
      PageController(viewportFraction: 0.72);
  String? _loggedUsername;
  int _activeSegment = 0; // 0 = Discover, 1 = Requests
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadUsername();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _carouselController.dispose();
    super.dispose();
  }

  Future<void> _loadUsername() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(widget.user!.uid)
          .get();
      if (!mounted) return;
      setState(() => _loggedUsername = doc.data()?['name'] as String?);
    } catch (_) {}
  }

  Future<void> _addFriend(String? receiverId, String? recUsername) async {
    HapticFeedback.mediumImpact();
    await FirebaseFirestore.instance.collection('Friends').doc().set({
      'request_id': widget.user!.uid,
      'receiver_id': receiverId,
      'request_username': _loggedUsername,
      'receiver_username': recUsername,
      'status': 'pending',
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.success,
      content: Text('Friend request sent!',
          style: TextStyle(color: Colors.white)),
      duration: Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final myUid = widget.user!.uid;

    return Scaffold(
      body: AuroraBackground(
        topIntensity: 0.55,
        animate: false,
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collection('Friends').snapshots(),
          builder: (context, friendsSnap) {
            final friendDocs = friendsSnap.data?.docs ?? [];
            final connectedIds = <String>{};
            int pendingCount = 0;

            for (final doc in friendDocs) {
              final d = doc.data() as Map<String, dynamic>;
              final reqId = d['request_id'] as String? ?? '';
              final recId = d['receiver_id'] as String? ?? '';
              final status = d['status'] as String? ?? '';
              if (status == 'pending' || status == 'accepted') {
                if (reqId == myUid) connectedIds.add(recId);
                if (recId == myUid) connectedIds.add(reqId);
              }
              if (recId == myUid && status == 'pending') {
                pendingCount++;
              }
            }

            return Column(
              children: [
                VibeHeader(
                  title: 'People',
                  subtitle: _activeSegment == 0
                      ? 'Discover & connect on Vibe'
                      : 'Swipe requests right to accept',
                  showBack: false,
                  bottom: Column(
                    children: [
                      // Segmented pill toggle
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            _SegmentTab(
                              label: 'Discover',
                              selected: _activeSegment == 0,
                              onTap: () => setState(() => _activeSegment = 0),
                            ),
                            _SegmentTab(
                              label: 'Requests',
                              badgeCount: pendingCount,
                              selected: _activeSegment == 1,
                              onTap: () => setState(() => _activeSegment = 1),
                            ),
                          ],
                        ),
                      ),
                      if (_activeSegment == 0) ...[
                        const SizedBox(height: 10),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: TextField(
                            controller: _searchController,
                            style: GoogleFonts.poppins(
                                color: Colors.white, fontSize: 13.5),
                            decoration: InputDecoration(
                              hintText: 'Search people by name or email…',
                              hintStyle: GoogleFonts.poppins(
                                  color: Colors.white70, fontSize: 13),
                              prefixIcon: const Icon(Icons.search_rounded,
                                  color: Colors.white70, size: 20),
                              suffixIcon: _query.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.close_rounded,
                                          color: Colors.white70, size: 18),
                                      onPressed: _searchController.clear,
                                    )
                                  : null,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: _activeSegment == 1
                      ? RequestsDeckView(user: widget.user)
                      : _buildDiscoverBody(myUid, connectedIds),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDiscoverBody(String myUid, Set<String> connectedIds) {
    final vibe = context.vibe;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('Users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const VibeEmptyState(
            icon: Icons.people_outline_rounded,
            title: 'No users found',
            subtitle: 'Check back later for new people on Vibe.',
          );
        }

        final available = snapshot.data!.docs.where((d) {
          final data = d.data() as Map<String, dynamic>;
          final uid = data['uid'] as String? ?? d.id;
          if (uid == myUid || connectedIds.contains(uid)) return false;
          if (_query.isEmpty) return true;
          final name = (data['name'] as String? ?? '').toLowerCase();
          final email = (data['email'] as String? ?? '').toLowerCase();
          return name.contains(_query) || email.contains(_query);
        }).toList();

        if (available.isEmpty) {
          return VibeEmptyState(
            icon: _query.isNotEmpty
                ? Icons.search_off_rounded
                : Icons.celebration_outlined,
            title: _query.isNotEmpty ? 'No matches found' : 'Everyone connected!',
            subtitle: _query.isNotEmpty
                ? 'Try searching a different name or email.'
                : 'You have already connected with everyone on Vibe.',
          );
        }

        final showCarousel = _query.isEmpty && available.length >= 2;
        final featuredCount = showCarousel ? available.length.clamp(0, 6) : 0;

        return ListView.builder(
          padding: const EdgeInsets.only(top: 12, bottom: 100),
          itemCount: available.length + (showCarousel ? 1 : 0),
          itemBuilder: (context, rawIndex) {
            if (showCarousel && rawIndex == 0) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 2, 18, 10),
                    child: Text(
                      'Suggested Vibes',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: vibe.textPrimary,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 204,
                    child: PageView.builder(
                      controller: _carouselController,
                      itemCount: featuredCount,
                      itemBuilder: (context, cIdx) {
                        final u =
                            available[cIdx].data() as Map<String, dynamic>;
                        final uid =
                            u['uid'] as String? ?? available[cIdx].id;
                        final name = u['name'] as String? ?? '';
                        final pic = u['profilepic'] as String? ?? '';
                        final isOnline = u['isOnline'] as bool? ?? false;

                        return Vibe3DCarouselItem(
                          controller: _carouselController,
                          index: cIdx,
                          child: Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 6),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  vibe.cardBg,
                                  vibe.gradientStart.withValues(alpha: 0.1),
                                  vibe.gradientEnd.withValues(alpha: 0.14),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                  color: vibe.glassBorder, width: 1.2),
                              boxShadow: vibe.cardShadow,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                VibeAvatar(
                                  imageUrl: pic,
                                  name: name,
                                  radius: 32,
                                  showRing: true,
                                  isOnline: isOnline,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.outfit(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: vibe.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                SizedBox(
                                  height: 34,
                                  child: ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: vibe.gradientEnd,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(12)),
                                    ),
                                    icon: const Icon(Icons.person_add_rounded,
                                        size: 16),
                                    label: const Text('Connect',
                                        style: TextStyle(fontSize: 12.5)),
                                    onPressed: () => _addFriend(uid, name),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                    child: Text(
                      'All People',
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: vibe.textPrimary,
                      ),
                    ),
                  ),
                ],
              );
            }

            final index = showCarousel ? rawIndex - 1 : rawIndex;
            final userData = available[index].data() as Map<String, dynamic>;
            final profilePic = userData['profilepic'] as String? ?? '';
            final name = userData['name'] as String? ?? '';
            final email = userData['email'] as String? ?? '';
            final uid = userData['uid'] as String? ?? available[index].id;
            final isOnline = userData['isOnline'] as bool? ?? false;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
              child: Vibe3DTiltCard(
                maxTilt: 0.025,
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  decoration: BoxDecoration(
                    color: vibe.cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: vibe.glassBorder),
                    boxShadow: vibe.cardShadow,
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                    leading: VibeAvatar(
                      imageUrl: profilePic,
                      name: name,
                      radius: 24,
                      showRing: isOnline,
                      isOnline: isOnline,
                    ),
                    title: Text(
                      name,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: vibe.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        color: vibe.textSecondary,
                      ),
                    ),
                    trailing: Container(
                      decoration: BoxDecoration(
                        gradient: vibe.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: vibe.buttonShadow,
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.person_add_rounded,
                            color: Colors.white, size: 20),
                        onPressed: () => _addFriend(uid, name),
                      ),
                    ),
                  ),
                ),
              ),
            )
                .animate(
                    delay: Duration(milliseconds: (index * 45).clamp(0, 320)))
                .fadeIn(duration: 280.ms)
                .slideX(begin: 0.06);
          },
        );
      },
    );
  }
}

class _SegmentTab extends StatelessWidget {
  final String label;
  final int badgeCount;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentTab({
    required this.label,
    this.badgeCount = 0,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withValues(alpha: 0.94)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? context.vibe.gradientEnd : Colors.white,
                ),
              ),
              if (badgeCount > 0) ...[
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badgeCount > 9 ? '9+' : '$badgeCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
