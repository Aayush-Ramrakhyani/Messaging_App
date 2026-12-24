// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/services/vibe_service.dart';
import 'package:my_project1/shared_media_screen.dart';
import 'package:my_project1/user_profile_screen.dart';

/// Group Info & Admin controls screen:
/// rename group, mute/unmute notifications, view/add/remove members,
/// promote/demote admins, view pinned message, and leave group.
class GroupInfoScreen extends StatefulWidget {
  final String groupId;
  final String initialGroupName;
  final String myId;

  const GroupInfoScreen({
    super.key,
    required this.groupId,
    required this.initialGroupName,
    required this.myId,
  });

  @override
  State<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends State<GroupInfoScreen> {
  Future<void> _renameGroup(String currentName) async {
    final controller = TextEditingController(text: currentName);
    final vibe = context.vibe;
    final newName = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: vibe.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Rename Group',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            color: vibe.textPrimary,
          ),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: GoogleFonts.inter(color: vibe.textPrimary),
          decoration: const InputDecoration(hintText: 'Group name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: vibe.gradientStart,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              final trimmed = controller.text.trim();
              if (trimmed.isNotEmpty) Navigator.pop(ctx, trimmed);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (newName != null && newName != currentName) {
      await VibeService.renameGroup(widget.groupId, newName);
    }
  }

  Future<void> _showAddMembersSheet(List<String> currentMembers) async {
    final db = FirebaseFirestore.instance;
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
    ]);

    final friendIds = <String>{
      ...results[0].docs.map((d) => d['receiver_id'] as String),
      ...results[1].docs.map((d) => d['request_id'] as String),
    }..removeAll(currentMembers);

    final userDocs = await Future.wait(
      friendIds.map((id) => db.collection('Users').doc(id).get()),
    );
    final candidates = userDocs
        .where((d) => d.exists)
        .map((d) => {'id': d.id, ...d.data()!})
        .toList();

