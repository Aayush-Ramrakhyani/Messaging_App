// Vibe — Social & Messaging App
import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';

/// Real-time 1-to-1 chat screen.
/// Features: live friend online/last-seen header, animated typing dots,
/// image & text messages, zoomable image Hero viewer, and long-press reactions.
class ChatScreen extends StatefulWidget {
  final String friendId;
  final String friendName;
  final String myId;
  final String myName;

  const ChatScreen({
    super.key,
    required this.friendId,
    required this.friendName,
    required this.myId,
    required this.myName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  bool _isSending = false;
  Timer? _typingTimer;
  int _lastMsgCount = 0;

  static const _reactionEmojis = ['❤️', '😂', '😮', '👍', '🔥'];

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _scrollController.dispose();
    _typingTimer?.cancel();
    _firestore
        .collection('typing')
        .doc(widget.myId)
        .delete()
        .catchError((_) {});
    super.dispose();
  }

  void _onTextChanged() {
    if (_controller.text.isNotEmpty) {
      _firestore.collection('typing').doc(widget.myId).set({
        'isTyping': true,
        'to': widget.friendId,
      });
      _typingTimer?.cancel();
      _typingTimer = Timer(const Duration(seconds: 3), () {
        _firestore.collection('typing').doc(widget.myId).delete();
      });
    } else {
      _typingTimer?.cancel();
      _firestore.collection('typing').doc(widget.myId).delete();
    }
  }

  void _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;

    _controller.clear();
    _typingTimer?.cancel();
    _firestore.collection('typing').doc(widget.myId).delete();

    setState(() => _isSending = true);
    try {
      await _firestore.collection('chats').add({
        'senderId': widget.myId,
        'receiverId': widget.friendId,
        'participants': [widget.myId, widget.friendId],
        'message': text,
        'type': 'text',
        'timestamp': FieldValue.serverTimestamp(),
      });
      await _firestore.collection('notifications').add({
        'receiverId': widget.friendId,
        'message': text,
        'senderName': widget.myName,
        'timestamp': FieldValue.serverTimestamp(),
      });
      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Failed to send message.'),
        duration: Duration(seconds: 2),
      ));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  void _sendImage() async {
    final picked =
        await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked == null) return;

    setState(() => _isSending = true);
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('chat_images')
          .child('${widget.myId}_${DateTime.now().millisecondsSinceEpoch}');
      await ref.putFile(File(picked.path));
      final url = await ref.getDownloadURL();

