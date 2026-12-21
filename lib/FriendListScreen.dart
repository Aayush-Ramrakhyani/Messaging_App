// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/ChatScreen.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';

/// Friend picker shown when starting a new chat from the Messages screen.
/// Queries accepted friendships in both directions so all real connections appear.
class FriendListScreen extends StatefulWidget {
  final String myId;
  final String myName;

  const FriendListScreen({super.key, required this.myId, required this.myName});

  @override
  State<FriendListScreen> createState() => _FriendListScreenState();
}

class _FriendListScreenState extends State<FriendListScreen> {
  final TextEditingController _searchController = TextEditingController();
  Set<String> _friendIds = {};
  bool _loadingFriends = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _loadFriends();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFriends() async {
    try {
      final results = await Future.wait([
        FirebaseFirestore.instance
            .collection('Friends')
            .where('request_id', isEqualTo: widget.myId)
            .where('status', isEqualTo: 'accepted')
            .get(),
        FirebaseFirestore.instance
            .collection('Friends')
            .where('receiver_id', isEqualTo: widget.myId)
            .where('status', isEqualTo: 'accepted')
            .get(),
      ]);

      if (!mounted) return;
      setState(() {
        _friendIds = {
          ...results[0].docs.map((d) => d['receiver_id'] as String),
          ...results[1].docs.map((d) => d['request_id'] as String),
        };
        _loadingFriends = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingFriends = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Scaffold(
      backgroundColor: vibe.scaffoldBg,
      body: Column(
        children: [
          VibeHeader(
            title: 'New Message',
            subtitle: 'Choose a friend to chat with',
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
                  hintText: 'Search friends…',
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
            child: _loadingFriends
                ? const Center(child: CircularProgressIndicator())
                : StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('Users')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }
                      if (!snapshot.hasData) {
                        return const VibeEmptyState(
                          icon: Icons.people_outline_rounded,
                          title: 'No users found',
                          subtitle: 'Please try again later.',
                        );
                      }

                      final friends = snapshot.data!.docs.where((d) {
                        final data = d.data() as Map<String, dynamic>;
                        final uid = data['uid'] as String? ?? d.id;
                        if (!_friendIds.contains(uid) || uid == widget.myId) {
                          return false;
                        }
                        if (_query.isEmpty) return true;
                        final name =
                            (data['name'] as String? ?? '').toLowerCase();
                        return name.contains(_query);
                      }).toList();

                      if (friends.isEmpty) {
                        return VibeEmptyState(
                          icon: Icons.people_outline_rounded,
                          title: _query.isNotEmpty
                              ? 'No matching friends'
                              : 'No friends yet',
                          subtitle: _query.isNotEmpty
                              ? 'Try a different search.'
                              : 'Add friends in the People tab to start chatting!',
                        );
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: friends.length,
                        itemBuilder: (context, index) {
                          final user =
                              friends[index].data() as Map<String, dynamic>;
                          final profilePic =
                              user['profilepic'] as String? ?? '';
                          final name = user['name'] as String? ?? '';
                          final email = user['email'] as String? ?? '';
                          final uid = user['uid'] as String? ?? friends[index].id;
                          final isOnline = user['isOnline'] as bool? ?? false;

                          return Column(
                            children: [
                              InkWell(
                                onTap: () => Navigator.push(
                                  context,
                                  SlidePageRoute(
                                    page: ChatScreen(
                                      friendId: uid,
                                      friendName: name,
                                      myId: widget.myId,
                                      myName: widget.myName,
                                    ),
                                  ),
                                ),
                                child: Container(
                                  color: vibe.cardBg,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 12),
                                  child: Row(
                                    children: [
                                      VibeAvatar(
                                        imageUrl: profilePic,
                                        name: name,
                                        radius: 23,
                                        showRing: isOnline,
                                        isOnline: isOnline,
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              name,
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14.5,
                                                color: vibe.textPrimary,
                                              ),
                                            ),
                                            Text(
                                              email,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                color: vibe.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Icon(Icons.chat_bubble_outline_rounded,
                                          color: vibe.gradientStart, size: 20),
                                    ],
                                  ),
                                ),
                              ),
                              Divider(
                                  height: 1, indent: 74, color: vibe.divider),
                            ],
                          )
                              .animate(
                                  delay: Duration(
                                      milliseconds:
                                          (index * 40).clamp(0, 260)))
                              .fadeIn(duration: 240.ms);
                        },
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
