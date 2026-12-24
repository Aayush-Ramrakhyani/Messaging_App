// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/services/vibe_service.dart';

/// Opens a modal bottom sheet allowing the user to forward a post directly into
/// any accepted friend DM or group conversation.
Future<void> showForwardPostSheet(
  BuildContext context, {
  required String myId,
  required String myName,
  required String myPic,
  required String postId,
  required String postPic,
  required String postCaption,
  required String postAuthor,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ForwardPostSheet(
      myId: myId,
      myName: myName,
      myPic: myPic,
      postId: postId,
      postPic: postPic,
      postCaption: postCaption,
      postAuthor: postAuthor,
    ),
  );
}

class _ForwardPostSheet extends StatefulWidget {
  final String myId;
  final String myName;
  final String myPic;
  final String postId;
  final String postPic;
  final String postCaption;
  final String postAuthor;

  const _ForwardPostSheet({
    required this.myId,
    required this.myName,
    required this.myPic,
    required this.postId,
    required this.postPic,
    required this.postCaption,
    required this.postAuthor,
  });

  @override
  State<_ForwardPostSheet> createState() => _ForwardPostSheetState();
}

class _ForwardPostSheetState extends State<_ForwardPostSheet> {
  final Set<String> _sentTargets = {};
  List<Map<String, dynamic>> _friends = [];
  List<QueryDocumentSnapshot> _groups = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadTargets();
  }

  Future<void> _loadTargets() async {
    final db = FirebaseFirestore.instance;
    try {
      final results = await Future.wait([
        db
            .collection('Friends')
            .where('request_id', isEqualTo: widget.myId)
            .where('status', isEqualTo: 'accepted')
            .get(),
        db
            .collection('Friends')
            .where('receiver_id', isEqualTo: widget.myId)
            .where('status', isEqualTo: 'accepted')
            .get(),
        db
            .collection('groups')
            .where('members', arrayContains: widget.myId)
            .get(),
      ]);

      final friendIds = <String>{
        ...results[0].docs.map((d) => d['receiver_id'] as String),
        ...results[1].docs.map((d) => d['request_id'] as String),
      };

      final friendDocs = await Future.wait(
        friendIds.map((id) => db.collection('Users').doc(id).get()),
      );

      if (!mounted) return;
      setState(() {
        _friends = friendDocs
            .where((d) => d.exists)
            .map((d) => {'id': d.id, ...d.data()!})
            .toList();
        _groups = results[2].docs;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _sendToFriend(String friendId) async {
    if (_sentTargets.contains('u_$friendId')) return;
    setState(() => _sentTargets.add('u_$friendId'));
    await VibeService.sendDirectMessage(
      myId: widget.myId,
      myName: widget.myName,
      friendId: friendId,
      text: widget.postCaption,
      type: 'post',
      sharedPostId: widget.postId,
      sharedPostPic: widget.postPic,
      sharedPostCaption: widget.postCaption,
      sharedPostAuthor: widget.postAuthor,
    );
  }

  Future<void> _sendToGroup(String groupId, List<String> memberIds) async {
    if (_sentTargets.contains('g_$groupId')) return;
    setState(() => _sentTargets.add('g_$groupId'));
    await VibeService.sendGroupMessage(
      groupId: groupId,
      myId: widget.myId,
      myName: widget.myName,
      myPic: widget.myPic,
      memberIds: memberIds,
      text: widget.postCaption,
      type: 'post',
      sharedPostId: widget.postId,
      sharedPostPic: widget.postPic,
      sharedPostCaption: widget.postCaption,
      sharedPostAuthor: widget.postAuthor,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.4,
      maxChildSize: 0.88,
      expand: false,
      builder: (_, controller) => Container(
        decoration: BoxDecoration(
          color: vibe.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border.all(color: vibe.glassBorder),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: vibe.textHint.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
              child: Row(
                children: [
                  Text(
                    'Send Post to Chat',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: vibe.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: vibe.textSecondary),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: vibe.divider),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : (_friends.isEmpty && _groups.isEmpty)
                      ? const VibeEmptyState(
                          icon: Icons.send_outlined,
                          title: 'No chats available',
                          subtitle: 'Add friends or join a group to share posts.',
                        )
                      : ListView(
                          controller: controller,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          children: [
                            if (_friends.isNotEmpty) ...[
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  'Friends',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: vibe.textSecondary,
                                  ),
                                ),
                              ),
                              ..._friends.map((f) {
                                final id = f['id'] as String;
                                final name = f['name'] as String? ?? 'Friend';
                                final pic = f['profilepic'] as String? ?? '';
                                final sent = _sentTargets.contains('u_$id');

                                return ListTile(
                                  contentPadding:
                                      const EdgeInsets.symmetric(vertical: 2),
                                  leading: VibeAvatar(
                                      imageUrl: pic, name: name, radius: 21),
                                  title: Text(name,
                                      style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w600,
                                          color: vibe.textPrimary)),
                                  trailing: _SendChip(
                                    sent: sent,
                                    onTap: () => _sendToFriend(id),
                                  ),
                                );
                              }),
                            ],
                            if (_groups.isNotEmpty) ...[
                              Padding(
                                padding:
                                    const EdgeInsets.only(top: 12, bottom: 8),
                                child: Text(
                                  'Groups',
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: vibe.textSecondary,
                                  ),
                                ),
                              ),
                              ..._groups.map((g) {
                                final data = g.data() as Map<String, dynamic>;
                                final name = data['name'] as String? ?? 'Group';
                                final sent = _sentTargets.contains('g_${g.id}');

                                return ListTile(
                                  contentPadding:
                                      const EdgeInsets.symmetric(vertical: 2),
                                  leading: Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      gradient: vibe.diagonalGradient,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Center(
                                      child: Text(
                                        name.isNotEmpty
                                            ? name[0].toUpperCase()
                                            : 'G',
                                        style: GoogleFonts.plusJakartaSans(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  title: Text(name,
                                      style: GoogleFonts.inter(
                                          fontWeight: FontWeight.w600,
                                          color: vibe.textPrimary)),
                                  trailing: _SendChip(
                                    sent: sent,
                                    onTap: () => _sendToGroup(
                                      g.id,
                                      ((data['members'] as List?) ?? [])
                                          .map((e) => e.toString())
                                          .toList(),
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ],
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SendChip extends StatelessWidget {
  final bool sent;
  final VoidCallback onTap;

  const _SendChip({required this.sent, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    return GestureDetector(
      onTap: sent ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          gradient: sent ? null : vibe.primaryGradient,
          color: sent ? AppColors.mutedSlate.withValues(alpha: 0.2) : null,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          sent ? 'Sent' : 'Send',
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: sent ? vibe.textSecondary : Colors.white,
          ),
        ),
      ),
    );
  }
}
