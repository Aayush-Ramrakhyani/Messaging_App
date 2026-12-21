// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/postscreen.dart';

/// Shows all posts belonging to the logged-in user with interactive 3D
/// flip cards for post stats, quick Edit, and Delete actions.
// ignore: must_be_immutable
class MyAllPostScreen extends StatefulWidget {
  User? user;
  MyAllPostScreen({super.key, required this.user});

  @override
  State<MyAllPostScreen> createState() => _MyAllPostScreenState();
}

class _MyAllPostScreenState extends State<MyAllPostScreen> {
  String? _username;
  String _profilePic = '';

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(widget.user!.uid)
          .get();
      if (!mounted) return;
      setState(() {
        _username = doc.data()?['name'] as String? ?? '';
        _profilePic = doc.data()?['profilepic'] as String? ?? '';
      });
    } catch (_) {}
  }

  Future<void> _deletePost(String documentId) async {
    final vibe = context.vibe;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: vibe.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Delete Post',
            style: GoogleFonts.outfit(
                fontWeight: FontWeight.w700, color: vibe.textPrimary)),
        content: Text('Are you sure you want to delete this post?',
            style: GoogleFonts.poppins(color: vibe.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await FirebaseFirestore.instance
          .collection('MyPost')
          .doc(documentId)
          .delete();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
        content:
            Text('Failed to delete post.', style: TextStyle(color: Colors.white)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuroraBackground(
        topIntensity: 0.55,
        animate: false,
        child: Column(
          children: [
            VibeHeader(
              title: 'My Posts',
              subtitle: _username != null && _username!.isNotEmpty
                  ? 'Shared by $_username'
                  : 'Your photo history',
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('MyPost')
                    .where('uid', isEqualTo: widget.user!.uid)
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return const VibeEmptyState(
                      icon: Icons.error_outline_rounded,
                      title: 'Failed to load posts',
                      subtitle: 'Please try again in a moment.',
                    );
                  }
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data!.docs;
                  if (docs.isEmpty) {
                    return const VibeEmptyState(
                      icon: Icons.photo_library_outlined,
                      title: 'No posts yet',
                      subtitle: 'Share your first moment from the Post tab!',
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data() as Map<String, dynamic>;
                      final postPic = data['postpic'] as String? ?? '';
                      final caption = data['caption'] as String? ?? '';
                      final uname =
                          data['username'] as String? ?? _username ?? 'Me';
                      final likes = (data['likes'] as List<dynamic>?) ?? [];
                      final ts = data['timestamp'] as Timestamp?;

                      return _MyPostCard(
                        docId: doc.id,
                        username: uname,
                        profilePic: _profilePic,
                        postPic: postPic,
                        caption: caption,
                        likesCount: likes.length,
                        timestamp: ts,
                        onEdit: () => Navigator.push(
                          context,
                          SlidePageRoute(
                            page: MyPostScreen(
                              user: widget.user,
                              document1: doc.id,
                              showBackButton: true,
                            ),
                          ),
                        ),
                        onDelete: () => _deletePost(doc.id),
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: (index * 60).clamp(0, 360)))
                          .fadeIn(duration: 300.ms)
                          .slideY(begin: 0.08);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MyPostCard extends StatefulWidget {
  final String docId;
  final String username;
  final String profilePic;
  final String postPic;
  final String caption;
  final int likesCount;
  final Timestamp? timestamp;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MyPostCard({
    required this.docId,
    required this.username,
    required this.profilePic,
    required this.postPic,
    required this.caption,
    required this.likesCount,
    required this.timestamp,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<_MyPostCard> createState() => _MyPostCardState();
}

class _MyPostCardState extends State<_MyPostCard> {
  bool _isFlipped = false;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Vibe3DTiltCard(
        maxTilt: 0.032,
        borderRadius: BorderRadius.circular(22),
        child: Vibe3DFlipCard(
          isFlipped: _isFlipped,
          front: _buildFront(context),
          back: _buildBack(context),
        ),
      ),
    );
  }

  Widget _buildFront(BuildContext context) {
    final vibe = context.vibe;

    return Container(
      decoration: BoxDecoration(
        color: vibe.cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: vibe.glassBorder),
        boxShadow: vibe.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 10),
            child: Row(
              children: [
                VibeAvatar(
                  imageUrl: widget.profilePic,
                  name: widget.username,
                  radius: 19,
                  showRing: true,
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
                      if (widget.timestamp != null)
                        Text(
                          formatRelativeTime(widget.timestamp),
                          style: GoogleFonts.poppins(
                            fontSize: 11,
                            color: vibe.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Flip for stats',
                  icon: Icon(Icons.flip_camera_android_rounded,
                      size: 19, color: vibe.textSecondary),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _isFlipped = true);
                  },
                ),
                PopupMenuButton<String>(
                  color: vibe.cardBg,
                  icon: Icon(Icons.more_vert_rounded, color: vibe.textSecondary),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  onSelected: (choice) {
                    if (choice == 'Edit') {
                      widget.onEdit();
                    } else if (choice == 'Delete') {
                      widget.onDelete();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'Edit',
                      child: Row(children: [
                        Icon(Icons.edit_outlined,
                            size: 18, color: vibe.gradientEnd),
                        const SizedBox(width: 8),
                        Text('Edit',
                            style: GoogleFonts.poppins(color: vibe.textPrimary)),
                      ]),
                    ),
                    PopupMenuItem(
                      value: 'Delete',
                      child: Row(children: [
                        const Icon(Icons.delete_outline,
                            size: 18, color: AppColors.error),
                        const SizedBox(width: 8),
                        Text('Delete',
                            style: GoogleFonts.poppins(color: AppColors.error)),
                      ]),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (widget.postPic.isNotEmpty)
            Image.network(
              widget.postPic,
              width: double.infinity,
              height: 260,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 260,
                color: vibe.elevatedBg,
                child: Icon(Icons.broken_image_rounded,
                    size: 60, color: vibe.textHint),
              ),
            ),
          if (widget.caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Text(
                widget.caption,
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  color: vibe.textPrimary,
                ),
              ),
            )
          else
            const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildBack(BuildContext context) {
    final vibe = context.vibe;
    final formattedDate = widget.timestamp != null
        ? DateFormat('MMM d, yyyy · h:mm a').format(widget.timestamp!.toDate())
        : 'Recently posted';

    return Container(
      height: widget.postPic.isNotEmpty ? 372 : 185,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            vibe.cardBg,
            vibe.gradientStart.withValues(alpha: 0.14),
            vibe.gradientEnd.withValues(alpha: 0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
            color: vibe.gradientStart.withValues(alpha: 0.35), width: 1.3),
        boxShadow: vibe.cardShadow,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Post Insights',
                style: GoogleFonts.outfit(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: vibe.textPrimary,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: Icon(Icons.flip_to_front_rounded,
                    color: vibe.gradientStart),
                onPressed: () => setState(() => _isFlipped = false),
              ),
            ],
          ),
          const Spacer(),
          Row(
            children: [
              Icon(Icons.calendar_today_rounded,
                  size: 16, color: vibe.gradientStart),
              const SizedBox(width: 8),
              Text(
                formattedDate,
                style: GoogleFonts.poppins(
                    fontSize: 13, color: vibe.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.favorite_rounded,
                  size: 16, color: AppColors.accent),
              const SizedBox(width: 8),
              Text(
                '${widget.likesCount} likes',
                style: GoogleFonts.poppins(
                    fontSize: 13, color: vibe.textPrimary),
              ),
            ],
          ),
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
                  icon: const Icon(Icons.edit_outlined, size: 17),
                  label: const Text('Edit'),
                  onPressed: widget.onEdit,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.delete_outline, size: 17),
                  label: const Text('Delete'),
                  onPressed: widget.onDelete,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
