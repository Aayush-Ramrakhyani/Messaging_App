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
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/mycustombutton.dart';
import 'package:my_project1/Custom_Widget/textfield.dart';
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/dashboardscreen.dart';
import 'package:my_project1/forgotpassword_screen.dart';

/// Email/password login screen with an interactive 3D card-flip into registration.
/// Adapts fully to light/dark themes and all [VibePalette] variants.
class MYLoginScreen extends StatelessWidget {
  const MYLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const VibeAuthShell(initialRegister: false);
  }
}

/// Shared Aurora + 3D Flip Auth Shell backing both [MYLoginScreen] and
/// [MyRegistrationScreen] without duplicating scaffold or background layout.
class VibeAuthShell extends StatefulWidget {
  final bool initialRegister;

  const VibeAuthShell({super.key, this.initialRegister = false});

  @override
  State<VibeAuthShell> createState() => _VibeAuthShellState();
}

class _VibeAuthShellState extends State<VibeAuthShell> {
  // Login state
  final _loginEmail = TextEditingController();
  final _loginPassword = TextEditingController();
  final _loginFormKey = GlobalKey<FormState>();
  bool _isLoginLoading = false;

  // Register state
  final _regUsername = TextEditingController();
  final _regEmail = TextEditingController();
  final _regPassword = TextEditingController();
  final _regFormKey = GlobalKey<FormState>();
  final _picker = ImagePicker();
  File? _pic;
  bool _isRegLoading = false;

  late bool _isRegisterMode;

  static const String _defaultAvatar =
      'https://static.vecteezy.com/system/resources/thumbnails/009/734/564/small_2x/default-avatar-profile-icon-of-social-media-user-vector.jpg';

  @override
  void initState() {
    super.initState();
    _isRegisterMode = widget.initialRegister;
  }

  @override
  void dispose() {
    _loginEmail.dispose();
    _loginPassword.dispose();
    _regUsername.dispose();
    _regEmail.dispose();
    _regPassword.dispose();
    super.dispose();
  }

