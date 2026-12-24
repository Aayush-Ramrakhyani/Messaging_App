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
  static const int _maxPhotos = 6;

  final _captionController = TextEditingController();
  final _picker = ImagePicker();
  final PageController _previewController = PageController();

  final List<File> _newPics = [];
  List<String> _existingPostPics = [];
  int _previewPage = 0;
  String? username;
  bool _isLoading = false;
  bool get _isEditMode => widget.document1 != null;
  int get _totalPhotoCount => _existingPostPics.length + _newPics.length;

  @override
  void initState() {
    super.initState();
    _loadData();
    _captionController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _captionController.dispose();
    _previewController.dispose();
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
          _existingPostPics = resolvePostImages(data);
        });
      }
    }
  }

  Future<void> _pickFromGallery() async {
    final remaining = _maxPhotos - _totalPhotoCount;
    if (remaining <= 0) {
      _showMaxLimitSnack();
      return;
    }
    final picked = await _picker.pickMultiImage(imageQuality: 80);
    if (picked.isEmpty || !mounted) return;
    final added = picked.take(remaining).map((xf) => File(xf.path)).toList();
    setState(() {
      _newPics.addAll(added);
      _previewPage = _totalPhotoCount - 1;
    });
    if (picked.length > remaining) {
      _showMaxLimitSnack();
    }
  }

  Future<void> _pickFromCamera() async {
    if (_totalPhotoCount >= _maxPhotos) {
      _showMaxLimitSnack();
      return;
    }
    final picked =
        await _picker.pickImage(source: ImageSource.camera, imageQuality: 80);
    if (picked == null || !mounted) return;
    setState(() {
      _newPics.add(File(picked.path));
      _previewPage = _totalPhotoCount - 1;
    });
  }

  void _showMaxLimitSnack() {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text('Maximum $_maxPhotos photos per post.'),
    ));
  }

  void _removePhotoAt(int index) {
    setState(() {
      if (index < _existingPostPics.length) {
        _existingPostPics.removeAt(index);
      } else {
        _newPics.removeAt(index - _existingPostPics.length);
      }
      if (_totalPhotoCount == 0) {
        _previewPage = 0;
      } else if (_previewPage >= _totalPhotoCount) {
        _previewPage = _totalPhotoCount - 1;
      }
    });
  }

  void _showSourcePicker() {
    final vibe = context.vibe;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: vibe.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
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
                title: Text('Choose Photos from Gallery',
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500, color: vibe.textPrimary)),
                subtitle: Text('Select up to $_maxPhotos photos',
                    style: GoogleFonts.inter(
                        fontSize: 12, color: vibe.textSecondary)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickFromGallery();
                },
              ),
              ListTile(
                leading:
                    Icon(Icons.camera_alt_rounded, color: vibe.gradientStart),
                title: Text('Take a Photo',
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500, color: vibe.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  _pickFromCamera();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadPost() async {
    if (_totalPhotoCount == 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
        content: Text('Please select at least one photo.',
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
      final batchId = _isEditMode
          ? widget.document1!
          : DateTime.now().millisecondsSinceEpoch.toString();
      final uploadedUrls = <String>[];
      for (int i = 0; i < _newPics.length; i++) {
        final ref = FirebaseStorage.instance
            .ref()
            .child('post')
            .child('${batchId}_${i}_${DateTime.now().microsecondsSinceEpoch}');
        await ref.putFile(_newPics[i]);
        uploadedUrls.add(await ref.getDownloadURL());
      }

      final allUrls = [..._existingPostPics, ...uploadedUrls];

      final postData = {
        'uid': widget.user!.uid,
        'username': username ?? '',
        'caption': _captionController.text.trim(),
        'postpic': allUrls.first,
        'postPics': allUrls,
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

  Widget _buildMediaAt(int index, {BoxFit fit = BoxFit.cover}) {
    if (index < _existingPostPics.length) {
      return Image.network(
        _existingPostPics[index],
        width: double.infinity,
        fit: fit,
        errorBuilder: (_, __, ___) => _imagePlaceholder(context),
      );
    }
    return Image.file(
      _newPics[index - _existingPostPics.length],
      width: double.infinity,
      fit: fit,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final showBack = widget.showBackButton ?? _isEditMode;
    final hasImage = _totalPhotoCount > 0;
    final safePage = hasImage ? _previewPage.clamp(0, _totalPhotoCount - 1) : 0;

    return Scaffold(
      backgroundColor: vibe.scaffoldBg,
      body: Column(
        children: [
          VibeHeader(
            title: _isEditMode ? 'Edit Post' : 'Create Post',
            subtitle: _isEditMode
                ? 'Update your caption or photos'
                : 'Share photos or a carousel with friends',
            showBack: showBack,
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding:
                  EdgeInsets.fromLTRB(20, 20, 20, showBack ? 32 : 104),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Vibe3DTiltCard(
                    maxTilt: 0.035,
                    borderRadius: BorderRadius.circular(20),
                    child: GestureDetector(
                      onTap: !hasImage ? _showSourcePicker : null,
                      child: Container(
                        height: 256,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: vibe.cardBg,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: hasImage
                                ? vibe.gradientStart.withValues(alpha: 0.4)
                                : vibe.border,
                            width: 1.3,
                          ),
                          boxShadow: vibe.cardShadow,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (!hasImage)
                              _imagePlaceholder(context)
                            else
                              PageView.builder(
                                controller: _previewController,
                                itemCount: _totalPhotoCount,
                                onPageChanged: (i) =>
                                    setState(() => _previewPage = i),
                                itemBuilder: (_, i) => _buildMediaAt(i),
                              ),
                            if (_totalPhotoCount > 1)
                              Positioned(
                                top: 12,
                                right: 12,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    '${safePage + 1}/$_totalPhotoCount',
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            if (hasImage)
                              Positioned(
                                right: 12,
                                bottom: 12,
                                child: GestureDetector(
                                  onTap: _showSourcePicker,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.62),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.add_a_photo_rounded,
                                            color: Colors.white, size: 15),
                                        const SizedBox(width: 5),
                                        Text(
                                          _totalPhotoCount < _maxPhotos
                                              ? 'Add Photos'
                                              : 'Full (6/6)',
                                          style: GoogleFonts.inter(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ).animate().fadeIn(delay: 90.ms).slideY(begin: 0.08),
                  if (hasImage) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 66,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: _totalPhotoCount +
                            (_totalPhotoCount < _maxPhotos ? 1 : 0),
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          if (idx == _totalPhotoCount) {
                            return GestureDetector(
                              onTap: _showSourcePicker,
                              child: Container(
                                width: 66,
                                decoration: BoxDecoration(
                                  color: vibe.gradientStart
                                      .withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: vibe.gradientStart
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: Icon(Icons.add_rounded,
                                    color: vibe.gradientStart, size: 26),
                              ),
                            );
                          }
                          final selected = idx == safePage;
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  setState(() => _previewPage = idx);
                                  if (_previewController.hasClients) {
                                    _previewController.animateToPage(
                                      idx,
                                      duration:
                                          const Duration(milliseconds: 220),
                                      curve: Curves.easeOut,
                                    );
                                  }
                                },
                                child: Container(
                                  width: 66,
                                  height: 66,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: selected
                                          ? vibe.gradientStart
                                          : vibe.border,
                                      width: selected ? 2 : 1,
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: _buildMediaAt(idx),
                                ),
                              ),
                              Positioned(
                                top: 3,
                                right: 3,
                                child: GestureDetector(
                                  onTap: () => _removePhotoAt(idx),
                                  child: Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.7),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.close_rounded,
                                        size: 13, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Container(
                    decoration: BoxDecoration(
                      color: vibe.cardBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: vibe.glassBorder),
                      boxShadow: vibe.cardShadow,
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Caption',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: vibe.textPrimary,
                              ),
                            ),
                            Text(
                              '${_captionController.text.length}/300',
                              style: GoogleFonts.inter(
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
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            color: vibe.textPrimary,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: 'Write something about your post...',
                            hintStyle: GoogleFonts.inter(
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
    );
  }

  Widget _imagePlaceholder(BuildContext context) {
    final vibe = context.vibe;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
            color: vibe.gradientStart.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(Icons.add_photo_alternate_outlined,
              color: vibe.gradientStart, size: 32),
        ),
        const SizedBox(height: 14),
        Text(
          'Tap to choose a photo',
          style: GoogleFonts.plusJakartaSans(
            color: vibe.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Gallery or Camera',
          style: GoogleFonts.inter(
            color: vibe.textSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
