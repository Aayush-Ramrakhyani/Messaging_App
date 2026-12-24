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
import 'package:my_project1/services/vibe_service.dart';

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
    if (widget.user != null) {
      VibeService.syncLegacyConversations(widget.user!.uid).catchError((_) {});
    }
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

          // Pinned Group Chats entry card
          Container(
            margin: const EdgeInsets.fromLTRB(14, 12, 14, 6),
            decoration: BoxDecoration(
              color: vibe.cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: vibe.glassBorder),
              boxShadow: vibe.cardShadow,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.push(
                context,
                SlidePageRoute(page: GroupListScreen(user: widget.user)),
              ),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: vibe.diagonalGradient,
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: vibe.buttonShadow,
                      ),
                      child: const Icon(Icons.groups_rounded,
                          color: Colors.white, size: 22),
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
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('groups')
                        .where('members', arrayContains: widget.user!.uid)
                        .snapshots(),
                    builder: (context, gSnap) {
                      int groupUnread = 0;
                      for (final g in gSnap.data?.docs ?? []) {
                        final gd = g.data() as Map<String, dynamic>;
                        final unreadMap = (gd['unreadCounts'] as Map?) ?? {};
                        groupUnread +=
                            (unreadMap[widget.user!.uid] as num?)?.toInt() ?? 0;
                      }
                      if (groupUnread <= 0) {
                        return const SizedBox.shrink();
                      }
                      return Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          gradient: vibe.primaryGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          groupUnread > 99 ? '99+' : '$groupUnread',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    },
                  ),
                  Icon(Icons.chevron_right_rounded,
                      color: vibe.textSecondary, size: 22),
                ],
              ),
            ),
            ),
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('conversations')
                  .where('participants', arrayContains: widget.user!.uid)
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
                final convDocs = List<QueryDocumentSnapshot>.from(
                    snapshot.data?.docs ?? []);
                if (convDocs.isEmpty) {
                  return const VibeEmptyState(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'No chats yet',
                    subtitle: 'Tap the compose button below to start chatting!',
                  );
                }

                convDocs.sort((a, b) {
                  final ta = (a.data()
                      as Map<String, dynamic>)['lastMessageTime'] as Timestamp?;
                  final tb = (b.data()
                      as Map<String, dynamic>)['lastMessageTime'] as Timestamp?;
                  if (ta == null && tb == null) return 0;
                  if (ta == null) return 1;
                  if (tb == null) return -1;
                  return tb.compareTo(ta);
                });

                return ListView.builder(
                  padding: const EdgeInsets.only(top: 4, bottom: 96),
                  itemCount: convDocs.length,
                  itemBuilder: (context, index) {
                    final conv =
                        convDocs[index].data() as Map<String, dynamic>;
                    final participants =
                        List<String>.from((conv['participants'] as List?) ?? []);
                    final friendId = participants.firstWhere(
                      (id) => id != widget.user!.uid,
                      orElse: () => '',
                    );
                    if (friendId.isEmpty) return const SizedBox.shrink();

                    final unreadMap = (conv['unreadCounts'] as Map?) ?? {};
                    final unreadCount =
                        (unreadMap[widget.user!.uid] as num?)?.toInt() ?? 0;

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

                        final showOnline =
                            userData['privacyShowOnline'] as bool? ?? true;
                        final isOnline =
                            showOnline && (userData['isOnline'] as bool? ?? false);
                        final latestMessage =
                            conv['lastMessage'] as String? ?? '';
                        final timestamp = conv['lastMessageTime'] as Timestamp?;
                        final time = timestamp != null
                            ? DateFormat('h:mm a').format(timestamp.toDate())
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
                                page: ChatScreen(
                                  friendId: friendId,
                                  friendName: friendName,
                                  myId: widget.user!.uid,
                                  myName: _loggedUsername ?? '',
                                ),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              child: Row(
                                children: [
                                  VibeAvatar(
                                    imageUrl: profilePic,
                                    name: friendName,
                                    radius: 24,
                                    showRing: isOnline || unreadCount > 0,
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
                                                  fontWeight: unreadCount > 0
                                                      ? FontWeight.w700
                                                      : FontWeight.w600,
                                                  fontSize: 15,
                                                  color: vibe.textPrimary,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              time,
                                              style: GoogleFonts.inter(
                                                fontSize: 11.5,
                                                fontWeight: unreadCount > 0
                                                    ? FontWeight.w600
                                                    : FontWeight.w400,
                                                color: unreadCount > 0
                                                    ? vibe.gradientStart
                                                    : vibe.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                latestMessage,
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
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
                                            if (unreadCount > 0) ...[
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 7,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                  gradient:
                                                      vibe.primaryGradient,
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
