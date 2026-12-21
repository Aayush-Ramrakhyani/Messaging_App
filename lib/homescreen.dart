// Vibe — Social & Messaging App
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
import 'package:shimmer/shimmer.dart';

/// Social feed — streams all posts ordered by timestamp (newest first).
/// Features: active online friends strip, dark-aware shimmer skeletons,
/// 3D interactive tilt & card-flip metadata, double-tap heart burst,
/// modal bottom-sheet comments, and pinch-to-zoom full image Hero viewer.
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

  @override
  void initState() {
    super.initState();
    _loadCurrentUserAndFriends();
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
      setState(() {
        _myUsername = data?['name'] as String? ?? _myUsername;
        _myProfilePic = data?['profilepic'] as String? ?? '';
        _friendIds = {
          ...sent.docs.map((d) => d['receiver_id'] as String),
          ...recv.docs.map((d) => d['request_id'] as String),
        };
      });
    } catch (_) {}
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
          borderRadius: BorderRadius.circular(22),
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

  void _openFullImage(BuildContext context, String imageUrl, String heroTag) {
    Navigator.push(
      context,
      FadePageRoute(
        page: _FullImageScreen(imageUrl: imageUrl, heroTag: heroTag),
      ),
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
          if (uid == _myId) return false;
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
                      'Active Vibes',
                      style: GoogleFonts.outfit(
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
                              style: GoogleFonts.poppins(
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
          if (docs.isEmpty) {
            return const VibeEmptyState(
              icon: Icons.photo_library_outlined,
              title: 'No posts yet',
              subtitle: 'Share the very first moment on Vibe!',
            );
          }

          return RefreshIndicator(
            color: vibe.gradientEnd,
            onRefresh: () async {
              await _loadCurrentUserAndFriends();
              await Future.delayed(const Duration(milliseconds: 350));
            },
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 2, bottom: 100),
              itemCount: docs.length + 1,
              itemBuilder: (context, rawIndex) {
                if (rawIndex == 0) {
                  return _buildOnlineStrip();
                }
                final index = rawIndex - 1;
                final doc = docs[index];
                final data = doc.data() as Map<String, dynamic>;
                final uid = data['uid'] as String? ?? '';
                final postPic = data['postpic'] as String? ?? '';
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

                    return _PostCard(
                      docId: doc.id,
                      uid: uid,
                      username: username,
                      profilePic: profilePic,
                      isOnline: isOnline,
                      postPic: postPic,
                      caption: caption,
                      timestamp: timestamp,
                      likes: likes,
                      isLiked: isLiked,
                      myId: _myId ?? '',
                      avatarHeroTag: avatarHero,
                      postHeroTag: postHero,
                      myUsername: _myUsername,
                      myProfilePic: _myProfilePic,
                      onLikeTap: () => _toggleLike(doc.id, likes),
                      onDoubleTapLike: () =>
                          _toggleLike(doc.id, likes, onlyAdd: true),
                      onAvatarTap: () =>
                          _openFullImage(context, profilePic, avatarHero),
                      onImageTap: () =>
                          _openFullImage(context, postPic, postHero),
                    )
                        .animate(
                            delay: Duration(
                                milliseconds: (index * 70).clamp(0, 420)))
                        .slideY(
                            begin: 0.12,
                            duration: 380.ms,
                            curve: Curves.easeOutCubic)
                        .fadeIn(duration: 300.ms);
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

// ── Post card widget (3D Tilt + 3D Flip + Double-tap heart) ──────────────────

class _PostCard extends StatefulWidget {
  final String docId;
  final String uid;
  final String username;
  final String profilePic;
  final bool isOnline;
  final String postPic;
  final String caption;
  final Timestamp? timestamp;
  final List<dynamic> likes;
  final bool isLiked;
  final String myId;
  final String myUsername;
  final String myProfilePic;
  final String avatarHeroTag;
  final String postHeroTag;
  final VoidCallback onLikeTap;
  final VoidCallback onDoubleTapLike;
  final VoidCallback onAvatarTap;
  final VoidCallback onImageTap;

  const _PostCard({
    required this.docId,
    required this.uid,
    required this.username,
    required this.profilePic,
    required this.isOnline,
    required this.postPic,
    required this.caption,
    required this.timestamp,
    required this.likes,
    required this.isLiked,
    required this.myId,
    required this.myUsername,
    required this.myProfilePic,
    required this.avatarHeroTag,
    required this.postHeroTag,
    required this.onLikeTap,
    required this.onDoubleTapLike,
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
      duration: const Duration(milliseconds: 300),
    );
    _heartScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.45), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.45, end: 1.0), weight: 50),
    ]).animate(
        CurvedAnimation(parent: _heartController, curve: Curves.easeInOut));

    _burstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Vibe3DTiltCard(
        maxTilt: 0.032,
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
          // Header: avatar + username + relative time + 3D flip toggle
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 8, 10),
            child: Row(
              children: [
                VibeAvatar(
                  imageUrl: widget.profilePic,
                  name: widget.username,
                  radius: 21,
                  showRing: true,
                  isOnline: widget.isOnline,
                  heroTag: widget.avatarHeroTag,
                  onTap: widget.profilePic.isNotEmpty ? widget.onAvatarTap : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.username,
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: vibe.textPrimary,
                        ),
                      ),
                      if (relTime.isNotEmpty)
                        Text(
                          relTime,
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: vibe.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Post details',
                  icon: Icon(Icons.flip_camera_android_rounded,
                      size: 19, color: vibe.textSecondary),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _isFlipped = true);
                  },
                ),
              ],
            ),
          ),

          // Post image with double-tap heart burst + Hero zoom
          if (widget.postPic.isNotEmpty)
            GestureDetector(
              onTap: widget.onImageTap,
              onDoubleTap: _onDoubleTapImage,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Hero(
                    tag: widget.postHeroTag,
                    child: Image.network(
                      widget.postPic,
                      width: double.infinity,
                      height: 300,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 300,
                        color: vibe.elevatedBg,
                        child: Icon(Icons.broken_image_rounded,
                            size: 60, color: vibe.textHint),
                      ),
                    ),
                  ),
                  if (_showBurst)
                    AnimatedBuilder(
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
                              Icons.favorite_rounded,
                              size: 86,
                              color: AppColors.accent,
                              shadows: [
                                Shadow(
                                  color: Colors.black.withValues(alpha: 0.35),
                                  blurRadius: 18,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),

          if (widget.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
              child: Text(
                widget.caption,
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  color: vibe.textPrimary,
                ),
              ),
            ),

          // Actions: like + comments
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 14, 10),
            child: Row(
              children: [
                ScaleTransition(
                  scale: _heartScale,
                  child: IconButton(
                    icon: Icon(
                      widget.isLiked
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: widget.isLiked
                          ? AppColors.accent
                          : vibe.textSecondary,
                      size: 24,
                    ),
                    onPressed: _onLike,
                  ),
                ),
                Text(
                  '${widget.likes.length}',
                  style: GoogleFonts.poppins(
                    color: widget.isLiked ? AppColors.accent : vibe.textSecondary,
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
                          size: 20),
                      label: Text('$count',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          )),
                      onPressed: _openComments,
                    );
                  },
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
      height: widget.postPic.isNotEmpty ? 415 : 190,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            vibe.cardBg,
            vibe.gradientStart.withValues(alpha: 0.14),
            vibe.gradientEnd.withValues(alpha: 0.18),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: vibe.gradientStart.withValues(alpha: 0.35),
          width: 1.3,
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
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: vibe.textPrimary,
                      ),
                    ),
                    Text(
                      'Post Snapshot',
                      style: GoogleFonts.poppins(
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
            icon: Icons.favorite_rounded,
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
                    backgroundColor: vibe.gradientEnd,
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
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: vibe.textSecondary,
                ),
              ),
              Text(
                value,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.poppins(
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

// ── Zoomable Full-screen image viewer ────────────────────────────────────────

class _FullImageScreen extends StatelessWidget {
  final String imageUrl;
  final String heroTag;

  const _FullImageScreen({required this.imageUrl, required this.heroTag});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.4),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.0,
          child: Hero(
            tag: heroTag,
            child: Image.network(
              imageUrl,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.broken_image, color: Colors.white, size: 80),
            ),
          ),
        ),
      ),
    );
  }
}
