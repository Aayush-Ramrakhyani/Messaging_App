// Vibe — Social & Messaging App
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/mycustombutton.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/services/vibe_service.dart';

const List<List<Color>> storyCardGradients = [
  [Color(0xFFFF7A00), Color(0xFFD49218)],
  [Color(0xFFD4A024), Color(0xFF9A5818)],
  [Color(0xFFE68A1E), Color(0xFFB45309)],
  [Color(0xFF2B2622), Color(0xFF524B44)],
];

/// Horizontal 24-hour Stories strip displayed at the top of the home feed.
class StoriesTray extends StatelessWidget {
  final String myId;
  final String myName;
  final String myPic;
  final Set<String> friendIds;
  final Set<String> blockedIds;

  const StoriesTray({
    super.key,
    required this.myId,
    required this.myName,
    required this.myPic,
    required this.friendIds,
    required this.blockedIds,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('stories')
          .where('expiresAt', isGreaterThan: Timestamp.now())
          .orderBy('expiresAt')
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        final Map<String, List<QueryDocumentSnapshot>> byUser = {};

        for (final doc in docs) {
          final d = doc.data() as Map<String, dynamic>;
          final uid = d['uid'] as String? ?? '';
          if (uid.isEmpty || blockedIds.contains(uid)) continue;
          if (uid != myId &&
              friendIds.isNotEmpty &&
              !friendIds.contains(uid)) {
            continue;
          }
          byUser.putIfAbsent(uid, () => []).add(doc);
        }

        final myStories = byUser.remove(myId) ?? [];
        final otherEntries = byUser.entries.toList();

        return Container(
          height: 112,
          margin: const EdgeInsets.only(top: 10, bottom: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  'Vibe Moments · 24h',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: vibe.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: 1 + otherEntries.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      final hasMine = myStories.isNotEmpty;
                      return GestureDetector(
                        onTap: () {
                          if (hasMine) {
                            Navigator.push(
                              context,
                              FadePageRoute(
                                page: StoryViewerScreen(
                                  stories: myStories,
                                  myId: myId,
                                  myName: myName,
                                ),
                              ),
                            );
                          } else {
                            Navigator.push(
                              context,
                              SlidePageRoute(
                                page: CreateStoryScreen(
                                  uid: myId,
                                  username: myName,
                                  profilePic: myPic,
                                ),
                              ),
                            );
                          }
                        },
                        child: SizedBox(
                          width: 64,
                          child: Column(
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  VibeAvatar(
                                    imageUrl: myPic,
                                    name: myName,
                                    radius: 25,
                                    showRing: hasMine,
                                  ),
                                  Positioned(
                                    right: -2,
                                    bottom: -2,
                                    child: GestureDetector(
                                      onTap: () => Navigator.push(
                                        context,
                                        SlidePageRoute(
                                          page: CreateStoryScreen(
                                            uid: myId,
                                            username: myName,
                                            profilePic: myPic,
                                          ),
                                        ),
                                      ),
                                      child: Container(
                                        width: 21,
                                        height: 21,
                                        decoration: BoxDecoration(
                                          gradient: vibe.primaryGradient,
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                              color: vibe.scaffoldBg, width: 2),
                                        ),
                                        child: const Icon(Icons.add,
                                            color: Colors.white, size: 13),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'Your Story',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: vibe.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final entry = otherEntries[index - 1];
                    final firstData =
                        entry.value.first.data() as Map<String, dynamic>;
                    final username =
                        firstData['username'] as String? ?? 'Friend';
                    final pic = firstData['profilepic'] as String? ?? '';
                    final allSeen = entry.value.every((doc) {
                      final d = doc.data() as Map<String, dynamic>;
                      final viewers = (d['viewers'] as List?) ?? [];
                      return viewers.contains(myId);
                    });

                    return GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        FadePageRoute(
                          page: StoryViewerScreen(
                            stories: entry.value,
                            myId: myId,
                            myName: myName,
                          ),
                        ),
                      ),
                      child: SizedBox(
                        width: 64,
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2.3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient:
                                    allSeen ? null : vibe.diagonalGradient,
                                border: allSeen
                                    ? Border.all(
                                        color: vibe.textHint
                                            .withValues(alpha: 0.45),
                                        width: 1.8)
                                    : null,
                              ),
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: vibe.scaffoldBg,
                                ),
                                child: VibeAvatar(
                                  imageUrl: pic,
                                  name: username,
                                  radius: 23,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: allSeen
                                    ? FontWeight.w400
                                    : FontWeight.w600,
                                color: vibe.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Screen to publish either a photo story or a stylized gradient text story.
class CreateStoryScreen extends StatefulWidget {
  final String uid;
  final String username;
  final String profilePic;

  const CreateStoryScreen({
    super.key,
    required this.uid,
    required this.username,
    required this.profilePic,
  });

  @override
  State<CreateStoryScreen> createState() => _CreateStoryScreenState();
}

class _CreateStoryScreenState extends State<CreateStoryScreen> {
  final _captionController = TextEditingController();
  final _picker = ImagePicker();
  File? _image;
  int _bgIndex = 0;
  bool _isTextMode = false;
  bool _isPosting = false;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 80);
    if (picked != null) {
      setState(() {
        _image = File(picked.path);
        _isTextMode = false;
      });
    }
  }

  Future<void> _publish() async {
    final text = _captionController.text.trim();
    if (!_isTextMode && _image == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Select a photo or switch to Text Story.'),
      ));
      return;
    }
    if (_isTextMode && text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Write something for your story.'),
      ));
      return;
    }

    setState(() => _isPosting = true);
    try {
      String mediaUrl = '';
      if (_image != null && !_isTextMode) {
        final ref = FirebaseStorage.instance
            .ref()
            .child('stories')
            .child('${widget.uid}_${DateTime.now().millisecondsSinceEpoch}');
        await ref.putFile(_image!);
        mediaUrl = await ref.getDownloadURL();
      }

      await VibeService.createStory(
        uid: widget.uid,
        username: widget.username,
        profilePic: widget.profilePic,
        type: _isTextMode ? 'text' : 'image',
        mediaUrl: mediaUrl,
        caption: text,
        bgIndex: _bgIndex,
      );

      if (!mounted) return;
      Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.error,
        content: Text('Failed to post story.'),
      ));
    } finally {
      if (mounted) setState(() => _isPosting = false);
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
            title: 'New Story',
            subtitle: 'Visible to friends for 24 hours',
            actions: [
              TextButton.icon(
                onPressed: () => setState(() => _isTextMode = !_isTextMode),
                icon: Icon(
                  _isTextMode
                      ? Icons.photo_library_outlined
                      : Icons.text_fields_rounded,
                  color: Colors.white,
                  size: 19,
                ),
                label: Text(
                  _isTextMode ? 'Photo' : 'Text',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Container(
                    height: 360,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: _isTextMode
                          ? LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: storyCardGradients[_bgIndex],
                            )
                          : null,
                      color: _isTextMode ? null : vibe.cardBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: vibe.glassBorder),
                      boxShadow: vibe.cardShadow,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _isTextMode
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: TextField(
                                controller: _captionController,
                                textAlign: TextAlign.center,
                                maxLines: 5,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Share a moment or mood…',
                                  hintStyle: GoogleFonts.plusJakartaSans(
                                    fontSize: 20,
                                    color: Colors.white70,
                                  ),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                ),
                              ),
                            ),
                          )
                        : GestureDetector(
                            onTap: () => _pickImage(ImageSource.gallery),
                            child: _image != null
                                ? Image.file(_image!, fit: BoxFit.cover)
                                : Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.add_a_photo_outlined,
                                          size: 48, color: vibe.gradientStart),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Tap to pick a photo',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                          color: vibe.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                  ),
                  const SizedBox(height: 16),
                  if (_isTextMode)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(storyCardGradients.length, (i) {
                        final selected = _bgIndex == i;
                        return GestureDetector(
                          onTap: () => setState(() => _bgIndex = i),
                          child: Container(
                            width: 38,
                            height: 38,
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  colors: storyCardGradients[i]),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: selected
                                    ? vibe.textPrimary
                                    : Colors.transparent,
                                width: 2.5,
                              ),
                            ),
                          ),
                        );
                      }),
                    )
                  else ...[
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickImage(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Gallery'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickImage(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Camera'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _captionController,
                      style: GoogleFonts.inter(color: vibe.textPrimary),
                      decoration: const InputDecoration(
                        hintText: 'Add a caption (optional)…',
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  GradientButton(
                    text: 'Share Story',
                    isLoading: _isPosting,
                    onPressed: _isPosting ? null : _publish,
                    icon: Icons.auto_awesome_rounded,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive story player with segmented progress bars, tap navigation,
/// viewer counts for own stories, and direct DM reply bar.
class StoryViewerScreen extends StatefulWidget {
  final List<QueryDocumentSnapshot> stories;
  final String myId;
  final String myName;

  const StoryViewerScreen({
    super.key,
    required this.stories,
    required this.myId,
    required this.myName,
  });

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress;
  final _replyController = TextEditingController();
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _progress = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _next();
        }
      });
    _startStory();
  }

  @override
  void dispose() {
    _progress.dispose();
    _replyController.dispose();
    super.dispose();
  }

  void _startStory() {
    final doc = widget.stories[_index];
    VibeService.markStoryViewed(doc.id, widget.myId).catchError((_) {});
    _progress.forward(from: 0);
  }

  void _next() {
    if (_index + 1 < widget.stories.length) {
      setState(() => _index++);
      _startStory();
    } else if (mounted) {
      Navigator.pop(context);
    }
  }

  void _prev() {
    if (_index > 0) {
      setState(() => _index--);
      _startStory();
    } else {
      _progress.forward(from: 0);
    }
  }

  Future<void> _sendReply(String targetUid) async {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;
    _replyController.clear();
    await VibeService.sendDirectMessage(
      myId: widget.myId,
      myName: widget.myName,
      friendId: targetUid,
      text: 'Replied to your story: $text',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text('Reply sent to chat!'),
      duration: Duration(seconds: 2),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.stories[_index];
    final data = doc.data() as Map<String, dynamic>;
    final uid = data['uid'] as String? ?? '';
    final username = data['username'] as String? ?? 'User';
    final pic = data['profilepic'] as String? ?? '';
    final type = data['type'] as String? ?? 'image';
    final mediaUrl = data['mediaUrl'] as String? ?? '';
    final caption = data['caption'] as String? ?? '';
    final bgIdx = (data['bgIndex'] as int? ?? 0) % storyCardGradients.length;
    final createdAt = data['createdAt'] as Timestamp?;
    final viewers = (data['viewers'] as List?) ?? [];
    final isOwn = uid == widget.myId;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onLongPressStart: (_) => _progress.stop(),
        onLongPressEnd: (_) => _progress.forward(),
        onTapUp: (d) {
          final w = MediaQuery.of(context).size.width;
          if (d.globalPosition.dx < w * 0.35) {
            _prev();
          } else {
            _next();
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (type == 'text')
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: storyCardGradients[bgIdx],
                  ),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(
                      caption,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              )
            else if (mediaUrl.isNotEmpty)
              Image.network(
                mediaUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Center(
                    child: Icon(Icons.broken_image,
                        color: Colors.white, size: 64)),
              ),

            // Top progress & author header
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _progress,
                      builder: (_, __) => Row(
                        children: List.generate(widget.stories.length, (i) {
                          final value = i < _index
                              ? 1.0
                              : (i == _index ? _progress.value : 0.0);
                          return Expanded(
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              height: 3,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.3),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: value.clamp(0.0, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        VibeAvatar(imageUrl: pic, name: username, radius: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                username,
                                style: GoogleFonts.inter(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                formatRelativeTime(createdAt),
                                style: GoogleFonts.inter(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isOwn)
                          IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.white),
                            onPressed: () async {
                              await VibeService.deleteStory(doc.id);
                              if (!context.mounted) return;
                              Navigator.pop(context);
                            },
                          ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.white),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Bottom caption / viewers / DM reply
            Positioned(
              left: 16,
              right: 16,
              bottom: 24,
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (type == 'image' && caption.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          caption,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    if (isOwn)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.visibility_outlined,
                                color: Colors.white, size: 17),
                            const SizedBox(width: 6),
                            Text(
                              '${viewers.length} views',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: Colors.white30),
                              ),
                              child: TextField(
                                controller: _replyController,
                                onTap: () => _progress.stop(),
                                onSubmitted: (_) => _sendReply(uid),
                                style: const TextStyle(color: Colors.white),
                                decoration: const InputDecoration(
                                  hintText: 'Reply to story…',
                                  hintStyle: TextStyle(color: Colors.white70),
                                  border: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  filled: false,
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: () {
                              HapticFeedback.lightImpact();
                              _sendReply(uid);
                            },
                            icon: const Icon(Icons.send_rounded,
                                color: Colors.white),
                          ),
                        ],
                      ),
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

/// Ensures FirebaseAuth currentUser helper is imported safely if needed.
String? currentVibeUid() => FirebaseAuth.instance.currentUser?.uid;