      await _firestore.collection('chats').add({
        'senderId': widget.myId,
        'receiverId': widget.friendId,
        'participants': [widget.myId, widget.friendId],
        'message': '',
        'imageUrl': url,
        'type': 'image',
        'timestamp': FieldValue.serverTimestamp(),
      });
      _scrollToBottom();
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('Failed to send image.'),
        duration: Duration(seconds: 2),
      ));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _toggleReaction(
      DocumentReference docRef, Map<String, dynamic> current, String emoji) async {
    final existing = current[widget.myId] as String?;
    if (existing == emoji) {
      await docRef.update({'reactions.${widget.myId}': FieldValue.delete()});
    } else {
      await docRef.update({'reactions.${widget.myId}': emoji});
    }
  }

  void _showReactionPicker(
      DocumentReference docRef, Map<String, dynamic> reactions) {
    HapticFeedback.mediumImpact();
    final vibe = context.vibe;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black26,
      builder: (ctx) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: vibe.cardBg,
              borderRadius: BorderRadius.circular(32),
              border: Border.all(color: vibe.glassBorder),
              boxShadow: vibe.cardShadow,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: _reactionEmojis.map((emoji) {
                final selected = reactions[widget.myId] == emoji;
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    _toggleReaction(docRef, reactions, emoji);
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: selected
                          ? vibe.gradientStart.withValues(alpha: 0.22)
                          : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                    child: Text(emoji, style: const TextStyle(fontSize: 24)),
                  ),
                );
              }).toList(),
            ),
          ).animate().scale(
                duration: 200.ms,
                curve: Curves.elasticOut,
                begin: const Offset(0.7, 0.7),
              ),
        ),
      ),
    );
  }

  String _formatDate(Timestamp timestamp) {
    final date = timestamp.toDate();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    if (date.isAfter(today)) return 'Today';
    if (date.isAfter(yesterday)) return 'Yesterday';
    return DateFormat('dd/MM/yyyy').format(date);
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Scaffold(
      body: AuroraBackground(
        topIntensity: 0.4,
        animate: false,
        child: Column(
          children: [
            // Live friend header with avatar + online status
            StreamBuilder<DocumentSnapshot>(
              stream: _firestore
                  .collection('Users')
                  .doc(widget.friendId)
                  .snapshots(),
              builder: (context, userSnap) {
                final u = userSnap.data?.data() as Map<String, dynamic>?;
                final pic = u?['profilepic'] as String? ?? '';
                final isOnline = u?['isOnline'] as bool? ?? false;
                final lastSeen = u?['lastSeen'] as Timestamp?;
                final statusText = isOnline
                    ? 'Online now'
                    : (lastSeen != null
                        ? 'Last seen ${formatRelativeTime(lastSeen)}'
                        : 'Vibe chat');

                return VibeHeader(
                  title: widget.friendName,
                  subtitle: statusText,
                  leading: VibeAvatar(
                    imageUrl: pic,
                    name: widget.friendName,
                    radius: 20,
                    isOnline: isOnline,
                  ),
                );
              },
            ),

            // Message list
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: _firestore
                    .collection('chats')
                    .where('participants', arrayContains: widget.myId)
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const VibeEmptyState(
                      icon: Icons.error_outline_rounded,
                      title: 'Error loading messages',
                      subtitle: 'Please try again.',
                    );
                  }

                  final docs = (snapshot.data?.docs ?? []).where((doc) {
                    final d = doc.data() as Map<String, dynamic>;
                    return (d['senderId'] == widget.myId &&
                            d['receiverId'] == widget.friendId) ||
                        (d['receiverId'] == widget.myId &&
                            d['senderId'] == widget.friendId);
                  }).toList();

                  if (docs.isEmpty) {
                    return const VibeEmptyState(
                      icon: Icons.waving_hand_rounded,
                      title: 'No messages yet',
                      subtitle: 'Say hello to start the conversation!',
                    );
                  }

                  if (docs.length > _lastMsgCount) {
                    _lastMsgCount = docs.length;
                    WidgetsBinding.instance
                        .addPostFrameCallback((_) => _scrollToBottom());
                  }

                  String previousDate = '';
                  return ListView.builder(
                    controller: _scrollController,
                    reverse: true,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final msg = doc.data() as Map<String, dynamic>;
                      final bool isMe = msg['senderId'] == widget.myId;
                      final timestamp = msg['timestamp'] as Timestamp?;
                      final String messageDate =
                          timestamp != null ? _formatDate(timestamp) : '';
                      final bool showDate =
                          messageDate != previousDate && messageDate.isNotEmpty;
                      previousDate = messageDate;
                      final String type = msg['type'] as String? ?? 'text';
                      final String text = msg['message'] as String? ?? '';
                      final String? imageUrl = msg['imageUrl'] as String?;
                      final reactions = Map<String, dynamic>.from(
                          (msg['reactions'] as Map?) ?? {});

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (showDate)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: vibe.elevatedBg,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: vibe.glassBorder),
                                  ),
                                  child: Text(
                                    messageDate,
                                    style: GoogleFonts.poppins(
                                      color: vibe.textSecondary,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Align(
                            alignment: isMe
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: GestureDetector(
                              onLongPress: () => _showReactionPicker(
                                  doc.reference, reactions),
                              child: Column(
                                crossAxisAlignment: isMe
                                    ? CrossAxisAlignment.end
                                    : CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    constraints: BoxConstraints(
                                      maxWidth:
                                          MediaQuery.of(context).size.width *
                                              0.74,
                                    ),
                                    margin: const EdgeInsets.symmetric(
                                        vertical: 3, horizontal: 12),
                                    padding: type == 'image'
                                        ? const EdgeInsets.all(5)
                                        : const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 10),
                                    decoration: BoxDecoration(
                                      gradient: isMe
                                          ? vibe.sentBubbleGradient
                                          : null,
                                      color: isMe ? null : vibe.receivedBubble,
                                      borderRadius: BorderRadius.only(
                                        topLeft: const Radius.circular(18),
                                        topRight: const Radius.circular(18),
                                        bottomLeft:
                                            Radius.circular(isMe ? 18 : 4),
                                        bottomRight:
                                            Radius.circular(isMe ? 4 : 18),
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: (isMe
                                                  ? vibe.gradientEnd
                                                  : Colors.black)
                                              .withValues(alpha: 0.09),
                                          blurRadius: 8,
                                          offset: const Offset(0, 3),
                                        ),
                                      ],
                                    ),
                                    child: Column(
                                      crossAxisAlignment: isMe
                                          ? CrossAxisAlignment.end
                                          : CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (type == 'image' && imageUrl != null)
                                          GestureDetector(
                                            onTap: () => Navigator.push(
                                              context,
                                              FadePageRoute(
                                                page: _ChatImageViewer(
                                                  imageUrl: imageUrl,
                                                  heroTag: 'chat_${doc.id}',
                                                ),
                                              ),
                                            ),
                                            child: Hero(
                                              tag: 'chat_${doc.id}',
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(13),
                                                child: Image.network(
                                                  imageUrl,
                                                  width: 220,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, __, ___) =>
                                                      const Icon(
                                                          Icons.broken_image,
                                                          size: 60),
                                                ),
                                              ),
                                            ),
                                          )
                                        else
                                          Text(
                                            text,
                                            style: GoogleFonts.poppins(
                                              fontSize: 14,
                                              color: isMe
                                                  ? Colors.white
                                                  : vibe.textPrimary,
                                            ),
                                          ),
                                        if (timestamp != null) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            DateFormat('h:mm a')
                                                .format(timestamp.toDate()),
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: isMe
                                                  ? Colors.white70
                                                  : vibe.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (reactions.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 18),
                                      child: _ReactionPill(reactions: reactions),
                                    ),
                                ],
                              ),
                            ),
                          )
                              .animate()
                              .slideX(
                                begin: isMe ? 0.12 : -0.12,
                                duration: 220.ms,
                                curve: Curves.easeOutCubic,
                              )
                              .fadeIn(duration: 180.ms),
                        ],
                      );
                    },
                  );
                },
              ),
            ),

            // Typing indicator
            StreamBuilder<DocumentSnapshot>(
              stream: _firestore
                  .collection('typing')
                  .doc(widget.friendId)
                  .snapshots(),
              builder: (context, snap) {
                final data = snap.data?.data() as Map<String, dynamic>?;
                final isTyping =
                    data?['isTyping'] == true && data?['to'] == widget.myId;
                if (!isTyping) return const SizedBox.shrink();
                return TypingDotsBubble(friendName: widget.friendName)
                    .animate()
                    .fadeIn(duration: 180.ms);
              },
            ),

            // Input bar
            Container(
              decoration: BoxDecoration(
                color: vibe.cardBg,
                border: Border(top: BorderSide(color: vibe.divider)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.image_outlined,
                            color: vibe.gradientStart),
                        onPressed: _isSending ? null : _sendImage,
                      ),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: vibe.scaffoldBg,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: vibe.border),
                          ),
                          child: TextField(
                            controller: _controller,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendMessage(),
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              color: vibe.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Message…',
                              hintStyle:
                                  GoogleFonts.poppins(color: vibe.textHint),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _isSending
                          ? SizedBox(
                              width: 42,
                              height: 42,
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: vibe.gradientEnd,
                                  ),
                                ),
                              ),
                            )
                          : Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                gradient: vibe.primaryGradient,
                                shape: BoxShape.circle,
                                boxShadow: vibe.buttonShadow,
                              ),
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(Icons.send_rounded,
                                    color: Colors.white, size: 20),
                                onPressed: _sendMessage,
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
    );
  }
}

class _ReactionPill extends StatelessWidget {
  final Map<String, dynamic> reactions;
  const _ReactionPill({required this.reactions});

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final unique = reactions.values.map((e) => e.toString()).toSet().take(3);

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: vibe.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: vibe.glassBorder),
        boxShadow: vibe.cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final emoji in unique)
            Text(emoji, style: const TextStyle(fontSize: 13)),
          if (reactions.length > 1) ...[
            const SizedBox(width: 4),
            Text(
              '${reactions.length}',
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: vibe.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChatImageViewer extends StatelessWidget {
  final String imageUrl;
  final String heroTag;
  const _ChatImageViewer({required this.imageUrl, required this.heroTag});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.4),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.0,
          child: Hero(
            tag: heroTag,
            child: Image.network(imageUrl, fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }
}
