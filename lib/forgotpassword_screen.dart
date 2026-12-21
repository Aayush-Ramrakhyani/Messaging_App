// Vibe — Social & Messaging App
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/mycustombutton.dart';
import 'package:my_project1/Custom_Widget/textfield.dart';
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/loginscreen.dart';
import 'package:my_project1/registerscreen.dart';

/// Password-reset screen with clean slate-blue theme.
class MyForgotPasswordScreen extends StatefulWidget {
  const MyForgotPasswordScreen({super.key});

  @override
  State<MyForgotPasswordScreen> createState() => _MyForgotPasswordScreenState();
}

class _MyForgotPasswordScreenState extends State<MyForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendLink() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance
          .sendPasswordResetEmail(email: _emailController.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.success,
        content: Text('Reset link sent! Check your inbox.',
            style: TextStyle(color: Colors.white)),
        duration: Duration(seconds: 4),
      ));
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final msg = e.code == 'user-not-found'
          ? 'No account found with that email.'
          : e.code == 'network-request-failed'
              ? 'No internet connection.'
              : 'Failed to send reset email.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        duration: const Duration(seconds: 3),
      ));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Scaffold(
      body: AuroraBackground(
        topIntensity: 0.7,
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: Icon(Icons.arrow_back_ios_new_rounded,
                        color: vibe.gradientStart),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  width: 74,
                  height: 74,
                  decoration: BoxDecoration(
                    gradient: vibe.diagonalGradient,
                    shape: BoxShape.circle,
                    boxShadow: vibe.buttonShadow,
                  ),
                  child: const Icon(Icons.lock_reset_rounded,
                      color: Colors.white, size: 36),
                ).animate().scale(
                      duration: 500.ms,
                      curve: Curves.elasticOut,
                      begin: const Offset(0.5, 0.5),
                    ),
                const SizedBox(height: 16),
                Text(
                  'Reset Password',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    color: vibe.textPrimary,
                  ),
                ).animate().fadeIn(delay: 140.ms).slideY(begin: 0.25),
                const SizedBox(height: 6),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    "We'll send a reset link directly to your email",
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      color: vibe.textSecondary,
                    ),
                  ),
                ).animate().fadeIn(delay: 200.ms),
                const SizedBox(height: 28),
                Vibe3DTiltCard(
                  maxTilt: 0.03,
                  borderRadius: BorderRadius.circular(24),
                  child: GlassContainer(
                    borderRadius: 24,
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Enter your email',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              color: vibe.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Enter the address associated with your account',
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              color: vibe.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 20),
                          AppTextField(
                            controller: _emailController,
                            hintText: 'Email address',
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Enter your email'
                                : null,
                          ),
                          const SizedBox(height: 24),
                          GradientButton(
                            text: 'Send Reset Link',
                            onPressed: _isLoading ? null : _sendLink,
                            isLoading: _isLoading,
                            icon: Icons.send_rounded,
                          ),
                          const SizedBox(height: 20),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('Remember it? ',
                                  style: GoogleFonts.inter(
                                      fontSize: 13, color: vibe.textSecondary)),
                              GestureDetector(
                                onTap: () => Navigator.pushReplacement(
                                  context,
                                  FadePageRoute(page: const MYLoginScreen()),
                                ),
                                child: Text('Log In',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: vibe.gradientStart,
                                    )),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('New here? ',
                                  style: GoogleFonts.inter(
                                      fontSize: 13, color: vibe.textSecondary)),
                              GestureDetector(
                                onTap: () => Navigator.pushReplacement(
                                  context,
                                  FadePageRoute(
                                      page: const MyRegistrationScreen()),
                                ),
                                child: Text('Register',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: vibe.gradientStart,
                                    )),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ).animate().fadeIn(delay: 260.ms).slideY(begin: 0.1),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
