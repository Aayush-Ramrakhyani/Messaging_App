// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/textfield.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/loginscreen.dart';
import 'package:my_project1/services/vibe_service.dart';

/// Controls online visibility, read receipts, who can message, blocked accounts,
/// and permanent in-app account deletion.
class PrivacySafetyScreen extends StatefulWidget {
  final User user;

  const PrivacySafetyScreen({super.key, required this.user});

  @override
  State<PrivacySafetyScreen> createState() => _PrivacySafetyScreenState();
}

class _PrivacySafetyScreenState extends State<PrivacySafetyScreen> {
  bool _isDeleting = false;

  Future<void> _toggleOnlineVisibility(bool value) async {
    HapticFeedback.selectionClick();
    await FirebaseFirestore.instance
        .collection('Users')
        .doc(widget.user.uid)
        .update({
      'privacyShowOnline': value,
      'isOnline': value,
      'lastSeen': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _confirmDeleteAccount() async {
    final vibe = context.vibe;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: vibe.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Delete Account?',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            color: AppColors.error,
          ),
        ),
        content: Text(
          'This will permanently remove your Vibe profile, friend connections, and sign-in credentials. This action cannot be undone.',
          style: GoogleFonts.inter(
            fontSize: 13.5,
            color: vibe.textSecondary,
          ),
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Forever'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _performDelete();
  }

  Future<bool> _reauthenticateWithPassword() async {
    final email = widget.user.email ?? '';
    if (email.isEmpty) return false;

    final passwordCtrl = TextEditingController();
    final vibe = context.vibe;

    final password = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: vibe.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Verify Password',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            color: vibe.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'For your security, please re-enter your password to delete your account.',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: vibe.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            AppTextField(
              controller: passwordCtrl,
              hintText: 'Current password',
              prefixIcon: Icons.lock_outline_rounded,
              isPassword: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, passwordCtrl.text),
            child: const Text('Verify'),
          ),
        ],
      ),
    );
    passwordCtrl.dispose();

    if (password == null || password.isEmpty) return false;
    final cred = EmailAuthProvider.credential(email: email, password: password);
    await widget.user.reauthenticateWithCredential(cred);
    return true;
  }

  Future<void> _performDelete() async {
    setState(() => _isDeleting = true);
    try {
      await VibeService.deleteAccount(widget.user);
      if (!mounted) return;
      _navigateToLogin();
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      if (e.code == 'requires-recent-login') {
        try {
          final reauthed = await _reauthenticateWithPassword();
          if (reauthed) {
            await VibeService.deleteAccount(widget.user);
            if (!mounted) return;
            _navigateToLogin();
            return;
          }
        } on FirebaseAuthException catch (re) {
          if (!mounted) return;
          _showErrorSnack(re.message ?? 'Re-authentication failed.');
          return;
        }
      } else {
        _showErrorSnack(e.message ?? 'Could not delete account.');
      }
    } catch (_) {
      if (!mounted) return;
      _showErrorSnack('Could not delete account right now.');
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _navigateToLogin() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text('Your Vibe account has been deleted.'),
    ));
    Navigator.pushAndRemoveUntil(
      context,
      FadePageRoute(page: const MYLoginScreen()),
      (route) => false,
    );
  }

  void _showErrorSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.error,
      content: Text(message, style: const TextStyle(color: Colors.white)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Scaffold(
      backgroundColor: vibe.scaffoldBg,
      body: Column(
        children: [
          const VibeHeader(
            title: 'Privacy & Safety',
            subtitle: 'Control visibility, blocks & account',
          ),
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('Users')
                  .doc(widget.user.uid)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting &&
                    !snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final data =
                    snap.data?.data() as Map<String, dynamic>? ?? {};
                final showOnline = data['privacyShowOnline'] as bool? ?? true;
                final readReceipts =
                    data['privacyReadReceipts'] as bool? ?? true;
                final whoCanMessage =
                    data['privacyWhoCanMessage'] as String? ?? 'everyone';
                final blockedIds =
                    ((data['blockedUsers'] as List<dynamic>?) ?? [])
                        .map((e) => e.toString())
                        .where((e) => e.isNotEmpty)
                        .toList();

                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                  children: [
                    _sectionLabel(context, 'ACTIVITY & RECEIPTS'),
                    _card(
                      context,
                      child: Column(
                        children: [
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 16),
                            title: Text(
                              'Show Online & Last Seen',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: vibe.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              'Let friends see when you are active',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: vibe.textSecondary,
                              ),
                            ),
                            value: showOnline,
                            activeThumbColor: vibe.gradientStart,
                            onChanged: _toggleOnlineVisibility,
                          ),
                          Divider(height: 1, color: vibe.divider),
                          SwitchListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 16),
                            title: Text(
                              'Read Receipts',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: vibe.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              'Show double checkmarks when you read DMs',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: vibe.textSecondary,
                              ),
                            ),
                            value: readReceipts,
                            activeThumbColor: vibe.gradientStart,
                            onChanged: (v) {
                              HapticFeedback.selectionClick();
                              VibeService.updatePrivacySetting(
                                widget.user.uid,
                                'privacyReadReceipts',
                                v,
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),
                    _sectionLabel(context, 'MESSAGING'),
                    _card(
                      context,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Who can message you directly',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: vibe.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          PrivacyAudienceSelector(
                            value: whoCanMessage,
                            onChanged: (val) {
                              HapticFeedback.selectionClick();
                              VibeService.updatePrivacySetting(
                                widget.user.uid,
                                'privacyWhoCanMessage',
                                val,
                              );
                            },
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),
                    _sectionLabel(
                      context,
                      'BLOCKED USERS (${blockedIds.length})',
                    ),
                    _card(
                      context,
                      child: blockedIds.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.verified_user_outlined,
                                    color: vibe.gradientStart,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'No blocked accounts right now.',
                                      style: GoogleFonts.inter(
                                        fontSize: 13.5,
                                        color: vibe.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            )
                          : Column(
                              children: [
                                for (int i = 0; i < blockedIds.length; i++) ...[
                                  if (i > 0)
                                    Divider(height: 1, color: vibe.divider),
                                  _BlockedUserTile(
                                    myId: widget.user.uid,
                                    blockedUid: blockedIds[i],
                                  ),
                                ],
                              ],
                            ),
                    ),

                    const SizedBox(height: 22),
                    _sectionLabel(context, 'DANGER ZONE'),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Delete Account',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.error,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Permanently delete your profile, friends list, and Vibe login credentials.',
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              color: vibe.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.error,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: _isDeleting
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.delete_forever_rounded,
                                      size: 19),
                              label: Text(
                                _isDeleting ? 'Deleting…' : 'Delete My Account',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onPressed:
                                  _isDeleting ? null : _confirmDeleteAccount,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) {
    final vibe = context.vibe;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: vibe.textSecondary,
          letterSpacing: 0.9,
        ),
      ),
    );
  }

  Widget _card(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry? padding,
  }) {
    final vibe = context.vibe;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: vibe.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: vibe.glassBorder),
        boxShadow: vibe.cardShadow,
      ),
      child: child,
    );
  }
}

