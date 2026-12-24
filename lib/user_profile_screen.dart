// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/ChatScreen.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/services/vibe_service.dart';

/// Public profile screen showing any user's bio, post grid, friendship status,
/// direct message shortcut (respecting privacy/blocking), and Block/Report menu.
class UserProfileScreen extends StatefulWidget {
  final String userId;
  final String initialName;
  final String initialPic;

  const UserProfileScreen({
    super.key,
    required this.userId,
    this.initialName = '',
    this.initialPic = '',
  });

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final String? _myId = FirebaseAuth.instance.currentUser?.uid;
  String _myName = '';

  @override
  void initState() {
    super.initState();
    _loadMyName();
  }

  Future<void> _loadMyName() async {
    if (_myId == null) return;
    final doc =
        await FirebaseFirestore.instance.collection('Users').doc(_myId).get();
    if (!mounted) return;
    setState(() => _myName = doc.data()?['name'] as String? ?? '');
  }

  Future<void> _sendFriendRequest(String targetName) async {
    if (_myId == null) return;
    await FirebaseFirestore.instance.collection('Friends').add({
      'request_id': _myId,
      'receiver_id': widget.userId,
      'request_username': _myName,
      'receiver_username': targetName,
      'status': 'pending',
    });
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.success,
      content: Text('Friend request sent!'),
    ));
  }

  Future<void> _reportUser(String targetName) async {
    if (_myId == null) return;
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Report $targetName',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700)),
        children: [
          for (final r in [
            'Spam or scam',
            'Harassment or bullying',
            'Inappropriate content',
            'Impersonation',
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, r),
              child: Text(r, style: GoogleFonts.inter()),
            ),
        ],
      ),
    );
    if (reason == null) return;
    await VibeService.submitReport(
      reportedBy: _myId,
      targetType: 'user',
      targetId: widget.userId,
      targetOwnerId: widget.userId,
      reason: reason,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text('Report submitted. Thank you for keeping Vibe safe.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final isMe = _myId == widget.userId;

    return Scaffold(
      backgroundColor: vibe.scaffoldBg,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('Users')
            .doc(widget.userId)
            .snapshots(),
        builder: (context, userSnap) {
          final u = userSnap.data?.data() as Map<String, dynamic>? ?? {};
          final name = u['name'] as String? ?? widget.initialName;
          final pic = u['profilepic'] as String? ?? widget.initialPic;
          final bio = u['bio'] as String? ?? '';
          final showOnline = u['privacyShowOnline'] as bool? ?? true;
          final isOnline = showOnline && (u['isOnline'] as bool? ?? false);
          final whoCanMessage =
              u['privacyWhoCanMessage'] as String? ?? 'everyone';
          final theirBlocked =
              Set<String>.from((u['blockedUsers'] as List?) ?? []);

          return StreamBuilder<DocumentSnapshot>(
            stream: _myId != null
                ? FirebaseFirestore.instance
                    .collection('Users')
                    .doc(_myId)
                    .snapshots()
                : const Stream.empty(),
            builder: (context, mySnap) {
              final myData =
                  mySnap.data?.data() as Map<String, dynamic>? ?? {};
              final myBlocked =
                  Set<String>.from((myData['blockedUsers'] as List?) ?? []);
              final isBlockedByMe = myBlocked.contains(widget.userId);
              final blocksMe = _myId != null && theirBlocked.contains(_myId);

              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('Friends')
                    .snapshots(),
                builder: (context, friendSnap) {
                  bool isFriend = false;
                  bool isPending = false;
                  for (final d in friendSnap.data?.docs ?? []) {
                    final fd = d.data() as Map<String, dynamic>;
                    final r1 = fd['request_id'] as String? ?? '';
                    final r2 = fd['receiver_id'] as String? ?? '';
                    final st = fd['status'] as String? ?? '';
                    final matches = (r1 == _myId && r2 == widget.userId) ||
                        (r1 == widget.userId && r2 == _myId);
                    if (matches) {
                      if (st == 'accepted') isFriend = true;
                      if (st == 'pending') isPending = true;
                    }
                  }

                  final canMessage = !isMe &&
                      !isBlockedByMe &&
                      !blocksMe &&
                      (whoCanMessage == 'everyone' || isFriend);

                  return Column(
                    children: [
                      VibeHeader(
                        title: name.isNotEmpty ? name : 'Profile',
                        subtitle: isOnline ? 'Online now' : 'Vibe member',
                        actions: [
                          if (!isMe && _myId != null)
                            PopupMenuButton<String>(
                              icon: const Icon(Icons.more_vert,
                                  color: Colors.white),
                              onSelected: (val) async {
                                if (val == 'block') {
                                  if (isBlockedByMe) {
                                    await VibeService.unblockUser(
                                        _myId, widget.userId);
                                  } else {
                                    await VibeService.blockUser(
                                        _myId, widget.userId);
                                  }
                                } else if (val == 'report') {
                                  await _reportUser(name);
                                }
                              },
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                  value: 'block',
                                  child: Text(isBlockedByMe
                                      ? 'Unblock User'
                                      : 'Block User'),
                                ),
                                const PopupMenuItem(
                                  value: 'report',
                                  child: Text('Report User'),
                                ),
                              ],
                            ),
                        ],
                      ),
                      Expanded(
                        child: StreamBuilder<QuerySnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('MyPost')
                              .where('uid', isEqualTo: widget.userId)
                              .orderBy('timestamp', descending: true)
                              .snapshots(),
                          builder: (context, postsSnap) {
                            final posts = postsSnap.data?.docs ?? [];

                            return ListView(
                              padding: const EdgeInsets.all(16),
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: vibe.cardBg,
                                    borderRadius: BorderRadius.circular(22),
                                    border:
                                        Border.all(color: vibe.glassBorder),
                                    boxShadow: vibe.cardShadow,
                                  ),
                                  child: Column(
                                    children: [
                                      VibeAvatar(
                                        imageUrl: pic,
                                        name: name,
                                        radius: 44,
                                        showRing: true,
                                        isOnline: isOnline,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        name,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 21,
                                          fontWeight: FontWeight.w700,
                                          color: vibe.textPrimary,
                                        ),
                                      ),
                                      if (bio.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          bio,
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.inter(
                                            fontSize: 13.5,
                                            color: vibe.textSecondary,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 14),
                                      Text(
                                        '${posts.length} Posts',
                                        style: GoogleFonts.inter(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: vibe.gradientStart,
                                        ),
                                      ),
                                      if (!isMe && _myId != null) ...[
                                        const SizedBox(height: 16),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor: canMessage
                                                      ? vibe.gradientStart
                                                      : AppColors.mutedSlate,
                                                  foregroundColor: Colors.white,
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                  ),
                                                ),
                                                icon: const Icon(
                                                    Icons.chat_bubble_outline,
                                                    size: 18),
                                                label: Text(canMessage
                                                    ? 'Message'
                                                    : 'Restricted'),
                                                onPressed: canMessage
                                                    ? () => Navigator.push(
                                                          context,
                                                          SlidePageRoute(
                                                            page: ChatScreen(
                                                              friendId:
                                                                  widget.userId,
                                                              friendName: name,
                                                              myId: _myId,
                                                              myName: _myName,
                                                            ),
                                                          ),
                                                        )
                                                    : null,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: OutlinedButton.icon(
                                                style: OutlinedButton.styleFrom(
                                                  foregroundColor:
                                                      vibe.gradientStart,
                                                  side: BorderSide(
                                                      color:
                                                          vibe.gradientStart),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            12),
                                                  ),
                                                ),
                                                icon: Icon(
                                                  isFriend
                                                      ? Icons.check_circle
                                                      : (isPending
                                                          ? Icons.schedule
                                                          : Icons.person_add),
                                                  size: 18,
                                                ),
                                                label: Text(isFriend
                                                    ? 'Friends'
                                                    : (isPending
                                                        ? 'Pending'
                                                        : 'Connect')),
                                                onPressed:
                                                    (isFriend || isPending)
                                                        ? null
                                                        : () =>
                                                            _sendFriendRequest(
                                                                name),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 18),
                                Text(
                                  'Posts',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: vibe.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                if (posts.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 28),
                                    child: VibeEmptyState(
                                      icon: Icons.photo_library_outlined,
                                      title: 'No posts yet',
                                      subtitle: 'Photos shared will appear here.',
                                    ),
                                  )
                                else
                                  GridView.builder(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    gridDelegate:
                                        const SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      crossAxisSpacing: 6,
                                      mainAxisSpacing: 6,
                                    ),
                                    itemCount: posts.length,
                                    itemBuilder: (context, idx) {
                                      final pd = posts[idx].data()
                                          as Map<String, dynamic>;
                                      final imgs = resolvePostImages(pd);
                                      final img =
                                          imgs.isNotEmpty ? imgs.first : '';
                                      return GestureDetector(
                                        onTap: imgs.isNotEmpty
                                            ? () => Navigator.push(
                                                  context,
                                                  FadePageRoute(
                                                    page: _ProfileImagePreview(
                                                      images: imgs,
                                                      caption: pd['caption']
                                                              as String? ??
                                                          '',
                                                    ),
                                                  ),
                                                )
                                            : null,
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              child: img.isNotEmpty
                                                  ? Image.network(img,
                                                      fit: BoxFit.cover)
                                                  : Container(
                                                      color: vibe.elevatedBg,
                                                      child: Icon(Icons.image,
                                                          color: vibe.textHint),
                                                    ),
                                            ),
                                            if (imgs.length > 1)
                                              Positioned(
                                                top: 6,
                                                right: 6,
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.all(3),
                                                  decoration: BoxDecoration(
                                                    color: Colors.black
                                                        .withValues(alpha: 0.55),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: const Icon(
                                                    Icons.collections_rounded,
                                                    size: 13,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _ProfileImagePreview extends StatefulWidget {
  final List<String> images;
  final String caption;

  const _ProfileImagePreview({required this.images, required this.caption});

  @override
  State<_ProfileImagePreview> createState() => _ProfileImagePreviewState();
}

class _ProfileImagePreviewState extends State<_ProfileImagePreview> {
  int _page = 0;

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
                '${_page + 1} / ${widget.images.length}',
                style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600),
              )
            : null,
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            itemCount: widget.images.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, idx) => Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: Image.network(widget.images[idx], fit: BoxFit.contain),
              ),
            ),
          ),
          if (widget.caption.isNotEmpty)
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  widget.caption,
                  style: const TextStyle(color: Colors.white, fontSize: 13.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
