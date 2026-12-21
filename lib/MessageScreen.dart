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
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/FriendListScreen.dart';
import 'package:my_project1/GroupListScreen.dart';

/// Telegram/Signal-inspired inbox screen — clean search pill, pinned Group Chats
/// row, and airy direct message rows separated by hairline dividers.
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
      backgroundColor: vibe.scaffoldBg,
      body: Column(
        children: [
          VibeHeader(
            title: 'Messages',
            subtitle: _loggedUsername != null && _loggedUsername!.isNotEmpty
                ? 'Signed in as $_loggedUsername'
                : 'Direct & group conversations',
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
                  hintText: 'Search chats…',
                  hintStyle:
                      GoogleFonts.inter(color: Colors.white70, fontSize: 13),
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

          // Pinned Group Chats row (Telegram folder style)
          InkWell(
            onTap: () => Navigator.push(
              context,
              SlidePageRoute(page: GroupListScreen(user: widget.user)),
            ),
            child: Container(
              color: vibe.cardBg,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: vibe.gradientStart.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(Icons.groups_rounded,
                        color: vibe.gradientStart, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Group Chats',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                            color: vibe.textPrimary,
                          ),
                        ),
                        Text(
                          'View all your group rooms',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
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
          Divider(height: 1, color: vibe.divider),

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
                  padding: const EdgeInsets.only(bottom: 90),
                  itemCount: sortedChats.length,
                  itemBuilder: (context, index) {
                    final chat = sortedChats[index];
                    final String friendId = chat['senderId'] == widget.user!.uid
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
                        final friendName = userData['name'] as String? ?? '';
                        if (_query.isNotEmpty &&
                            !friendName.toLowerCase().contains(_query)) {
                          return const SizedBox.shrink();
                        }

                        final isOnline = userData['isOnline'] as bool? ?? false;
                        final latestMessage = chat['type'] == 'image'
                            ? '📷 Photo'
                            : (chat['message'] as String? ?? '');
                        final timestamp = chat['timestamp'] as Timestamp;
                        final time =
                            DateFormat('h:mm a').format(timestamp.toDate());

                        return Column(
                          children: [
                            InkWell(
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
                              child: Container(
                                color: vibe.cardBg,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 13),
                                child: Row(
                                  children: [
                                    VibeAvatar(
                                      imageUrl: profilePic,
                                      name: friendName,
                                      radius: 25,
                                      showRing: isOnline,
                                      isOnline: isOnline,
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  friendName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: GoogleFonts.inter(
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 15,
                                                    color: vibe.textPrimary,
                                                  ),
                                                ),
                                              ),
                                              Text(
                                                time,
                                                style: GoogleFonts.inter(
                                                  fontSize: 11.5,
                                                  color: vibe.textSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            latestMessage,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              color: vibe.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Divider(
                              height: 1,
                              indent: 78,
                              color: vibe.divider,
                            ),
                          ],
                        )
                            .animate(
                                delay: Duration(
                                    milliseconds: (index * 40).clamp(0, 280)))
                            .fadeIn(duration: 240.ms);
                      },
                    );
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
