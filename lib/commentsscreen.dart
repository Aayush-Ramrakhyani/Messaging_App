// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';

/// Opens post comments inside a draggable modal bottom sheet so the user
/// remains anchored to their position in the feed.
Future<void> showCommentsSheet(
  BuildContext context, {
  required String postId,
  required String myId,
  required String myUsername,
  required String myProfilePic,
}) {
  final vibe = context.vibe;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.94,
      expand: false,
      builder: (_, scrollController) => Container(
        decoration: BoxDecoration(
          color: vibe.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: vibe.glassBorder, width: 1),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: vibe.textHint.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
              child: Row(
                children: [
                  Text(
                    'Comments',
                    style: GoogleFonts.outfit(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: vibe.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: vibe.textSecondary),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: vibe.divider),
            Expanded(
              child: CommentsSheetContent(
                postId: postId,
                myId: myId,
                myUsername: myUsername,
                myProfilePic: myProfilePic,
                externalScrollController: scrollController,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Full-screen comments view for direct route navigation.
class CommentsScreen extends StatelessWidget {
  final String postId;
  final String myId;
  final String myUsername;
  final String myProfilePic;

  const CommentsScreen({
    super.key,
    required this.postId,
    required this.myId,
    required this.myUsername,
    required this.myProfilePic,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const VibeHeader(title: 'Comments'),
          Expanded(
            child: CommentsSheetContent(
              postId: postId,
              myId: myId,
              myUsername: myUsername,
              myProfilePic: myProfilePic,
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable comments stream and composer shared by [showCommentsSheet] and [CommentsScreen].
class CommentsSheetContent extends StatefulWidget {
  final String postId;
  final String myId;
  final String myUsername;
  final String myProfilePic;
  final ScrollController? externalScrollController;

  const CommentsSheetContent({
    super.key,
    required this.postId,
    required this.myId,
    required this.myUsername,
    required this.myProfilePic,
    this.externalScrollController,
  });

  @override
  State<CommentsSheetContent> createState() => _CommentsSheetContentState();
}

class _CommentsSheetContentState extends State<CommentsSheetContent> {
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _internalScrollController = ScrollController();
  bool _isPosting = false;

  ScrollController get _scrollController =>
      widget.externalScrollController ?? _internalScrollController;

  @override
  void dispose() {
    _commentController.dispose();
    _internalScrollController.dispose();
    super.dispose();
  }

  Future<void> _postComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _isPosting) return;

    setState(() => _isPosting = true);
    try {
      await FirebaseFirestore.instance
          .collection('MyPost')
          .doc(widget.postId)
          .collection('comments')
          .add({
        'uid': widget.myId,
        'username': widget.myUsername.isNotEmpty ? widget.myUsername : 'User',
        'profilepic': widget.myProfilePic,
        'text': text,
        'timestamp': FieldValue.serverTimestamp(),
      });
      _commentController.clear();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('Failed to post comment.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Column(
      children: [
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('MyPost')
                .doc(widget.postId)
                .collection('comments')
                .orderBy('timestamp', descending: false)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const VibeEmptyState(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'No comments yet',
                  subtitle: 'Be the first to share your thoughts!',
                );
              }

              final docs = snapshot.data!.docs;
              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(vertical: 10),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final profilePic = data['profilepic'] as String? ?? '';
                  final username = data['username'] as String? ?? 'User';
                  final text = data['text'] as String? ?? '';
                  final timestamp = data['timestamp'] as Timestamp?;
                  final timeStr = timestamp != null
                      ? DateFormat('MMM d, h:mm a').format(timestamp.toDate())
                      : '';

                  return Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        VibeAvatar(
                          imageUrl: profilePic,
                          name: username,
                          radius: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: vibe.receivedBubble,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(6),
                                topRight: Radius.circular(16),
                                bottomLeft: Radius.circular(16),
                                bottomRight: Radius.circular(16),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      username,
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                        color: vibe.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      timeStr,
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: vibe.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  text,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13.5,
                                    color: vibe.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate(
                          delay: Duration(
                              milliseconds: (index * 35).clamp(0, 280)))
                      .fadeIn(duration: 260.ms)
                      .slideX(begin: -0.06, curve: Curves.easeOutCubic);
                },
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: EdgeInsets.fromLTRB(
              12,
              10,
              12,
              10 + MediaQuery.of(context).viewInsets.bottom,
            ),
            decoration: BoxDecoration(
              color: vibe.cardBg,
              border: Border(top: BorderSide(color: vibe.divider)),
            ),
            child: Row(
              children: [
                VibeAvatar(
                  imageUrl: widget.myProfilePic,
                  name: widget.myUsername,
                  radius: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: vibe.scaffoldBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: vibe.border),
                    ),
                    child: TextField(
                      controller: _commentController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _postComment(),
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        color: vibe.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Add a comment…',
                        hintStyle: GoogleFonts.poppins(color: vibe.textHint),
                        isDense: true,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _isPosting
                    ? SizedBox(
                        width: 40,
                        height: 40,
                        child: Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: vibe.gradientEnd,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          gradient: vibe.primaryGradient,
                          shape: BoxShape.circle,
                          boxShadow: vibe.buttonShadow,
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.send_rounded,
                              color: Colors.white, size: 19),
                          onPressed: _postComment,
                        ),
                      ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
