// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_chat_widgets.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/user_profile_screen.dart';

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
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: vibe.glassBorder, width: 1),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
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
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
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
  final FocusNode _commentFocusNode = FocusNode();
  bool _isPosting = false;

  String? _replyParentId;
  ChatReplyTarget? _replyTarget;
  final Set<String> _expandedThreads = {};
  final Set<String> _collapsedThreads = {};

  ScrollController get _scrollController =>
      widget.externalScrollController ?? _internalScrollController;

  @override
  void dispose() {
    _commentController.dispose();
    _internalScrollController.dispose();
    _commentFocusNode.dispose();
    super.dispose();
  }

  void _startReply({
    required String threadParentId,
    required CommentEntry target,
  }) {
    HapticFeedback.selectionClick();
    setState(() {
      _replyParentId = threadParentId;
      _replyTarget = ChatReplyTarget(
        id: target.id,
        senderName: target.username,
        previewText: target.text,
      );
    });
    _commentFocusNode.requestFocus();
  }

  bool _isThreadExpanded(String rootId, int replyCount) {
    if (_collapsedThreads.contains(rootId)) return false;
    if (_expandedThreads.contains(rootId)) return true;
    return replyCount <= 2;
  }

  void _toggleThreadExpanded(String rootId, bool currentlyExpanded) {
    setState(() {
      if (currentlyExpanded) {
        _collapsedThreads.add(rootId);
        _expandedThreads.remove(rootId);
      } else {
        _expandedThreads.add(rootId);
        _collapsedThreads.remove(rootId);
      }
    });
  }

  Future<void> _toggleCommentLike(CommentEntry entry) async {
    if (widget.myId.isEmpty) return;
    HapticFeedback.lightImpact();
    final ref = FirebaseFirestore.instance
        .collection('MyPost')
        .doc(widget.postId)
        .collection('comments')
        .doc(entry.id);
    final alreadyLiked = entry.likes.contains(widget.myId);
    await ref.update({
      'likes': alreadyLiked
          ? FieldValue.arrayRemove([widget.myId])
          : FieldValue.arrayUnion([widget.myId]),
    });
  }

  Future<void> _postComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty || _isPosting) return;

    final parentId = _replyParentId;
    final replyToUsername = _replyTarget?.senderName;

    setState(() => _isPosting = true);
    try {
      final payload = <String, dynamic>{
        'uid': widget.myId,
        'username': widget.myUsername.isNotEmpty ? widget.myUsername : 'User',
        'profilepic': widget.myProfilePic,
        'text': text,
        'likes': <String>[],
        'timestamp': FieldValue.serverTimestamp(),
      };
      if (parentId != null && parentId.isNotEmpty) {
        payload['parentId'] = parentId;
        if (replyToUsername != null && replyToUsername.isNotEmpty) {
          payload['replyToUsername'] = replyToUsername;
        }
      }

      await FirebaseFirestore.instance
          .collection('MyPost')
          .doc(widget.postId)
          .collection('comments')
          .add(payload);
      _commentController.clear();

      if (mounted) {
        setState(() {
          if (parentId != null) {
            _expandedThreads.add(parentId);
            _collapsedThreads.remove(parentId);
          }
          _replyParentId = null;
          _replyTarget = null;
        });
      }

      if (parentId == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
            );
          }
        });
      }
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

  void _openUserProfile(CommentEntry entry) {
    if (entry.uid.isEmpty) return;
    Navigator.push(
      context,
      SlidePageRoute(
        page: UserProfileScreen(
          userId: entry.uid,
          initialName: entry.username,
          initialPic: entry.profilePic,
        ),
      ),
    );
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

              final entries = snapshot.data!.docs
                  .map((d) => CommentEntry.fromMap(
                        d.id,
                        d.data() as Map<String, dynamic>,
                      ))
                  .toList();
              final threads = groupCommentsIntoThreads(entries);

              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(vertical: 10),
                itemCount: threads.length,
                itemBuilder: (context, index) {
                  final group = threads[index];
                  final root = group.root;
                  final replies = group.replies;
                  final expanded = _isThreadExpanded(root.id, replies.length);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CommentTile(
                        entry: root,
                        isReply: false,
                        isLiked: widget.myId.isNotEmpty &&
                            root.likes.contains(widget.myId),
                        onLike: () => _toggleCommentLike(root),
                        onReply: () => _startReply(
                          threadParentId: root.id,
                          target: root,
                        ),
                        onTapAvatar: () => _openUserProfile(root),
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: (index * 35).clamp(0, 280)))
                          .fadeIn(duration: 240.ms)
                          .slideX(begin: -0.04, curve: Curves.easeOutCubic),
                      if (replies.isNotEmpty) ...[
                        if (expanded)
                          Padding(
                            padding: const EdgeInsets.only(left: 44),
                            child: Container(
                              decoration: BoxDecoration(
                                border: Border(
                                  left: BorderSide(
                                    color: vibe.border.withValues(alpha: 0.75),
                                    width: 1.6,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: replies
                                    .map(
                                      (reply) => CommentTile(
                                        entry: reply,
                                        isReply: true,
                                        isLiked: widget.myId.isNotEmpty &&
                                            reply.likes.contains(widget.myId),
                                        onLike: () =>
                                            _toggleCommentLike(reply),
                                        onReply: () => _startReply(
                                          threadParentId: root.id,
                                          target: reply,
                                        ),
                                        onTapAvatar: () =>
                                            _openUserProfile(reply),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ),
                        if (replies.length > 2 || !expanded)
                          Padding(
                            padding: const EdgeInsets.only(left: 56, bottom: 4),
                            child: GestureDetector(
                              onTap: () =>
                                  _toggleThreadExpanded(root.id, expanded),
                              child: Text(
                                expanded
                                    ? 'Hide replies'
                                    : 'View ${replies.length} ${replies.length == 1 ? 'reply' : 'replies'}',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: vibe.gradientStart,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  );
                },
              );
            },
          ),
        ),
        if (_replyTarget != null)
          ReplyComposerBanner(
            target: _replyTarget!,
            onCancel: () => setState(() {
              _replyParentId = null;
              _replyTarget = null;
            }),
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
                      color: vibe.elevatedBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: vibe.border),
                    ),
                    child: TextField(
                      controller: _commentController,
                      focusNode: _commentFocusNode,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _postComment(),
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: vibe.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: _replyTarget != null
                            ? 'Reply to ${_replyTarget!.senderName}…'
                            : 'Add a comment…',
                        hintStyle: GoogleFonts.inter(color: vibe.textHint),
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
                              color: vibe.gradientStart,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: vibe.primaryGradient,
                          shape: BoxShape.circle,
                        ),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.arrow_upward_rounded,
                              color: Colors.white, size: 20),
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

/// Immutable comment or reply item parsed from `MyPost/{postId}/comments`.
class CommentEntry {
  final String id;
  final String uid;
  final String username;
  final String profilePic;
  final String text;
  final Timestamp? timestamp;
  final String? parentId;
  final String? replyToUsername;
  final List<String> likes;

  const CommentEntry({
    required this.id,
    required this.uid,
    required this.username,
    required this.profilePic,
    required this.text,
    this.timestamp,
    this.parentId,
    this.replyToUsername,
    this.likes = const [],
  });

  factory CommentEntry.fromMap(String id, Map<String, dynamic> data) {
    return CommentEntry(
      id: id,
      uid: data['uid'] as String? ?? '',
      username: data['username'] as String? ?? 'User',
      profilePic: data['profilepic'] as String? ?? '',
      text: data['text'] as String? ?? '',
      timestamp: data['timestamp'] as Timestamp?,
      parentId: data['parentId'] as String?,
      replyToUsername: data['replyToUsername'] as String?,
      likes: ((data['likes'] as List<dynamic>?) ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

/// Groups a top-level comment with all replies targeting its thread.
class CommentThreadGroup {
  final CommentEntry root;
  final List<CommentEntry> replies;

  const CommentThreadGroup({required this.root, required this.replies});
}

/// Builds chronological comment threads from a flat chronological comments list.
/// Any reply whose parent comment no longer exists falls back to top-level display.
List<CommentThreadGroup> groupCommentsIntoThreads(List<CommentEntry> entries) {
  final topLevel = <CommentEntry>[];
  final topIds = <String>{};
  final rawReplies = <CommentEntry>[];

  for (final e in entries) {
    if (e.parentId == null || e.parentId!.isEmpty) {
      topLevel.add(e);
      topIds.add(e.id);
    } else {
      rawReplies.add(e);
    }
  }

  final repliesByParent = <String, List<CommentEntry>>{};
  final orphaned = <CommentEntry>[];

  for (final r in rawReplies) {
    final pid = r.parentId!;
    if (topIds.contains(pid)) {
      repliesByParent.putIfAbsent(pid, () => []).add(r);
    } else {
      orphaned.add(r);
    }
  }

  return [
    for (final root in topLevel)
      CommentThreadGroup(root: root, replies: repliesByParent[root.id] ?? []),
    for (final orphan in orphaned)
      CommentThreadGroup(root: orphan, replies: const []),
  ];
}

/// Single comment or nested reply tile with like toggle and reply action.
class CommentTile extends StatelessWidget {
  final CommentEntry entry;
  final bool isReply;
  final bool isLiked;
  final VoidCallback onLike;
  final VoidCallback onReply;
  final VoidCallback? onTapAvatar;

  const CommentTile({
    super.key,
    required this.entry,
    required this.isReply,
    required this.isLiked,
    required this.onLike,
    required this.onReply,
    this.onTapAvatar,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final timeStr = entry.timestamp != null
        ? DateFormat('MMM d, h:mm a').format(entry.timestamp!.toDate())
        : '';

    return Padding(
      padding: EdgeInsets.fromLTRB(isReply ? 10 : 14, 5, 14, 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VibeAvatar(
            imageUrl: entry.profilePic,
            name: entry.username,
            radius: isReply ? 14 : 18,
            onTap: onTapAvatar,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                  decoration: BoxDecoration(
                    color: isReply
                        ? vibe.elevatedBg
                        : vibe.receivedBubble,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(6),
                      topRight: Radius.circular(16),
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                    border: isReply
                        ? Border.all(color: vibe.glassBorder, width: 0.8)
                        : null,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: onTapAvatar,
                              child: Text(
                                entry.username,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                  color: vibe.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          if (timeStr.isNotEmpty)
                            Text(
                              timeStr,
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                color: vibe.textSecondary,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      RichText(
                        text: TextSpan(
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            color: vibe.textPrimary,
                            height: 1.32,
                          ),
                          children: [
                            if (isReply &&
                                entry.replyToUsername != null &&
                                entry.replyToUsername!.isNotEmpty)
                              TextSpan(
                                text: '@${entry.replyToUsername} ',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: vibe.gradientStart,
                                ),
                              ),
                            TextSpan(text: entry.text),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 6, top: 4, bottom: 2),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: onLike,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isLiked
                                    ? Icons.thumb_up_alt_rounded
                                    : Icons.thumb_up_alt_outlined,
                                size: 14.5,
                                color: isLiked
                                    ? vibe.gradientStart
                                    : vibe.textSecondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                entry.likes.isNotEmpty
                                    ? '${entry.likes.length}'
                                    : 'Like',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  fontWeight: isLiked
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isLiked
                                      ? vibe.gradientStart
                                      : vibe.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      GestureDetector(
                        onTap: onReply,
                        behavior: HitTestBehavior.opaque,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 2),
                          child: Text(
                            'Reply',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: vibe.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
