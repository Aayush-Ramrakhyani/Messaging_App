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
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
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
      body: AuroraBackground(
        topIntensity: 0.55,
        animate: false,
        child: Column(
          children: [
            VibeHeader(
              title: 'Group Chats',
              subtitle: 'Stay connected with everyone',
              bottom: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                  ),
                ),
                child: TextField(
                  controller: _searchController,
                  style:
                      GoogleFonts.poppins(color: Colors.white, fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: 'Search groups…',
                    hintStyle: GoogleFonts.poppins(
                        color: Colors.white70, fontSize: 13),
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
                    final name =
                        (data['name'] as String? ?? '').toLowerCase();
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
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 90),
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

                      final timeStr = lastTime != null
                          ? DateFormat('h:mm a').format(lastTime.toDate())
                          : '';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Vibe3DTiltCard(
                          maxTilt: 0.025,
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            decoration: BoxDecoration(
                              color: vibe.cardBg,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: vibe.glassBorder),
                              boxShadow: vibe.cardShadow,
                            ),
                            child: ListTile(
                              contentPadding:
                                  const EdgeInsets.fromLTRB(12, 8, 12, 8),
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
                              leading: Container(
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
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 20,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      groupName,
                                      style: GoogleFonts.poppins(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                        color: vibe.textPrimary,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$memberCount members',
                                    style: GoogleFonts.poppins(
                                      fontSize: 11,
                                      color: vibe.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Text(
                                lastSender.isNotEmpty
                                    ? '$lastSender: $lastMessage'
                                    : lastMessage,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: vibe.textSecondary,
                                ),
                              ),
                              trailing: Text(
                                timeStr,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: vibe.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: (index * 45).clamp(0, 320)))
                          .fadeIn(duration: 280.ms)
                          .slideX(begin: 0.06, curve: Curves.easeOutCubic);
                    },
                  );
                },
              ),
            ),
          ],
        ),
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
