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
import 'package:my_project1/Custom_Widget/vibe_3d.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/dashboardscreen.dart';

/// Create or edit a post.
/// [document1] == null → create mode; [document1] != null → edit mode.
/// [showBackButton] defaults to edit mode so embedded Dashboard tabs omit it.
// ignore: must_be_immutable
class MyPostScreen extends StatefulWidget {
  User? user;
  String? document1;
  final bool? showBackButton;

  MyPostScreen({
    super.key,
    required this.user,
    this.document1,
    this.showBackButton,
  });

  @override
  State<MyPostScreen> createState() => _MyPostScreenState();
}

class _MyPostScreenState extends State<MyPostScreen> {
  final _captionController = TextEditingController();
  final _picker = ImagePicker();

  File? _pic;
  String? username;
  String? _existingPostPic;
  bool _isLoading = false;
  bool get _isEditMode => widget.document1 != null;

  @override
  void initState() {
    super.initState();
    _loadData();
    _captionController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final userDoc = await FirebaseFirestore.instance
        .collection('Users')
        .doc(widget.user!.uid)
        .get();
    if (!mounted) return;
    setState(() => username = userDoc.data()?['name'] as String? ?? '');

    if (_isEditMode) {
      final postDoc = await FirebaseFirestore.instance
          .collection('MyPost')
          .doc(widget.document1)
          .get();
      if (!mounted) return;
      final data = postDoc.data();
      if (data != null) {
        setState(() {
          _captionController.text = data['caption'] as String? ?? '';
          _existingPostPic = data['postpic'] as String?;
        });
      }
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 80);
    if (picked != null) setState(() => _pic = File(picked.path));
  }

  void _showSourcePicker() {
    final vibe = context.vibe;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: vibe.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: vibe.textHint.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                leading: Icon(Icons.photo_library_rounded,
                    color: vibe.gradientStart),
                title: Text('Choose from Gallery',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w500, color: vibe.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading:
                    Icon(Icons.camera_alt_rounded, color: vibe.gradientEnd),
                title: Text('Take a Photo',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w500, color: vibe.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickImage(ImageSource.camera);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadPost() async {
    if (_pic == null && !_isEditMode) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
        content: Text('Please select an image.',
            style: TextStyle(color: Colors.white)),
      ));
      return;
    }
    if (_captionController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
        content: Text('Please add a caption.',
            style: TextStyle(color: Colors.white)),
      ));
      return;
    }

    setState(() => _isLoading = true);
    try {
      String? imageURL = _existingPostPic;
      if (_pic != null) {
        final docId = _isEditMode
            ? widget.document1!
            : DateTime.now().millisecondsSinceEpoch.toString();
        final ref = FirebaseStorage.instance.ref().child('post').child(docId);
        await ref.putFile(_pic!);
        imageURL = await ref.getDownloadURL();
      }

      final postData = {
        'uid': widget.user!.uid,
        'username': username ?? '',
        'caption': _captionController.text.trim(),
        'postpic': imageURL ?? '',
      };

      if (_isEditMode) {
        await FirebaseFirestore.instance
            .collection('MyPost')
            .doc(widget.document1)
            .update(postData);
      } else {
        await FirebaseFirestore.instance.collection('MyPost').doc().set({
          ...postData,
          'timestamp': FieldValue.serverTimestamp(),
          'likes': [],
        });
      }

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
        content: Text('Failed to save post.',
            style: TextStyle(color: Colors.white)),
      ));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final showBack = widget.showBackButton ?? _isEditMode;
    final hasImage = _pic != null || (_existingPostPic?.isNotEmpty == true);

    Widget imagePreview;
    if (_pic != null) {
      imagePreview = Image.file(_pic!, width: double.infinity, fit: BoxFit.cover);
    } else if (_existingPostPic?.isNotEmpty == true) {
      imagePreview = Image.network(
        _existingPostPic!,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _imagePlaceholder(context),
      );
    } else {
      imagePreview = _imagePlaceholder(context);
    }

    return Scaffold(
      body: AuroraBackground(
        topIntensity: 0.55,
        animate: false,
        child: Column(
          children: [
            VibeHeader(
              title: _isEditMode ? 'Edit Post' : 'Create Post',
              subtitle: _isEditMode
                  ? 'Refine your caption or photo'
                  : 'Share a moment with your circle',
              showBack: showBack,
              onBack: () => Navigator.pop(context),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                    20, 20, 20, showBack ? 32 : 104),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Vibe3DTiltCard(
                      maxTilt: 0.04,
                      borderRadius: BorderRadius.circular(22),
                      child: GestureDetector(
                        onTap: _showSourcePicker,
                        child: Container(
                          height: 260,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: vibe.cardBg,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: hasImage
                                  ? vibe.gradientStart.withValues(alpha: 0.4)
                                  : vibe.border,
                              width: 1.5,
                            ),
                            boxShadow: vibe.cardShadow,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              imagePreview,
                              if (hasImage)
                                Positioned(
                                  right: 12,
                                  bottom: 12,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.55),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.edit_rounded,
                                            color: Colors.white, size: 15),
                                        const SizedBox(width: 5),
                                        Text(
                                          'Change',
                                          style: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ).animate().fadeIn(delay: 90.ms).slideY(begin: 0.08),
                    const SizedBox(height: 18),
                    GlassContainer(
                      borderRadius: 20,
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Caption',
                                style: GoogleFonts.outfit(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: vibe.textPrimary,
                                ),
                              ),
                              Text(
                                '${_captionController.text.length}/300',
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: vibe.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _captionController,
                            maxLines: 4,
                            maxLength: 300,
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: vibe.textPrimary,
                            ),
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: 'Write something about your post...',
                              hintStyle: GoogleFonts.poppins(
                                  color: vibe.textHint, fontSize: 14),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 160.ms).slideY(begin: 0.08),
                    const SizedBox(height: 22),
                    GradientButton(
                      text: _isEditMode ? 'Update Post' : 'Share Post',
                      onPressed: _isLoading ? null : _uploadPost,
                      isLoading: _isLoading,
                      icon: _isEditMode
                          ? Icons.check_circle_outline_rounded
                          : Icons.send_rounded,
                    ).animate().fadeIn(delay: 220.ms),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder(BuildContext context) {
    final vibe = context.vibe;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            gradient: vibe.diagonalGradient,
            borderRadius: BorderRadius.circular(20),
            boxShadow: vibe.buttonShadow,
          ),
          child: const Icon(Icons.add_photo_alternate_outlined,
              color: Colors.white, size: 34),
        ),
        const SizedBox(height: 14),
        Text(
          'Tap to choose a photo',
          style: GoogleFonts.outfit(
            color: vibe.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Gallery or Camera',
          style: GoogleFonts.poppins(
            color: vibe.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
