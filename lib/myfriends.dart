// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';

/// Standalone screen for incoming friend requests (status = "pending").
/// Hosts [RequestsDeckView] inside a [VibeHeader] shell.
class MyFRIENDS extends StatefulWidget {
  final User? user;
  const MyFRIENDS({super.key, required this.user});

  @override
  State<MyFRIENDS> createState() => _MyFRIENDSScreenState();
}

class _MyFRIENDSScreenState extends State<MyFRIENDS> {
  String? _loggedUsername;

  @override
  void initState() {
    super.initState();
    _loadUsername();
  }

  Future<void> _loadUsername() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(widget.user!.uid)
          .get();
      if (!mounted) return;
      setState(() => _loggedUsername = doc.data()?['name'] as String?);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AuroraBackground(
        topIntensity: 0.55,
        animate: false,
        child: Column(
          children: [
            VibeHeader(
              title: 'Friend Requests',
              subtitle: _loggedUsername != null && _loggedUsername!.isNotEmpty
                  ? 'Swipe right to accept · left to decline'
                  : 'Pending invitations',
            ),
            Expanded(
              child: RequestsDeckView(
                user: widget.user,
                bottomPadding: 24,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Interactive 3D swipeable stack of incoming friend requests, reusable both
/// inside [MyFRIENDS] and the "Requests" tab of [MyAddFriends].
class RequestsDeckView extends StatelessWidget {
  final User? user;
  final double bottomPadding;

  const RequestsDeckView({
    super.key,
    required this.user,
    this.bottomPadding = 96,
  });

  Future<void> _respondToRequest(
      BuildContext context, String docId, String status) async {
    final ref = FirebaseFirestore.instance.collection('Friends').doc(docId);
    if (status == 'accepted') {
      await ref.update({'status': 'accepted'});
    } else {
      await ref.delete();
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor:
          status == 'accepted' ? AppColors.success : AppColors.error,
      content: Text(
        status == 'accepted' ? 'Friend request accepted!' : 'Request declined.',
        style: const TextStyle(color: Colors.white),
      ),
      duration: const Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final myUid = user?.uid;
    if (myUid == null) {
      return const VibeEmptyState(
        icon: Icons.person_off_outlined,
        title: 'Not signed in',
        subtitle: 'Sign in to view friend requests.',
      );
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Friends')
          .where('receiver_id', isEqualTo: myUid)
          .where('status', isEqualTo: 'pending')
          .snapshots(),
      builder: (context, reqSnap) {
        if (reqSnap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final reqDocs = reqSnap.data?.docs ?? [];
        if (reqDocs.isEmpty) {
          return const VibeEmptyState(
            icon: Icons.mark_email_read_outlined,
            title: 'All caught up!',
            subtitle: 'No pending friend requests right now.',
          );
        }

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(18, 18, 18, bottomPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 3D Stacked Top Card
              _TopRequestCard(
                reqDoc: reqDocs.first,
                remainingCount: reqDocs.length,
                onAccept: () =>
                    _respondToRequest(context, reqDocs.first.id, 'accepted'),
                onDecline: () =>
                    _respondToRequest(context, reqDocs.first.id, 'rejected'),
              ),

              if (reqDocs.length > 1) ...[
                const SizedBox(height: 24),
                Text(
                  'Up Next (${reqDocs.length - 1})',
                  style: GoogleFonts.outfit(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: context.vibe.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                ...List.generate(reqDocs.length - 1, (idx) {
                  final doc = reqDocs[idx + 1];
                  final data = doc.data() as Map<String, dynamic>;
                  final senderId = data['request_id'] as String? ?? '';
                  final fallbackName =
                      data['request_username'] as String? ?? 'User';

                  return FutureBuilder<DocumentSnapshot>(
                    future: FirebaseFirestore.instance
                        .collection('Users')
                        .doc(senderId)
                        .get(),
                    builder: (context, uSnap) {
                      final u = uSnap.data?.data() as Map<String, dynamic>?;
                      final name = u?['name'] as String? ?? fallbackName;
                      final pic = u?['profilepic'] as String? ?? '';
                      final email = u?['email'] as String? ?? '';

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: context.vibe.cardBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: context.vibe.glassBorder),
                          boxShadow: context.vibe.cardShadow,
                        ),
                        child: ListTile(
                          contentPadding:
                              const EdgeInsets.fromLTRB(12, 6, 12, 6),
                          leading: VibeAvatar(
                            imageUrl: pic,
                            name: name,
                            radius: 22,
                            showRing: true,
                          ),
                          title: Text(
                            name,
                            style: GoogleFonts.poppins(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: context.vibe.textPrimary,
                            ),
                          ),
                          subtitle: Text(
                            email.isNotEmpty ? email : 'Wants to connect',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: context.vibe.textSecondary,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _SmallActionBtn(
                                icon: Icons.check_rounded,
                                color: AppColors.success,
                                onTap: () => _respondToRequest(
                                    context, doc.id, 'accepted'),
                              ),
                              const SizedBox(width: 8),
                              _SmallActionBtn(
                                icon: Icons.close_rounded,
                                color: AppColors.error,
                                onTap: () => _respondToRequest(
                                    context, doc.id, 'rejected'),
                              ),
                            ],
                          ),
                        ),
                      )
                          .animate(
                              delay: Duration(
                                  milliseconds: (idx * 50).clamp(0, 250)))
                          .fadeIn(duration: 240.ms)
                          .slideX(begin: 0.06);
                    },
                  );
                }),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _TopRequestCard extends StatelessWidget {
  final QueryDocumentSnapshot reqDoc;
  final int remainingCount;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _TopRequestCard({
    required this.reqDoc,
    required this.remainingCount,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final data = reqDoc.data() as Map<String, dynamic>;
    final senderId = data['request_id'] as String? ?? '';
    final fallbackName = data['request_username'] as String? ?? 'User';

    return FutureBuilder<DocumentSnapshot>(
      future:
          FirebaseFirestore.instance.collection('Users').doc(senderId).get(),
      builder: (context, uSnap) {
        final u = uSnap.data?.data() as Map<String, dynamic>?;
        final name = u?['name'] as String? ?? fallbackName;
        final pic = u?['profilepic'] as String? ?? '';
        final email = u?['email'] as String? ?? '';
        final isOnline = u?['isOnline'] as bool? ?? false;

        return Column(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                // 3D depth card peek behind the top card
                if (remainingCount > 1)
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..translateByDouble(0.0, 14.0, 0.0, 1.0)
                      ..scaleByDouble(0.93, 0.93, 1.0, 1.0),
                    child: Container(
                      height: 270,
                      decoration: BoxDecoration(
                        color: vibe.cardBg.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: vibe.glassBorder),
                      ),
                    ),
                  ),

                Vibe3DSwipeCard(
                  key: ValueKey(reqDoc.id),
                  onAccept: onAccept,
                  onDecline: onDecline,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          vibe.cardBg,
                          vibe.gradientStart.withValues(alpha: 0.08),
                          vibe.gradientEnd.withValues(alpha: 0.12),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: vibe.glassBorder, width: 1.4),
                      boxShadow: vibe.cardShadow,
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: vibe.gradientStart.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'NEW FRIEND REQUEST',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.1,
                              color: vibe.gradientStart,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        VibeAvatar(
                          imageUrl: pic,
                          name: name,
                          radius: 44,
                          showRing: true,
                          isOnline: isOnline,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          name,
                          style: GoogleFonts.outfit(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: vibe.textPrimary,
                          ),
                        ),
                        if (email.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            email,
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              color: vibe.textSecondary,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Text(
                          'Drag card right to accept or left to decline',
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            color: vibe.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _RoundDecisionButton(
                  icon: Icons.close_rounded,
                  label: 'Decline',
                  color: AppColors.error,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onDecline();
                  },
                ),
                const SizedBox(width: 28),
                _RoundDecisionButton(
                  icon: Icons.check_rounded,
                  label: 'Accept',
                  color: AppColors.success,
                  onTap: () {
                    HapticFeedback.mediumImpact();
                    onAccept();
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _RoundDecisionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _RoundDecisionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallActionBtn extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _SmallActionBtn({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}
