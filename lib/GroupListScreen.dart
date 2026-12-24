// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:my_project1/CreateGroupScreen.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/GroupChatScreen.dart';

/// Lists all groups the current user belongs to, ordered by most recent activity.
class GroupListScreen extends StatefulWidget {
  final User? user;
  const GroupListScreen({super.key, required this.user});

  @override
  State<GroupListScreen> createState() => _GroupListScreenState();
}

class _GroupListScreenState extends State<GroupListScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _myName = '';
  String _myPic = '';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadMyProfile();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadMyProfile() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(widget.user!.uid)
          .get();
      if (!mounted) return;
      setState(() {
        _myName = doc.data()?['name'] as String? ?? '';
        _myPic = doc.data()?['profilepic'] as String? ?? '';
      });
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Scaffold(
      backgroundColor: vibe.scaffoldBg,
      body: Column(
        children: [
          VibeHeader(
            title: 'Group Chats',
            subtitle: 'Stay connected with everyone',
            bottom: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.24),
                ),
              ),
              child: TextField(
                controller: _searchController,
                style: GoogleFonts.inter(color: Colors.white, fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'Search groups…',
                  hintStyle:
                      GoogleFonts.inter(color: Colors.white70, fontSize: 13),
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: Colors.white70, size: 20),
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
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('groups')
                  .where('members', arrayContains: widget.user!.uid)
                  .orderBy('lastMessageTime', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const VibeEmptyState(
                    icon: Icons.groups_outlined,
                    title: 'No groups yet',
                    subtitle: 'Tap + below to start a group conversation!',
                  );
                }

                final groups = snapshot.data!.docs.where((doc) {
                  if (_query.isEmpty) return true;
                  final data = doc.data() as Map<String, dynamic>;
                  final name = (data['name'] as String? ?? '').toLowerCase();
                  return name.contains(_query);
                }).toList();

                if (groups.isEmpty) {
                  return const VibeEmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No matching groups',
                    subtitle: 'Try a different group name.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.only(top: 10, bottom: 96),
                  itemCount: groups.length,
                  itemBuilder: (context, index) {
                    final data = groups[index].data() as Map<String, dynamic>;
                    final groupId = groups[index].id;
                    final groupName = data['name'] as String? ?? '';
                    final lastMessage = data['lastMessage'] as String? ?? '';
                    final lastSender =
                        data['lastSenderName'] as String? ?? '';
                    final lastTime = data['lastMessageTime'] as Timestamp?;
                    final memberCount =
                        (data['members'] as List?)?.length ?? 0;
                    final mutedBy =
                        List<String>.from((data['mutedBy'] as List?) ?? []);
                    final isMuted = mutedBy.contains(widget.user!.uid);
                    final unreadMap = (data['unreadCounts'] as Map?) ?? {};
                    final unreadCount =
                        (unreadMap[widget.user!.uid] as num?)?.toInt() ?? 0;

                    final timeStr = lastTime != null
                        ? DateFormat('h:mm a').format(lastTime.toDate())
                        : '';

                    return Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 4.5),
                      decoration: BoxDecoration(
                        color: vibe.cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: unreadCount > 0
                              ? vibe.gradientStart.withValues(alpha: 0.35)
                              : vibe.glassBorder,
                        ),
                        boxShadow: vibe.cardShadow,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: () => Navigator.push(
                          context,
                          SlidePageRoute(
                            page: GroupChatScreen(
                              groupId: groupId,
                              groupName: groupName,
                              myId: widget.user!.uid,
                              myName: _myName,
                              myPic: _myPic,
                            ),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  gradient: vibe.diagonalGradient,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: vibe.buttonShadow,
                                ),
                                child: Center(
                                  child: Text(
                                    groupName.isNotEmpty
                                        ? groupName[0].toUpperCase()
                                        : 'G',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: Colors.white,
                                      fontSize: 19,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            groupName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                              fontWeight: unreadCount > 0
                                                  ? FontWeight.w700
                                                  : FontWeight.w600,
                                              fontSize: 15,
                                              color: vibe.textPrimary,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          timeStr,
                                          style: GoogleFonts.inter(
                                            fontSize: 11.5,
                                            color: unreadCount > 0
                                                ? vibe.gradientStart
                                                : vibe.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            lastSender.isNotEmpty
                                                ? '$lastSender: $lastMessage'
                                                : lastMessage,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              fontWeight: unreadCount > 0
                                                  ? FontWeight.w600
                                                  : FontWeight.w400,
                                              color: unreadCount > 0
                                                  ? vibe.textPrimary
                                                  : vibe.textSecondary,
                                            ),
                                          ),
                                        ),
                                        if (isMuted) ...[
                                          const SizedBox(width: 6),
                                          Icon(
                                            Icons.notifications_off_outlined,
                                            size: 14,
                                            color: vibe.textHint,
                                          ),
                                        ],
                                        if (unreadCount > 0) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 7, vertical: 2),
                                            decoration: BoxDecoration(
                                              gradient: vibe.primaryGradient,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              unreadCount > 99
                                                  ? '99+'
                                                  : '$unreadCount',
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ] else ...[
                                          const SizedBox(width: 6),
                                          Text(
                                            '$memberCount',
                                            style: GoogleFonts.inter(
                                              fontSize: 11,
                                              color: vibe.textHint,
                                            ),
                                          ),
                                          Icon(Icons.person_outline_rounded,
                                              size: 13, color: vibe.textHint),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                        .animate(
                            delay: Duration(
                                milliseconds: (index * 40).clamp(0, 280)))
                        .fadeIn(duration: 240.ms);
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: vibe.primaryGradient,
          shape: BoxShape.circle,
          boxShadow: vibe.buttonShadow,
        ),
        child: FloatingActionButton(
          backgroundColor: Colors.transparent,
          elevation: 0,
          onPressed: () => Navigator.push(
            context,
            SlidePageRoute(
              page: CreateGroupScreen(
                myId: widget.user!.uid,
                myName: _myName,
              ),
            ),
          ),
          child: const Icon(Icons.group_add_outlined, color: Colors.white),
        ),
      ),
    );
  }
}