  void _showSnack(String msg, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      backgroundColor: isError ? AppColors.error : AppColors.success,
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      duration: const Duration(seconds: 3),
    ));
  }

  Future<void> _login() async {
    if (!_loginFormKey.currentState!.validate()) return;
    setState(() => _isLoginLoading = true);
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _loginEmail.text.trim(),
        password: _loginPassword.text,
      );
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        FadePageRoute(page: Dashboard(user: cred.user)),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showSnack(e.code == 'network-request-failed'
          ? 'No internet connection.'
          : 'Invalid email or password.');
    } finally {
      if (mounted) setState(() => _isLoginLoading = false);
    }
  }

  Future<void> _register() async {
    if (!_regFormKey.currentState!.validate()) return;
    setState(() => _isRegLoading = true);
    User? createdUser;

    try {
      final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _regEmail.text.trim(),
        password: _regPassword.text,
      );
      createdUser = cred.user;
      final displayName = _regUsername.text.trim();
      await createdUser?.updateDisplayName(displayName);

      String imageURL = _defaultAvatar;
      if (_pic != null) {
        final ref = FirebaseStorage.instance
            .ref()
            .child('users')
            .child(createdUser!.uid);
        await ref.putFile(_pic!);
        imageURL = await ref.getDownloadURL();
      }

      await FirebaseFirestore.instance
          .collection('Users')
          .doc(createdUser!.uid)
          .set({
        'uid': createdUser.uid,
        'name': displayName,
        'email': _regEmail.text.trim(),
        'profilepic': imageURL,
      });

      if (!mounted) return;
      _showSnack('Account created! Sign in to continue.', isError: false);
      setState(() => _isRegisterMode = false);
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      _showSnack(e.code == 'email-already-in-use'
          ? 'An account with this email already exists.'
          : e.code == 'network-request-failed'
              ? 'No internet connection.'
              : 'Registration failed. Please try again.');
    } catch (_) {
      await createdUser?.delete();
      if (!mounted) return;
      _showSnack('Registration failed. Please try again.');
    } finally {
      if (mounted) setState(() => _isRegLoading = false);
    }
  }

  Future<void> _selectPic() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked != null) setState(() => _pic = File(picked.path));
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Scaffold(
      body: AuroraBackground(
        topIntensity: 1.15,
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 20),

                // 3D Emblem or Register Avatar Picker
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: _isRegisterMode
                      ? GestureDetector(
                          key: const ValueKey('reg_avatar'),
                          onTap: _selectPic,
                          child: Stack(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: vibe.diagonalGradient,
                                  boxShadow: vibe.buttonShadow,
                                ),
                                child: CircleAvatar(
                                  radius: 44,
                                  backgroundColor: vibe.cardBg,
                                  backgroundImage:
                                      _pic != null ? FileImage(_pic!) : null,
                                  child: _pic == null
                                      ? Icon(Icons.person_rounded,
                                          size: 42, color: vibe.gradientStart)
                                      : null,
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    gradient: vibe.primaryGradient,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 2),
                                  ),
                                  child: const Icon(Icons.camera_alt_rounded,
                                      size: 15, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        )
                      : const Vibe3DEmblem(
                          key: ValueKey('login_emblem'),
                          size: 76,
                        ),
                ),

                const SizedBox(height: 10),
                ShaderMask(
                  shaderCallback: (bounds) =>
                      vibe.primaryGradient.createShader(bounds),
                  child: Text(
                    _isRegisterMode ? 'Create Account' : 'Vibe',
                    style: GoogleFonts.outfit(
                      fontSize: _isRegisterMode ? 28 : 36,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: _isRegisterMode ? 0.2 : 1.8,
                    ),
                  ),
                ).animate().fadeIn(delay: 120.ms).slideY(begin: 0.2),

                Text(
                  _isRegisterMode
                      ? 'Join the Vibe community'
                      : 'Connect. Share. Vibe.',
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: vibe.textSecondary,
                  ),
                ).animate().fadeIn(delay: 200.ms),

                const SizedBox(height: 22),

                // 3D Flipping Auth Card (Login <-> Register)
                Vibe3DFlipCard(
                  isFlipped: _isRegisterMode,
                  front: _buildLoginCard(context),
                  back: _buildRegisterCard(context),
                ).animate().fadeIn(delay: 240.ms).slideY(begin: 0.08),

                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoginCard(BuildContext context) {
    final vibe = context.vibe;

    return Vibe3DTiltCard(
      maxTilt: 0.035,
      borderRadius: BorderRadius.circular(28),
      child: GlassContainer(
        borderRadius: 28,
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Form(
          key: _loginFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back!',
                style: GoogleFonts.outfit(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: vibe.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Sign in to continue your vibe',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: vibe.textSecondary,
                ),
              ),
              const SizedBox(height: 22),
              AppTextField(
                controller: _loginEmail,
                hintText: 'Email address',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter your email' : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _loginPassword,
                hintText: 'Password',
                prefixIcon: Icons.lock_outlined,
                isPassword: true,
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Enter your password' : null,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    SlidePageRoute(page: const MyForgotPasswordScreen()),
                  ),
                  child: Text(
                    'Forgot Password?',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: vibe.gradientEnd,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              GradientButton(
                text: 'Log In',
                onPressed: _isLoginLoading ? null : _login,
                isLoading: _isLoginLoading,
                icon: Icons.login_rounded,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "Don't have an account? ",
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: vibe.textSecondary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _isRegisterMode = true),
                    child: Text(
                      'Register',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: vibe.gradientStart,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRegisterCard(BuildContext context) {
    final vibe = context.vibe;

    return Vibe3DTiltCard(
      maxTilt: 0.035,
      borderRadius: BorderRadius.circular(28),
      child: GlassContainer(
        borderRadius: 28,
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Form(
          key: _regFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Get started',
                style: GoogleFonts.outfit(
                  fontSize: 23,
                  fontWeight: FontWeight.w700,
                  color: vibe.textPrimary,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Tap the avatar above to choose a photo',
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  color: vibe.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              AppTextField(
                controller: _regUsername,
                hintText: 'Username',
                prefixIcon: Icons.person_outlined,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a username' : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _regEmail,
                hintText: 'Email address',
                prefixIcon: Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter your email' : null,
              ),
              const SizedBox(height: 14),
              AppTextField(
                controller: _regPassword,
                hintText: 'Password',
                prefixIcon: Icons.lock_outlined,
                isPassword: true,
                validator: (v) => (v == null || v.length < 6)
                    ? 'Minimum 6 characters'
                    : null,
              ),
              const SizedBox(height: 22),
              GradientButton(
                text: 'Sign Up',
                onPressed: _isRegLoading ? null : _register,
                isLoading: _isRegLoading,
                icon: Icons.rocket_launch_rounded,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Already have an account? ',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: vibe.textSecondary,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _isRegisterMode = false),
                    child: Text(
                      'Log In',
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: vibe.gradientStart,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
