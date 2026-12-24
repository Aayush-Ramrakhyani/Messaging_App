// Vibe — Social & Messaging App
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/mycustombutton.dart';
import 'package:my_project1/Custom_Widget/textfield.dart';
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/dashboardscreen.dart';

/// Edit profile screen — lets the user change their display name and
/// profile picture with clean blue-slate glass styling.
// ignore: must_be_immutable
class MyProfileScreen extends StatefulWidget {
  User? user;
  MyProfileScreen({super.key, required this.user});

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  final _emailController = TextEditingController();
  final _usernameController = TextEditingController();
  final _bioController = TextEditingController();
  final _picker = ImagePicker();

  String? username;
  String? _currentProfilePic;
  File? _newPic;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _usernameController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(widget.user!.uid)
          .get();
      if (!mounted) return;
      final data = doc.data();
      setState(() {
        _usernameController.text = data?['name'] as String? ?? '';
        _emailController.text = data?['email'] as String? ?? '';
        _bioController.text = data?['bio'] as String? ?? '';
        username = data?['name'] as String?;
        _currentProfilePic = data?['profilepic'] as String?;
      });
    } catch (_) {}
  }

  Future<void> _pickImage() async {
    final picked =
        await _picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked != null) setState(() => _newPic = File(picked.path));
  }

  Future<void> _updateProfile() async {
    final newName = _usernameController.text.trim();
    if (newName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
        content: Text('Username cannot be empty.',
            style: TextStyle(color: Colors.white)),
      ));
      return;
    }

    setState(() => _isLoading = true);
    try {
      String? picUrl = _currentProfilePic;
      if (_newPic != null) {
        final ref = FirebaseStorage.instance
            .ref()
            .child('users')
            .child(widget.user!.uid);
        await ref.putFile(_newPic!);
        picUrl = await ref.getDownloadURL();
      }

      await FirebaseFirestore.instance
          .collection('Users')
          .doc(widget.user!.uid)
          .update({
        'name': newName,
        'bio': _bioController.text.trim(),
        'profilepic': picUrl ?? '',
      });
      await widget.user?.updateDisplayName(newName);

      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => Dashboard(user: widget.user)),
        (route) => false,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
        content: Text('Failed to update profile.',
            style: TextStyle(color: Colors.white)),
      ));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final heroTag = 'avatar_${widget.user!.uid}';

    ImageProvider? avatarImage = _newPic != null
        ? FileImage(_newPic!) as ImageProvider
        : (_currentProfilePic?.isNotEmpty == true
            ? NetworkImage(_currentProfilePic!)
            : null);

    return Scaffold(
      body: AuroraBackground(
        topIntensity: 0.65,
        child: Column(
          children: [
            const VibeHeader(
              title: 'Edit Profile',
              subtitle: 'Keep your profile up to date',
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _pickImage,
                      child: Stack(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: vibe.diagonalGradient,
                              boxShadow: vibe.buttonShadow,
                            ),
                            child: Hero(
                              tag: heroTag,
                              child: CircleAvatar(
                                radius: 52,
                                backgroundColor: vibe.cardBg,
                                backgroundImage: avatarImage,
                                child: avatarImage == null
                                    ? Icon(Icons.person_rounded,
                                        size: 50, color: vibe.gradientStart)
                                    : null,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 2,
                            right: 2,
                            child: Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                gradient: vibe.primaryGradient,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(Icons.camera_alt_rounded,
                                  size: 16, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ).animate().scale(
                          duration: 400.ms,
                          curve: Curves.elasticOut,
                          begin: const Offset(0.6, 0.6),
                        ),
                    const SizedBox(height: 12),
                    Text(
                      username ?? '',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: vibe.textPrimary,
                      ),
                    ).animate().fadeIn(delay: 120.ms),
                    const SizedBox(height: 22),
                    Vibe3DTiltCard(
                      maxTilt: 0.03,
                      borderRadius: BorderRadius.circular(22),
                      child: GlassContainer(
                        borderRadius: 22,
                        padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Account Info',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: vibe.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            AppTextField(
                              controller: _emailController,
                              hintText: 'Email address',
                              prefixIcon: Icons.email_outlined,
                              readOnly: true,
                            ),
                            const SizedBox(height: 14),
                            AppTextField(
                              controller: _usernameController,
                              hintText: 'Username',
                              prefixIcon: Icons.person_outlined,
                            ),
                            const SizedBox(height: 14),
                            AppTextField(
                              controller: _bioController,
                              hintText: 'Bio (tell friends about yourself)',
                              prefixIcon: Icons.info_outline_rounded,
                              maxLines: 3,
                            ),
                            const SizedBox(height: 24),
                            GradientButton(
                              text: 'Save Changes',
                              onPressed: _isLoading ? null : _updateProfile,
                              isLoading: _isLoading,
                              icon: Icons.check_circle_outline_rounded,
                            ),
                          ],
                        ),
                      ),
                    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.08),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
