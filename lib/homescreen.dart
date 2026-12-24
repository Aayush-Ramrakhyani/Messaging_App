// Vibe — Social & Messaging App
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:my_project1/ChatScreen.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/commentsscreen.dart';
import 'package:my_project1/forward_post_sheet.dart';
import 'package:my_project1/services/vibe_service.dart';
import 'package:my_project1/stories_screen.dart';
import 'package:my_project1/user_profile_screen.dart';
import 'package:shimmer/shimmer.dart';

/// Social feed — streams all posts ordered by timestamp (newest first).
/// Clean Signal/Telegram-inspired card layout with active friends strip,
/// 3D interactive tilt & card-flip insights, double-tap like burst,
/// modal comments sheet, and zoomable Hero viewer.
class MyHomeScreen extends StatefulWidget {
  const MyHomeScreen({super.key});

  @override
  State<MyHomeScreen> createState() => _MyHomeScreenState();
}

class _MyHomeScreenState extends State<MyHomeScreen> {
  final String? _myId = FirebaseAuth.instance.currentUser?.uid;
  String _myUsername =
      FirebaseAuth.instance.currentUser?.displayName ?? '';
  String _myProfilePic = '';
  Set<String> _friendIds = {};
  Set<String> _blockedIds = {};
  Set<String> _savedPostIds = {};
  bool _friendsOnly = false;
  StreamSubscription<DocumentSnapshot>? _myUserSub;

  @override
  void initState() {
    super.initState();
    _listenCurrentUser();
    _loadCurrentUserAndFriends();
  }

  @override
  void dispose() {
    _myUserSub?.cancel();
    super.dispose();
  }