/// Reusable segmented pill selector choosing between `'everyone'` and `'friends'`.
class PrivacyAudienceSelector extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const PrivacyAudienceSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    Widget pill(String key, String label, IconData icon) {
      final selected = value == key;
      return Expanded(
        child: GestureDetector(
          onTap: selected ? null : () => onChanged(key),
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            decoration: BoxDecoration(
              gradient: selected ? vibe.primaryGradient : null,
              color: selected ? null : vibe.elevatedBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? Colors.white : vibe.textSecondary,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? Colors.white : vibe.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        pill('everyone', 'Everyone', Icons.public_rounded),
        const SizedBox(width: 8),
        pill('friends', 'Friends Only', Icons.people_outline_rounded),
      ],
    );
  }
}

class _BlockedUserTile extends StatelessWidget {
  final String myId;
  final String blockedUid;

  const _BlockedUserTile({required this.myId, required this.blockedUid});

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return FutureBuilder<DocumentSnapshot>(
      future:
          FirebaseFirestore.instance.collection('Users').doc(blockedUid).get(),
      builder: (context, snap) {
        final data = snap.data?.data() as Map<String, dynamic>?;
        final name = data?['name'] as String? ?? 'Vibe User';
        final pic = data?['profilepic'] as String? ?? '';

        return ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          leading: VibeAvatar(imageUrl: pic, name: name, radius: 20),
          title: Text(
            name,
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: vibe.textPrimary,
            ),
          ),
          trailing: OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: vibe.gradientStart,
              side: BorderSide(color: vibe.gradientStart),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              VibeService.unblockUser(myId, blockedUid);
            },
            child: const Text('Unblock'),
          ),
        );
      },
    );
  }
}
