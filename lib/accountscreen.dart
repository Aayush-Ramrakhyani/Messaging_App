// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/MyPostScreen.dart';
import 'package:my_project1/loginscreen.dart';
import 'package:my_project1/main.dart';
import 'package:my_project1/myfriends.dart';
import 'package:my_project1/profilescreen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Settings screen — 3D profile hero card, live Vibe accent palette picker,
/// dark mode switch, account shortcuts, and logout confirmation.
// ignore: must_be_immutable
class AccountScreen extends StatefulWidget {
  User? user;
  AccountScreen({super.key, required this.user});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _isDark = themeModeNotifier.value == ThemeMode.dark;
  VibePalette _selectedPalette = paletteNotifier.value;
  bool _pushNotifsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _pushNotifsEnabled = prefs.getBool('push_notifs_enabled') ?? true;
    });
  }

  Future<void> _toggleDarkMode(bool value) async {
    HapticFeedback.selectionClick();
    setState(() => _isDark = value);
    themeModeNotifier.value = value ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', value);
  }

  Future<void> _selectPalette(VibePalette palette) async {
    HapticFeedback.selectionClick();
    setState(() => _selectedPalette = palette);
    paletteNotifier.value = palette;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('vibe_palette', palette.name);
  }

  Future<void> _confirmLogout() async {
    final vibe = context.vibe;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: vibe.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Log Out',
            style: GoogleFonts.outfit(
                fontWeight: FontWeight.w700, color: vibe.textPrimary)),
        content: Text('Are you sure you want to log out?',
            style: GoogleFonts.poppins(color: vibe.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log Out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushReplacement(
        context, FadePageRoute(page: const MYLoginScreen()));
  }

  void _showNotificationsSheet() {
    final vibe = context.vibe;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: vibe.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: vibe.textHint.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Notification Preferences',
                  style: GoogleFonts.outfit(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: vibe.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Message & Friend Alerts',
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w500, color: vibe.textPrimary)),
                  subtitle: Text('Get notified for new chats and requests',
                      style: GoogleFonts.poppins(
                          fontSize: 12, color: vibe.textSecondary)),
                  value: _pushNotifsEnabled,
                  activeThumbColor: vibe.gradientEnd,
                  onChanged: (v) async {
                    setModalState(() => _pushNotifsEnabled = v);
                    setState(() => _pushNotifsEnabled = v);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('push_notifs_enabled', v);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showHelpDialog() {
    final vibe = context.vibe;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: vibe.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Vibe3DEmblem(size: 34, showRings: false),
            const SizedBox(width: 10),
            Text('Vibe Help & Tips',
                style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w700, color: vibe.textPrimary)),
          ],
        ),
        content: Text(
          '• Double-tap any post photo to send a quick like.\n'
          '• Tap the flip icon on posts to view full timestamps & insights.\n'
          '• Long-press any chat message to react with emojis.\n'
          '• Swipe friend requests right to accept or left to decline.',
          style: GoogleFonts.poppins(fontSize: 13, color: vibe.textSecondary),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: vibe.gradientEnd,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  Future<void> _inviteFriend() async {
    await Clipboard.setData(const ClipboardData(
      text: 'Join me on Vibe — Share moments & chat in real time!',
    ));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.success,
      content: Text('Invite message copied to clipboard!',
          style: GoogleFonts.poppins(color: Colors.white)),
    ));
  }

  Widget _tile({
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    final vibe = context.vibe;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      decoration: BoxDecoration(
        color: vibe.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: vibe.glassBorder),
        boxShadow: vibe.cardShadow,
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            gradient: vibe.diagonalGradient,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, color: Colors.white, size: 20),
        ),
        title: Text(
          title,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w500,
            fontSize: 14,
            color: vibe.textPrimary,
          ),
        ),
        subtitle: subtitle != null
            ? Text(
                subtitle,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: vibe.textSecondary,
                ),
              )
            : null,
        trailing: trailing ??
            Icon(Icons.chevron_right_rounded, color: vibe.textSecondary),
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final uid = widget.user?.uid;

    return Scaffold(
      body: AuroraBackground(
        topIntensity: 0.55,
        animate: false,
        child: Column(
          children: [
            const VibeHeader(
              title: 'Settings',
              subtitle: 'Profile, theme & preferences',
              showBack: false,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(top: 16, bottom: 104),
                children: [
                  // 3D Glass Profile Hero Card
                  if (uid != null)
                    StreamBuilder<DocumentSnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('Users')
                          .doc(uid)
                          .snapshots(),
                      builder: (context, snap) {
                        final data =
                            snap.data?.data() as Map<String, dynamic>?;
                        final name = data?['name'] as String? ?? 'Vibe User';
                        final email = data?['email'] as String? ?? '';
                        final pic = data?['profilepic'] as String? ?? '';

                        return Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                          child: Vibe3DTiltCard(
                            maxTilt: 0.035,
                            borderRadius: BorderRadius.circular(24),
                            child: GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                SlidePageRoute(
                                  page: MyProfileScreen(user: widget.user),
                                ),
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                    colors: [
                                      vibe.cardBg,
                                      vibe.gradientStart
                                          .withValues(alpha: 0.12),
                                      vibe.gradientEnd.withValues(alpha: 0.16),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(24),
                                  border: Border.all(
                                      color: vibe.glassBorder, width: 1.2),
                                  boxShadow: vibe.cardShadow,
                                ),
                                child: Row(
                                  children: [
                                    VibeAvatar(
                                      imageUrl: pic,
                                      name: name,
                                      radius: 30,
                                      showRing: true,
                                      isOnline: true,
                                      heroTag: 'avatar_$uid',
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            style: GoogleFonts.outfit(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w700,
                                              color: vibe.textPrimary,
                                            ),
                                          ),
                                          if (email.isNotEmpty)
                                            Text(
                                              email,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: GoogleFonts.poppins(
                                                fontSize: 12,
                                                color: vibe.textSecondary,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12, vertical: 7),
                                      decoration: BoxDecoration(
                                        gradient: vibe.primaryGradient,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'Edit',
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Text(
                      'THEME & APPEARANCE',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: vibe.textSecondary,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),

                  // Dark mode switch
                  Container(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    decoration: BoxDecoration(
                      color: vibe.cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: vibe.glassBorder),
                      boxShadow: vibe.cardShadow,
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 3),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: vibe.diagonalGradient,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          _isDark
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        'Dark Mode',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                          color: vibe.textPrimary,
                        ),
                      ),
                      subtitle: Text(
                        _isDark ? 'Midnight aurora active' : 'Bright day mode',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: vibe.textSecondary,
                        ),
                      ),
                      trailing: Switch(
                        value: _isDark,
                        activeThumbColor: vibe.gradientEnd,
                        onChanged: _toggleDarkMode,
                      ),
                    ),
                  ),

                  // Live Accent Palette Picker
                  Container(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                    decoration: BoxDecoration(
                      color: vibe.cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: vibe.glassBorder),
                      boxShadow: vibe.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.palette_outlined,
                                size: 18, color: vibe.gradientStart),
                            const SizedBox(width: 8),
                            Text(
                              'Vibe Accent Theme',
                              style: GoogleFonts.poppins(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                                color: vibe.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: VibePalette.values.map((palette) {
                            final spec = AppColors.specOf(palette);
                            final isSelected = _selectedPalette == palette;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () => _selectPalette(palette),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 10, horizontal: 4),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        spec.gradientStart,
                                        spec.gradientEnd,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.white
                                          : Colors.transparent,
                                      width: 2.2,
                                    ),
                                    boxShadow: isSelected
                                        ? [
                                            BoxShadow(
                                              color: spec.gradientEnd
                                                  .withValues(alpha: 0.45),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ]
                                        : [],
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        isSelected
                                            ? Icons.check_circle_rounded
                                            : Icons.auto_awesome_rounded,
                                        color: Colors.white,
                                        size: 18,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        spec.name.split(' ').first,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Text(
                      'ACCOUNT',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: vibe.textSecondary,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),

                  _tile(
                    icon: Icons.person_outlined,
                    title: 'Profile',
                    subtitle: 'Edit your name & photo',
                    onTap: () => Navigator.push(
                      context,
                      SlidePageRoute(page: MyProfileScreen(user: widget.user)),
                    ),
                  ),
                  _tile(
                    icon: Icons.photo_library_outlined,
                    title: 'My Posts',
                    subtitle: 'View and manage your posts',
                    onTap: () => Navigator.push(
                      context,
                      SlidePageRoute(page: MyAllPostScreen(user: widget.user)),
                    ),
                  ),
                  _tile(
                    icon: Icons.people_outlined,
                    title: 'Friend Requests',
                    subtitle: 'Accept or decline invitations',
                    onTap: () => Navigator.push(
                      context,
                      SlidePageRoute(page: MyFRIENDS(user: widget.user)),
                    ),
                  ),

                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Text(
                      'GENERAL',
                      style: GoogleFonts.poppins(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: vibe.textSecondary,
                        letterSpacing: 0.9,
                      ),
                    ),
                  ),

                  _tile(
                    icon: Icons.notifications_outlined,
                    title: 'Notifications',
                    subtitle: _pushNotifsEnabled ? 'Enabled' : 'Paused',
                    onTap: _showNotificationsSheet,
                  ),
                  _tile(
                    icon: Icons.help_outline_rounded,
                    title: 'Help & Support',
                    subtitle: 'Gestures, 3D tips & shortcuts',
                    onTap: _showHelpDialog,
                  ),
                  _tile(
                    icon: Icons.person_add_outlined,
                    title: 'Invite a Friend',
                    subtitle: 'Copy invite link to clipboard',
                    onTap: _inviteFriend,
                  ),

                  const SizedBox(height: 16),
                  Container(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.28),
                      ),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 3),
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(Icons.logout_rounded,
                            color: Colors.white, size: 20),
                      ),
                      title: Text(
                        'Log Out',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: AppColors.error,
                        ),
                      ),
                      onTap: _confirmLogout,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