  void _listenCurrentUser() {
    if (_myId == null) return;
    _myUserSub = FirebaseFirestore.instance
        .collection('Users')
        .doc(_myId)
        .snapshots()
        .listen((doc) {
      if (!mounted || !doc.exists) return;
      final data = doc.data();
      if (data == null) return;
      setState(() {
        _myUsername = data['name'] as String? ?? _myUsername;
        _myProfilePic = data['profilepic'] as String? ?? '';
        _blockedIds = (data['blockedUsers'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toSet();
        _savedPostIds = (data['savedPosts'] as List<dynamic>? ?? [])
            .map((e) => e.toString())
            .toSet();
      });
    }, onError: (_) {});
  }

  Future<void> _loadCurrentUserAndFriends() async {
    if (_myId == null) return;
    try {
      final results = await Future.wait([
        FirebaseFirestore.instance.collection('Users').doc(_myId).get(),
        FirebaseFirestore.instance
            .collection('Friends')
            .where('request_id', isEqualTo: _myId)
            .where('status', isEqualTo: 'accepted')
            .get(),
        FirebaseFirestore.instance
            .collection('Friends')
            .where('receiver_id', isEqualTo: _myId)
            .where('status', isEqualTo: 'accepted')
            .get(),
      ]);

      if (!mounted) return;
      final userDoc = results[0] as DocumentSnapshot;
      final sent = results[1] as QuerySnapshot;
      final recv = results[2] as QuerySnapshot;

      final data = userDoc.data() as Map<String, dynamic>?;
      final blocked = (data?['blockedUsers'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toSet();
      final saved = (data?['savedPosts'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toSet();
      setState(() {
        _myUsername = data?['name'] as String? ?? _myUsername;
        _myProfilePic = data?['profilepic'] as String? ?? '';
        _blockedIds = blocked;
        _savedPostIds = saved;
        _friendIds = {
          ...sent.docs.map((d) => d['receiver_id'] as String),
          ...recv.docs.map((d) => d['request_id'] as String),
        };
      });
    } catch (_) {}
  }

  Future<void> _toggleSave(String postId, bool currentlySaved) async {
    if (_myId == null) return;
    HapticFeedback.lightImpact();
    setState(() {
      if (currentlySaved) {
        _savedPostIds.remove(postId);
      } else {
        _savedPostIds.add(postId);
      }
    });
    try {
      await VibeService.toggleSavePost(_myId, postId, currentlySaved);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(milliseconds: 1400),
          content: Text(
            currentlySaved ? 'Removed from Saved Posts' : 'Saved to bookmarks',
          ),
        ));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (currentlySaved) {
          _savedPostIds.add(postId);
        } else {
          _savedPostIds.remove(postId);
        }
      });
    }
  }

  Future<void> _toggleLike(String postId, List<dynamic> currentLikes,
      {bool onlyAdd = false}) async {
    if (_myId == null) return;
    final ref = FirebaseFirestore.instance.collection('MyPost').doc(postId);
    final alreadyLiked = currentLikes.contains(_myId);
    if (onlyAdd && alreadyLiked) return;

    HapticFeedback.lightImpact();
    if (alreadyLiked) {
      await ref.update({
        'likes': FieldValue.arrayRemove([_myId])
      });
    } else {
      await ref.update({
        'likes': FieldValue.arrayUnion([_myId])
      });
    }
  }

  Widget _shimmerCard(BuildContext context) {
    final vibe = context.vibe;
    return Shimmer.fromColors(
      baseColor: vibe.shimmerBase,
      highlightColor: vibe.shimmerHighlight,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: vibe.cardBg,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
              child: Row(children: [
                const CircleAvatar(radius: 21, backgroundColor: Colors.white),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(height: 13, width: 110, color: Colors.white),
                    const SizedBox(height: 6),
                    Container(height: 10, width: 64, color: Colors.white),
                  ],
                ),
              ]),
            ),
            Container(height: 270, width: double.infinity, color: Colors.white),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
              child: Container(height: 13, width: 190, color: Colors.white),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
              child: Container(height: 13, width: 90, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  void _openFullImage(
    BuildContext context,
    List<String> images,
    String heroTag, {
    int initialIndex = 0,
  }) {
    if (images.isEmpty) return;
    Navigator.push(
      context,
      FadePageRoute(
        page: _FullImageScreen(
          images: images,
          heroTag: heroTag,
          initialIndex: initialIndex,
        ),
      ),
    );
  }

  Widget _buildTopFeedHeader() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_myId != null)
          StoriesTray(
            myId: _myId,
            myName: _myUsername,
            myPic: _myProfilePic,
            friendIds: _friendIds,
            blockedIds: _blockedIds,
          ),
        _buildOnlineStrip(),
        FeedFilterBar(
          friendsOnly: _friendsOnly,
          friendCount: _friendIds.length,
          onChanged: (value) {
            HapticFeedback.selectionClick();
            setState(() => _friendsOnly = value);
          },
        ),
      ],
    );
  }

  Widget _buildOnlineStrip() {
    if (_myId == null) return const SizedBox.shrink();
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Users')
          .where('isOnline', isEqualTo: true)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return const SizedBox.shrink();
        final onlineFriends = snap.data!.docs.where((d) {
          final uid = d.id;
          if (uid == _myId || _blockedIds.contains(uid)) return false;
          return _friendIds.isEmpty || _friendIds.contains(uid);
        }).toList();

        if (onlineFriends.isEmpty) return const SizedBox.shrink();

        final vibe = context.vibe;
        return Container(
          height: 102,
          margin: const EdgeInsets.only(top: 10, bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.online,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Active Now',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: vibe.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: onlineFriends.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (context, index) {
                    final u =
                        onlineFriends[index].data() as Map<String, dynamic>;
                    final uid = u['uid'] as String? ?? onlineFriends[index].id;
                    final name = u['name'] as String? ?? '';
                    final pic = u['profilepic'] as String? ?? '';
                    final canChat = _friendIds.contains(uid);

                    return GestureDetector(
                      onTap: canChat
                          ? () => Navigator.push(
                                context,
                                SlidePageRoute(
                                  page: ChatScreen(
                                    friendId: uid,
                                    friendName: name,
                                    myId: _myId,
                                    myName: _myUsername,
                                  ),
                                ),
                              )
                          : null,
                      child: SizedBox(
                        width: 58,
                        child: Column(
                          children: [
                            VibeAvatar(
                              imageUrl: pic,
                              name: name,
                              radius: 23,
                              showRing: true,
                              isOnline: true,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: vibe.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                        .animate(
                            delay: Duration(
                                milliseconds: (index * 45).clamp(0, 300)))
                        .fadeIn(duration: 240.ms)
                        .scale(begin: const Offset(0.85, 0.85));
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Scaffold(
      backgroundColor: vibe.scaffoldBg,
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('MyPost')
            .orderBy('timestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const VibeEmptyState(
              icon: Icons.wifi_off_rounded,
              title: 'Could not load feed',
              subtitle: 'Please check your connection and try again.',
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return ListView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              itemCount: 4,
              itemBuilder: (_, __) => _shimmerCard(context),
            );
          }

          final docs = snapshot.data?.docs ?? [];
          final visibleDocs = docs.where((doc) {
            final d = doc.data() as Map<String, dynamic>;
            final uid = d['uid'] as String? ?? '';
            if (_blockedIds.contains(uid)) return false;
            if (_friendsOnly) {
              return uid == _myId || _friendIds.contains(uid);
            }
            return true;
          }).toList();

          if (docs.isEmpty || visibleDocs.isEmpty) {
            return RefreshIndicator(
              color: vibe.gradientStart,
              onRefresh: () async {
                await _loadCurrentUserAndFriends();
                await Future.delayed(const Duration(milliseconds: 350));
              },
              child: ListView(
                padding: const EdgeInsets.only(top: 2, bottom: 100),
                children: [
                  _buildTopFeedHeader(),
                  Padding(
                    padding: const EdgeInsets.only(top: 48),
                    child: VibeEmptyState(
                      icon: _friendsOnly
                          ? Icons.people_outline_rounded
                          : Icons.photo_library_outlined,
                      title: _friendsOnly
                          ? 'No friend posts yet'
                          : 'No posts yet',
                      subtitle: _friendsOnly
                          ? 'Connect with friends or switch back to All Posts.'
                          : 'Share the very first moment on Vibe!',
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: vibe.gradientStart,
            onRefresh: () async {
              await _loadCurrentUserAndFriends();
              await Future.delayed(const Duration(milliseconds: 350));
            },
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 2, bottom: 100),
              itemCount: visibleDocs.length + 1,
              itemBuilder: (context, rawIndex) {
                if (rawIndex == 0) {
                  return _buildTopFeedHeader();
                }
                final index = rawIndex - 1;
                final doc = visibleDocs[index];
                final data = doc.data() as Map<String, dynamic>;
                final uid = data['uid'] as String? ?? '';
                final postImages = resolvePostImages(data);
                final caption = data['caption'] as String? ?? '';
                final likes = (data['likes'] as List<dynamic>?) ?? [];
                final timestamp = data['timestamp'] as Timestamp?;
                final bool isLiked = _myId != null && likes.contains(_myId);

                return FutureBuilder<DocumentSnapshot>(
                  future: FirebaseFirestore.instance
                      .collection('Users')
                      .doc(uid)
                      .get(),
                  builder: (context, userSnap) {
                    if (userSnap.connectionState != ConnectionState.done) {
                      return _shimmerCard(context);
                    }
                    final userData =
                        userSnap.data?.data() as Map<String, dynamic>?;
                    final profilePic = userData?['profilepic'] as String? ?? '';
                    final username = userData?['name'] as String? ??
                        (data['username'] as String? ?? 'Vibe User');
                    final isOnline = userData?['isOnline'] as bool? ?? false;
                    final avatarHero = 'avatar_${uid}_${doc.id}';
                    final postHero = 'post_${doc.id}';

                    final bool isSaved = _savedPostIds.contains(doc.id);

                    return _PostCard(
                      docId: doc.id,
                      uid: uid,
                      username: username,
                      profilePic: profilePic,
                      isOnline: isOnline,
                      postImages: postImages,
                      caption: caption,
                      timestamp: timestamp,
                      likes: likes,
                      isLiked: isLiked,
                      isSaved: isSaved,
                      myId: _myId ?? '',
                      avatarHeroTag: avatarHero,
                      postHeroTag: postHero,
                      myUsername: _myUsername,
                      myProfilePic: _myProfilePic,
                      onLikeTap: () => _toggleLike(doc.id, likes),
                      onDoubleTapLike: () =>
                          _toggleLike(doc.id, likes, onlyAdd: true),
                      onSaveTap: () => _toggleSave(doc.id, isSaved),
                      onAvatarTap: () => Navigator.push(
                        context,
                        SlidePageRoute(
                          page: UserProfileScreen(
                            userId: uid,
                            initialName: username,
                            initialPic: profilePic,
                          ),
                        ),
                      ),
                      onImageTap: (imgIndex) => _openFullImage(
                        context,
                        postImages,
                        postHero,
                        initialIndex: imgIndex,
                      ),
                    )
                        .animate(
                            delay: Duration(
                                milliseconds: (index * 65).clamp(0, 380)))
                        .slideY(
                            begin: 0.1,
                            duration: 340.ms,
                            curve: Curves.easeOutCubic)
                        .fadeIn(duration: 280.ms);
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _PostCard extends StatefulWidget {
  final String docId;
  final String uid;
  final String username;
  final String profilePic;
  final bool isOnline;
  final List<String> postImages;
  final String caption;
  final Timestamp? timestamp;
  final List<dynamic> likes;
  final bool isLiked;
  final bool isSaved;
  final String myId;
  final String myUsername;
  final String myProfilePic;
  final String avatarHeroTag;
  final String postHeroTag;
  final VoidCallback onLikeTap;
  final VoidCallback onDoubleTapLike;
  final VoidCallback onSaveTap;
  final VoidCallback onAvatarTap;
  final ValueChanged<int> onImageTap;

  const _PostCard({
    required this.docId,
    required this.uid,
    required this.username,
    required this.profilePic,
    required this.isOnline,
    required this.postImages,
    required this.caption,
    required this.timestamp,
    required this.likes,
    required this.isLiked,
    required this.isSaved,
    required this.myId,
    required this.myUsername,
    required this.myProfilePic,
    required this.avatarHeroTag,
    required this.postHeroTag,
    required this.onLikeTap,
    required this.onDoubleTapLike,
    required this.onSaveTap,
    required this.onAvatarTap,
    required this.onImageTap,
  });

  @override
  State<_PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<_PostCard>
    with TickerProviderStateMixin {
  late final AnimationController _heartController;
  late final Animation<double> _heartScale;
  late final AnimationController _burstController;
  bool _showBurst = false;
  bool _isFlipped = false;

  @override
  void initState() {
    super.initState();
    _heartController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _heartScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.4), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.4, end: 1.0), weight: 50),
    ]).animate(
        CurvedAnimation(parent: _heartController, curve: Curves.easeInOut));

    _burstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _showBurst = false);
        }
      });
  }

  @override
  void dispose() {
    _heartController.dispose();
    _burstController.dispose();
    super.dispose();
  }

  void _onLike() {
    _heartController.forward(from: 0);
    widget.onLikeTap();
  }

  void _onDoubleTapImage() {
    setState(() => _showBurst = true);
    _burstController.forward(from: 0);
    _heartController.forward(from: 0);
    widget.onDoubleTapLike();
  }

  Future<int> _commentCount() async {
    final snap = await FirebaseFirestore.instance
        .collection('MyPost')
        .doc(widget.docId)
        .collection('comments')
        .count()
        .get();
    return snap.count ?? 0;
  }

  void _openComments() {
    showCommentsSheet(
      context,
      postId: widget.docId,
      myId: widget.myId,
      myUsername: widget.myUsername,
      myProfilePic: widget.myProfilePic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      child: Vibe3DTiltCard(
        maxTilt: 0.028,
        borderRadius: BorderRadius.circular(22),
        child: Vibe3DFlipCard(
          isFlipped: _isFlipped,
          front: _buildFrontCard(context),
          back: _buildBackCard(context),
        ),
      ),
    );
  }

  Widget _buildFrontCard(BuildContext context) {
    final vibe = context.vibe;
    final relTime = formatRelativeTime(widget.timestamp);

    return Container(
      decoration: BoxDecoration(
        color: vibe.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: vibe.glassBorder, width: 1),
        boxShadow: vibe.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 10),
            child: Row(
              children: [
                VibeAvatar(
                  imageUrl: widget.profilePic,
                  name: widget.username,
                  radius: 20,
                  showRing: true,
                  isOnline: widget.isOnline,
                  heroTag: widget.avatarHeroTag,
                  onTap: widget.uid.isNotEmpty ? widget.onAvatarTap : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: widget.uid.isNotEmpty ? widget.onAvatarTap : null,
                    behavior: HitTestBehavior.opaque,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.username,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: vibe.textPrimary,
                          ),
                        ),
                        if (relTime.isNotEmpty)
                          Text(
                            relTime,
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: vibe.textSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Post details',
                  icon: Icon(Icons.flip_camera_android_rounded,
                      size: 18, color: vibe.textSecondary),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _isFlipped = true);
                  },
                ),
                if (widget.myId.isNotEmpty && widget.uid != widget.myId)
                  PopupMenuButton<String>(
                    tooltip: 'Post safety options',
                    color: vibe.cardBg,
                    icon: Icon(Icons.more_vert_rounded,
                        size: 18, color: vibe.textSecondary),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    onSelected: (choice) async {
                      if (choice == 'report') {
                        await showReportSheet(
                          context,
                          reportedBy: widget.myId,
                          targetType: 'post',
                          targetId: widget.docId,
                          targetOwnerId: widget.uid,
                          targetLabel: widget.username,
                        );
                      } else if (choice == 'block') {
                        final ok = await confirmBlockUserDialog(
                          context,
                          targetName: widget.username,
                        );
                        if (ok) {
                          await VibeService.blockUser(
                              widget.myId, widget.uid);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            behavior: SnackBarBehavior.floating,
                            content: Text('${widget.username} blocked.'),
                          ));
                        }
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'report',
                        child: Row(
                          children: [
                            Icon(Icons.flag_outlined,
                                size: 18, color: vibe.gradientStart),
                            const SizedBox(width: 8),
                            Text('Report Post',
                                style: GoogleFonts.inter(
                                    color: vibe.textPrimary)),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'block',
                        child: Row(
                          children: [
                            const Icon(Icons.block_rounded,
                                size: 18, color: AppColors.error),
                            const SizedBox(width: 8),
                            Text('Block User',
                                style: GoogleFonts.inter(
                                    color: AppColors.error)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),

          if (widget.postImages.isNotEmpty)
            Stack(
              alignment: Alignment.center,
              children: [
                PostPhotoCarousel(
                  images: widget.postImages,
                  height: 296,
                  heroTag: widget.postHeroTag,
                  onTapImage: widget.onImageTap,
                  onDoubleTap: _onDoubleTapImage,
                ),
                if (_showBurst)
                  IgnorePointer(
                    child: AnimatedBuilder(
                      animation: _burstController,
                      builder: (_, __) {
                        final t = _burstController.value;
                        final scale = t < 0.35
                            ? Curves.elasticOut.transform(t / 0.35) * 1.2
                            : 1.2 - (t - 0.35) * 0.4;
                        final opacity =
                            t < 0.65 ? 1.0 : (1.0 - (t - 0.65) / 0.35);
                        return Opacity(
                          opacity: opacity.clamp(0.0, 1.0),
                          child: Transform.scale(
                            scale: scale.clamp(0.2, 1.5),
                            child: Icon(
                              Icons.thumb_up_rounded,
                              size: 82,
                              color: vibe.auroraGlow,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 16,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),

          if (widget.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
              child: Text(
                widget.caption,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  height: 1.38,
                  color: vibe.textPrimary,
                ),
              ),
            ),

          Divider(
            height: 1,
            indent: 14,
            endIndent: 14,
            color: vibe.divider.withValues(alpha: 0.7),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 10, 8),
            child: Row(
              children: [
                ScaleTransition(
                  scale: _heartScale,
                  child: IconButton(
                    icon: Icon(
                      widget.isLiked
                          ? Icons.thumb_up_alt_rounded
                          : Icons.thumb_up_alt_outlined,
                      color: widget.isLiked
                          ? vibe.gradientStart
                          : vibe.textSecondary,
                      size: 22,
                    ),
                    onPressed: _onLike,
                  ),
                ),
                Text(
                  '${widget.likes.length}',
                  style: GoogleFonts.inter(
                    color: widget.isLiked
                        ? vibe.gradientStart
                        : vibe.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 18),
                FutureBuilder<int>(
                  future: _commentCount(),
                  builder: (context, snap) {
                    final count = snap.data ?? 0;
                    return TextButton.icon(
                      style: TextButton.styleFrom(
                        foregroundColor: vibe.textSecondary,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                      ),
                      icon: const Icon(Icons.chat_bubble_outline_rounded,
                          size: 19),
                      label: Text('$count',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          )),
                      onPressed: _openComments,
                    );
                  },
                ),
                IconButton(
                  tooltip: 'Forward to chat',
                  icon: Icon(
                    Icons.near_me_outlined,
                    size: 20,
                    color: vibe.textSecondary,
                  ),
                  onPressed: widget.myId.isEmpty
                      ? null
                      : () {
                          HapticFeedback.selectionClick();
                          showForwardPostSheet(
                            context,
                            myId: widget.myId,
                            myName: widget.myUsername,
                            myPic: widget.myProfilePic,
                            postId: widget.docId,
                            postPic: widget.postImages.isNotEmpty
                                ? widget.postImages.first
                                : '',
                            postCaption: widget.caption,
                            postAuthor: widget.username,
                          );
                        },
                ),
                const Spacer(),
                IconButton(
                  tooltip:
                      widget.isSaved ? 'Remove bookmark' : 'Save post',
                  icon: Icon(
                    widget.isSaved
                        ? Icons.bookmark_rounded
                        : Icons.bookmark_border_rounded,
                    size: 22,
                    color: widget.isSaved
                        ? vibe.gradientStart
                        : vibe.textSecondary,
                  ),
                  onPressed: widget.myId.isEmpty ? null : widget.onSaveTap,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackCard(BuildContext context) {
    final vibe = context.vibe;
    final exactDate = widget.timestamp != null
        ? DateFormat('EEEE, MMM d, yyyy · h:mm a')
            .format(widget.timestamp!.toDate())
        : 'Just shared';

    return Container(
      height: widget.postImages.isNotEmpty ? 408 : 190,
      decoration: BoxDecoration(
        color: vibe.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: vibe.gradientStart.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: vibe.cardShadow,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VibeAvatar(
                imageUrl: widget.profilePic,
                name: widget.username,
                radius: 20,
                showRing: true,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.username,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: vibe.textPrimary,
                      ),
                    ),
                    Text(
                      'Post Snapshot',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: vibe.gradientStart,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Flip back',
                icon: Icon(Icons.flip_to_front_rounded,
                    color: vibe.gradientStart),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  setState(() => _isFlipped = false);
                },
              ),
            ],
          ),
          const Spacer(),
          _DetailRow(
            icon: Icons.schedule_rounded,
            label: 'Posted',
            value: exactDate,
          ),
          const SizedBox(height: 12),
          _DetailRow(
            icon: Icons.thumb_up_alt_rounded,
            label: 'Likes',
            value: '${widget.likes.length} reactions',
          ),
          if (widget.caption.isNotEmpty) ...[
            const SizedBox(height: 12),
            _DetailRow(
              icon: Icons.notes_rounded,
              label: 'Caption',
              value: widget.caption,
            ),
          ],
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: vibe.gradientStart,
                    side: BorderSide(color: vibe.gradientStart),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded, size: 17),
                  label: const Text('Comments'),
                  onPressed: _openComments,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: vibe.gradientStart,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.flip_to_front_rounded, size: 17),
                  label: const Text('Back to Photo'),
                  onPressed: () => setState(() => _isFlipped = false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: vibe.gradientStart),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: vibe.textSecondary,
                ),
              ),
              Text(
                value,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: vibe.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FullImageScreen extends StatefulWidget {
  final List<String> images;
  final String heroTag;
  final int initialIndex;

  const _FullImageScreen({
    required this.images,
    required this.heroTag,
    this.initialIndex = 0,
  });

  @override
  State<_FullImageScreen> createState() => _FullImageScreenState();
}

class _FullImageScreenState extends State<_FullImageScreen> {
  late final PageController _controller;
  late int _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialIndex.clamp(0, widget.images.length - 1);
    _controller = PageController(initialPage: _current);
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
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.4),
        foregroundColor: Colors.white,
        elevation: 0,
        title: widget.images.length > 1
            ? Text(
                '${_current + 1} / ${widget.images.length}',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              )
            : null,
      ),
      extendBodyBehindAppBar: true,
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.images.length,
        onPageChanged: (i) => setState(() => _current = i),
        itemBuilder: (_, idx) {
          final viewer = Center(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 4.0,
              child: Image.network(
                widget.images[idx],
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.broken_image,
                  color: Colors.white,
                  size: 80,
                ),
              ),
            ),
          );
          if (idx == widget.initialIndex) {
            return Hero(tag: widget.heroTag, child: viewer);
          }
          return viewer;
        },
      ),
    );
  }
}
