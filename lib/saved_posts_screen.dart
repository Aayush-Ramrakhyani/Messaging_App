// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/commentsscreen.dart';
import 'package:my_project1/forward_post_sheet.dart';
import 'package:my_project1/services/vibe_service.dart';
import 'package:my_project1/user_profile_screen.dart';

/// Displays all posts bookmarked by the current user, synced in real time
/// from `Users/{myId}.savedPosts`.
class SavedPostsScreen extends StatelessWidget {
  final String myId;
  final String myUsername;
  final String myProfilePic;

  const SavedPostsScreen({
    super.key,
    required this.myId,
    this.myUsername = '',
    this.myProfilePic = '',
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Scaffold(
      backgroundColor: vibe.scaffoldBg,
      body: Column(
        children: [
          const VibeHeader(
            title: 'Saved Posts',
            subtitle: 'Your bookmarked Vibe moments',
          ),
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('Users')
                  .doc(myId)
                  .snapshots(),
              builder: (context, userSnap) {
                if (userSnap.connectionState == ConnectionState.waiting &&
                    !userSnap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final uData =
                    userSnap.data?.data() as Map<String, dynamic>? ?? {};
                final currentName =
                    uData['name'] as String? ?? myUsername;
                final currentPic =
                    uData['profilepic'] as String? ?? myProfilePic;
                final savedIds =
                    ((uData['savedPosts'] as List<dynamic>?) ?? [])
                        .map((e) => e.toString())
                        .where((e) => e.isNotEmpty)
                        .toList()
                        .reversed
                        .toList();

                if (savedIds.isEmpty) {
                  return const VibeEmptyState(
                    icon: Icons.bookmarks_outlined,
                    title: 'No saved posts yet',
                    subtitle:
                        'Tap the bookmark icon on any post in your feed to save it here.',
                  );
                }

                return ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  itemCount: savedIds.length,
                  itemBuilder: (context, index) {
                    final postId = savedIds[index];
                    return _SavedPostItem(
                      postId: postId,
                      myId: myId,
                      myUsername: currentName,
                      myProfilePic: currentPic,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedPostItem extends StatelessWidget {
  final String postId;
  final String myId;
  final String myUsername;
  final String myProfilePic;

  const _SavedPostItem({
    required this.postId,
    required this.myId,
    required this.myUsername,
    required this.myProfilePic,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('MyPost').doc(postId).get(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting && !snap.hasData) {
          return Container(
            height: 120,
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: vibe.cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: vibe.glassBorder),
            ),
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (!snap.hasData || !snap.data!.exists) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: vibe.cardBg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: vibe.glassBorder),
            ),
            child: Row(
              children: [
                Icon(Icons.hide_image_outlined, color: vibe.textSecondary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'This post is no longer available.',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: vibe.textSecondary,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      VibeService.toggleSavePost(myId, postId, true),
                  child: const Text('Remove'),
                ),
              ],
            ),
          );
        }

        final data = snap.data!.data() as Map<String, dynamic>;
        final uid = data['uid'] as String? ?? '';
        final postPic = data['postpic'] as String? ?? '';
        final caption = data['caption'] as String? ?? '';
        final fallbackName = data['username'] as String? ?? 'Vibe User';
        final timestamp = data['timestamp'] as Timestamp?;
        final relTime = formatRelativeTime(timestamp);

        return FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance.collection('Users').doc(uid).get(),
          builder: (context, authorSnap) {
            final authorData =
                authorSnap.data?.data() as Map<String, dynamic>?;
            final authorName =
                authorData?['name'] as String? ?? fallbackName;
            final authorPic = authorData?['profilepic'] as String? ?? '';

            void openAuthor() {
              if (uid.isEmpty) return;
              Navigator.push(
                context,
                SlidePageRoute(
                  page: UserProfileScreen(
                    userId: uid,
                    initialName: authorName,
                    initialPic: authorPic,
                  ),
                ),
              );
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: vibe.cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: vibe.glassBorder),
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
                          imageUrl: authorPic,
                          name: authorName,
                          radius: 19,
                          showRing: true,
                          onTap: openAuthor,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: GestureDetector(
                            onTap: openAuthor,
                            behavior: HitTestBehavior.opaque,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  authorName,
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
                          tooltip: 'Remove bookmark',
                          icon: Icon(Icons.bookmark_rounded,
                              color: vibe.gradientStart),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            VibeService.toggleSavePost(myId, postId, true);
                          },
                        ),
                      ],
                    ),
                  ),
                  if (postPic.isNotEmpty)
                    Image.network(
                      postPic,
                      width: double.infinity,
                      height: 240,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 180,
                        color: vibe.elevatedBg,
                        child: Icon(Icons.broken_image_rounded,
                            size: 48, color: vibe.textHint),
                      ),
                    ),
                  if (caption.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                      child: Text(
                        caption,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          color: vibe.textPrimary,
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 2, 10, 8),
                    child: Row(
                      children: [
                        TextButton.icon(
                          style: TextButton.styleFrom(
                              foregroundColor: vibe.textSecondary),
                          icon: const Icon(Icons.chat_bubble_outline_rounded,
                              size: 18),
                          label: const Text('Comments'),
                          onPressed: () => showCommentsSheet(
                            context,
                            postId: postId,
                            myId: myId,
                            myUsername: myUsername,
                            myProfilePic: myProfilePic,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                              foregroundColor: vibe.gradientStart),
                          icon: const Icon(Icons.near_me_outlined, size: 18),
                          label: const Text('Forward'),
                          onPressed: () => showForwardPostSheet(
                            context,
                            myId: myId,
                            myName: myUsername,
                            myPic: myProfilePic,
                            postId: postId,
                            postPic: postPic,
                            postCaption: caption,
                            postAuthor: authorName,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
