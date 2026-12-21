// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:my_project1/ChatScreen.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/FriendListScreen.dart';
import 'package:my_project1/GroupListScreen.dart';

/// Inbox screen — lists the most recent message per conversation plus
/// direct access to Group Chats and a live search filter.
class MessgaeScreenPage extends StatefulWidget {
  final User? user;

  const MessgaeScreenPage({super.key, required this.user});

  @override
  State<MessgaeScreenPage> createState() => _MessgaeScreenPageScreenState();
}

class _MessgaeScreenPageScreenState extends State<MessgaeScreenPage> {
  final TextEditingController _searchController = TextEditingController();
  String? _loggedUsername;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadUsername();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsername() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(widget.user!.uid)
          .get();
      if (!mounted) return;
      setState(() => _loggedUsername = doc.data()?['name'] as String? ?? '');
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
              title: 'Messages',
              subtitle: _loggedUsername != null && _loggedUsername!.isNotEmpty
                  ? 'Hi, $_loggedUsername 👋'
                  : 'Real-time conversations',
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
                    hintText: 'Search chats…',
                    hintStyle: GoogleFonts.poppins(
                        color: Colors.white70, fontSize: 13),
                    prefixIcon: const Icon(Icons.search_rounded,
                        color: Colors.white70, size: 20),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded,
                                color: Colors.white70, size: 18),
                            onPressed: _searchController.clear,
                          )
                        : null,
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

            // Groups entry banner
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
              child: Vibe3DTiltCard(
                maxTilt: 0.025,
                borderRadius: BorderRadius.circular(16),
                child: GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    SlidePageRoute(page: GroupListScreen(user: widget.user)),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: vibe.cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: vibe.glassBorder),
                      boxShadow: vibe.cardShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            gradient: vibe.diagonalGradient,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.groups_rounded,
                              color: Colors.white, size: 21),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Group Chats',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: vibe.textPrimary,
                                ),
                              ),
                              Text(
                                'Hang out with multiple friends',
                                style: GoogleFonts.poppins(
                                  fontSize: 11.5,
                                  color: vibe.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded,
                            color: vibe.textSecondary, size: 22),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Direct Messages',
                  style: GoogleFonts.outfit(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: vibe.textSecondary,
                  ),
                ),
              ),
            ),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('chats')
                    .where('participants', arrayContains: widget.user!.uid)
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const VibeEmptyState(
                      icon: Icons.error_outline_rounded,
                      title: 'Failed to load chats',
                      subtitle: 'Please check your connection and try again.',
                    );
                  }
                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return const VibeEmptyState(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'No chats yet',
                      subtitle: 'Tap the compose button below to start chatting!',
                    );
                  }

                  final chats = snapshot.data!.docs;
                  final Map<String, Map<String, dynamic>> latestChats = {};

                  for (final chat in chats) {
                    final data = chat.data() as Map<String, dynamic>;
                    final timestamp = data['timestamp'];
                    if (timestamp == null) continue;
                    final String friendId = data['senderId'] == widget.user!.uid
                        ? data['receiverId'] as String
                        : data['senderId'] as String;
                    final existing = latestChats[friendId];
                    if (existing == null ||
                        (timestamp as Timestamp).toDate().isAfter(
                            (existing['timestamp'] as Timestamp).toDate())) {
                      latestChats[friendId] = data;
                    }
                  }

                  final sortedChats = latestChats.values.toList()
                    ..sort((a, b) => (b['timestamp'] as Timestamp)
                        .compareTo(a['timestamp'] as Timestamp));

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 90),
                    itemCount: sortedChats.length,
                    itemBuilder: (context, index) {
                      final chat = sortedChats[index];
                      final String friendId =
                          chat['senderId'] == widget.user!.uid
                              ? chat['receiverId'] as String
                              : chat['senderId'] as String;

                      return FutureBuilder<DocumentSnapshot>(
                        future: FirebaseFirestore.instance
                            .collection('Users')
                            .doc(friendId)
                            .get(),
                        builder: (context, userSnapshot) {
                          if (userSnapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const SizedBox.shrink();
                          }
                          final userData = userSnapshot.data?.data()
                              as Map<String, dynamic>?;
                          if (userData == null) {
                            return const SizedBox.shrink();
                          }

                          final profilePic =
                              userData['profilepic'] as String? ?? '';
                          final friendName =
                              userData['name'] as String? ?? '';
                          if (_query.isNotEmpty &&
                              !friendName.toLowerCase().contains(_query)) {
                            return const SizedBox.shrink();
                          }

                          final isOnline =
                              userData['isOnline'] as bool? ?? false;
                          final latestMessage = chat['type'] == 'image'
                              ? '📷 Photo'
                              : (chat['message'] as String? ?? '');
                          final timestamp = chat['timestamp'] as Timestamp;
                          final time =
                              DateFormat('h:mm a').format(timestamp.toDate());

                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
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
                                  page: ChatScreen(
                                    friendId: friendId,
                                    friendName: friendName,
                                    myId: widget.user!.uid,
                                    myName: _loggedUsername ?? '',
                                  ),
                                ),
                              ),
                              leading: VibeAvatar(
                                imageUrl: profilePic,
                                name: friendName,
                                radius: 25,
                                showRing: isOnline,
                                isOnline: isOnline,
                              ),
                              title: Text(
                                friendName,
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: vibe.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                latestMessage,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 12,
                                  color: vibe.textSecondary,
                                ),
                              ),
                              trailing: Text(
                                time,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: vibe.textSecondary,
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
              page: FriendListScreen(
                myId: widget.user!.uid,
                myName: _loggedUsername ?? '',
              ),
            ),
          ),
          child: const Icon(Icons.edit_outlined, color: Colors.white),
        ),
      ),
    );
  }
}
