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
      body: AuroraBackground(
        topIntensity: 0.55,
        animate: false,
        child: Column(
          children: [
            VibeHeader(
              title: 'Start a Chat',
              subtitle: 'Choose a friend to message',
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
                    hintText: 'Search friends…',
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
              child: _loadingFriends
                  ? const Center(child: CircularProgressIndicator())
                  : StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('Users')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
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
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          itemCount: friends.length,
                          itemBuilder: (context, index) {
                            final user =
                                friends[index].data() as Map<String, dynamic>;
                            final profilePic =
                                user['profilepic'] as String? ?? '';
                            final name = user['name'] as String? ?? '';
                            final email = user['email'] as String? ?? '';
                            final uid =
                                user['uid'] as String? ?? friends[index].id;
                            final isOnline = user['isOnline'] as bool? ?? false;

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
                                    const EdgeInsets.fromLTRB(12, 6, 16, 6),
                                leading: VibeAvatar(
                                  imageUrl: profilePic,
                                  name: name,
                                  radius: 24,
                                  showRing: isOnline,
                                  isOnline: isOnline,
                                ),
                                title: Text(
                                  name,
                                  style: GoogleFonts.poppins(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                    color: vibe.textPrimary,
                                  ),
                                ),
                                subtitle: Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 12,
                                    color: vibe.textSecondary,
                                  ),
                                ),
                                trailing: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    gradient: vibe.primaryGradient,
                                    shape: BoxShape.circle,
                                    boxShadow: vibe.buttonShadow,
                                  ),
                                  child: const Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      color: Colors.white,
                                      size: 18),
                                ),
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
                              ),
                            )
                                .animate(
                                    delay: Duration(
                                        milliseconds:
                                            (index * 45).clamp(0, 280)))
                                .fadeIn(duration: 260.ms)
                                .slideX(begin: 0.06);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