    if (!mounted) return;
    final vibe = context.vibe;
    final selected = <String>{};

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: vibe.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: vibe.textHint.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Add Friends to Group',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: vibe.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                if (candidates.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'All of your friends are already in this group.',
                      style: GoogleFonts.inter(color: vibe.textSecondary),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: candidates.length,
                      itemBuilder: (_, idx) {
                        final f = candidates[idx];
                        final id = f['id'] as String;
                        final name = f['name'] as String? ?? 'Friend';
                        final pic = f['profilepic'] as String? ?? '';
                        final isPicked = selected.contains(id);

                        return CheckboxListTile(
                          value: isPicked,
                          activeColor: vibe.gradientStart,
                          secondary:
                              VibeAvatar(imageUrl: pic, name: name, radius: 20),
                          title: Text(
                            name,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              color: vibe.textPrimary,
                            ),
                          ),
                          onChanged: (v) => setModalState(() {
                            if (v == true) {
                              selected.add(id);
                            } else {
                              selected.remove(id);
                            }
                          }),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 12),
                if (candidates.isNotEmpty)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: vibe.gradientStart,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: selected.isEmpty
                          ? null
                          : () async {
                              await VibeService.addGroupMembers(
                                  widget.groupId, selected.toList());
                              if (!ctx.mounted) return;
                              Navigator.pop(ctx);
                            },
                      child: Text('Add (${selected.length})'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLeaveGroup(String groupName) async {
    final vibe = context.vibe;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: vibe.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Leave "$groupName"?',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            color: vibe.textPrimary,
          ),
        ),
        content: Text(
          'You will no longer receive messages from this group.',
          style: GoogleFonts.inter(color: vibe.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await VibeService.leaveGroup(widget.groupId, widget.myId);
    if (!mounted) return;
    // Pop GroupInfoScreen and GroupChatScreen back to the GroupListScreen
    Navigator.of(context)
      ..pop()
      ..pop();
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Scaffold(
      backgroundColor: vibe.scaffoldBg,
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('groups')
            .doc(widget.groupId)
            .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data?.data() as Map<String, dynamic>?;
          if (data == null) {
            return const Column(
              children: [
                VibeHeader(title: 'Group Info'),
                Expanded(
                  child: VibeEmptyState(
                    icon: Icons.group_off_rounded,
                    title: 'Group not found',
                    subtitle: 'This group may have been deleted.',
                  ),
                ),
              ],
            );
          }

          final groupName =
              data['name'] as String? ?? widget.initialGroupName;
          final createdBy = data['createdBy'] as String? ?? '';
          final admins = List<String>.from((data['admins'] as List?) ?? []);
          final members = List<String>.from((data['members'] as List?) ?? []);
          final mutedBy = List<String>.from((data['mutedBy'] as List?) ?? []);
          final isMuted = mutedBy.contains(widget.myId);
          final isAdmin =
              widget.myId == createdBy || admins.contains(widget.myId);

          return Column(
            children: [
              VibeHeader(
                title: 'Group Info',
                subtitle: '${members.length} members',
                actions: [
                  if (isAdmin)
                    IconButton(
                      tooltip: 'Rename Group',
                      icon: const Icon(Icons.edit_outlined, color: Colors.white),
                      onPressed: () => _renameGroup(groupName),
                    ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Hero group badge
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: vibe.cardBg,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: vibe.glassBorder),
                        boxShadow: vibe.cardShadow,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              gradient: vibe.diagonalGradient,
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: vibe.buttonShadow,
                            ),
                            child: Center(
                              child: Text(
                                groupName.isNotEmpty
                                    ? groupName[0].toUpperCase()
                                    : 'G',
                                style: GoogleFonts.plusJakartaSans(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            groupName,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: vibe.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${members.length} members · ${isAdmin ? "Admin" : "Member"}',
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              color: vibe.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Mute notifications toggle
                    Container(
                      decoration: BoxDecoration(
                        color: vibe.cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: vibe.glassBorder),
                        boxShadow: vibe.cardShadow,
                      ),
                      child: SwitchListTile(
                        secondary: Icon(
                          isMuted
                              ? Icons.notifications_off_outlined
                              : Icons.notifications_active_outlined,
                          color: vibe.gradientStart,
                        ),
                        title: Text(
                          'Mute Notifications',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: vibe.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          isMuted ? 'Notifications paused' : 'Alerts enabled',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: vibe.textSecondary,
                          ),
                        ),
                        value: isMuted,
                        activeThumbColor: vibe.gradientStart,
                        onChanged: (_) => VibeService.toggleMuteGroup(
                          widget.groupId,
                          widget.myId,
                          isMuted,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Shared Media & Links shortcut
                    Container(
                      decoration: BoxDecoration(
                        color: vibe.cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: vibe.glassBorder),
                        boxShadow: vibe.cardShadow,
                      ),
                      child: ListTile(
                        leading: Icon(Icons.photo_library_outlined,
                            color: vibe.gradientStart),
                        title: Text(
                          'Shared Media & Links',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: vibe.textPrimary,
                          ),
                        ),
                        subtitle: Text(
                          'View all photos and URLs in this group',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: vibe.textSecondary,
                          ),
                        ),
                        trailing: Icon(Icons.chevron_right_rounded,
                            color: vibe.textSecondary),
                        onTap: () => Navigator.push(
                          context,
                          SlidePageRoute(
                            page: SharedMediaScreen.group(
                              title: groupName,
                              groupId: widget.groupId,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Members header + Add button
                    Row(
                      children: [
                        Text(
                          'Members (${members.length})',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: vibe.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        if (isAdmin)
                          TextButton.icon(
                            onPressed: () => _showAddMembersSheet(members),
                            icon: Icon(Icons.person_add_alt_1_rounded,
                                size: 18, color: vibe.gradientStart),
                            label: Text(
                              'Add',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                color: vibe.gradientStart,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Member tiles
                    ...members.map((memberId) {
                      return FutureBuilder<DocumentSnapshot>(
                        future: FirebaseFirestore.instance
                            .collection('Users')
                            .doc(memberId)
                            .get(),
                        builder: (context, uSnap) {
                          final u =
                              uSnap.data?.data() as Map<String, dynamic>?;
                          final name = u?['name'] as String? ?? 'Member';
                          final pic = u?['profilepic'] as String? ?? '';
                          final showOnline =
                              u?['privacyShowOnline'] as bool? ?? true;
                          final isOnline =
                              showOnline && (u?['isOnline'] as bool? ?? false);
                          final memberIsAdmin = memberId == createdBy ||
                              admins.contains(memberId);
                          final isSelf = memberId == widget.myId;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: vibe.cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: vibe.glassBorder),
                            ),
                            child: ListTile(
                              onTap: () => Navigator.push(
                                context,
                                SlidePageRoute(
                                  page: UserProfileScreen(
                                    userId: memberId,
                                    initialName: name,
                                    initialPic: pic,
                                  ),
                                ),
                              ),
                              leading: VibeAvatar(
                                imageUrl: pic,
                                name: name,
                                radius: 21,
                                isOnline: isOnline,
                              ),
                              title: Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      isSelf ? '$name (You)' : name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                        color: vibe.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (memberIsAdmin) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: vibe.gradientStart
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'Admin',
                                        style: GoogleFonts.inter(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: vibe.gradientStart,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              trailing: (isAdmin &&
                                      !isSelf &&
                                      memberId != createdBy)
                                  ? PopupMenuButton<String>(
                                      color: vibe.cardBg,
                                      onSelected: (choice) async {
                                        if (choice == 'admin') {
                                          await VibeService.toggleGroupAdmin(
                                            widget.groupId,
                                            memberId,
                                            admins.contains(memberId),
                                          );
                                        } else if (choice == 'remove') {
                                          await VibeService.removeGroupMember(
                                            widget.groupId,
                                            memberId,
                                          );
                                        }
                                      },
                                      itemBuilder: (_) => [
                                        PopupMenuItem(
                                          value: 'admin',
                                          child: Text(admins.contains(memberId)
                                              ? 'Remove Admin'
                                              : 'Make Admin'),
                                        ),
                                        const PopupMenuItem(
                                          value: 'remove',
                                          child: Text('Remove from Group'),
                                        ),
                                      ],
                                    )
                                  : null,
                            ),
                          );
                        },
                      );
                    }),

                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.exit_to_app_rounded),
                      label: const Text('Leave Group'),
                      onPressed: () => _confirmLeaveGroup(groupName),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
