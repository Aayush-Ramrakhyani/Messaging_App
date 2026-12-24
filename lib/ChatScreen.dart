// Vibe — Social & Messaging App
import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_chat_widgets.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/services/vibe_service.dart';
import 'package:my_project1/shared_media_screen.dart';
import 'package:my_project1/user_profile_screen.dart';

/// Real-time 1-to-1 chat screen modeled on Signal / Telegram / iMessage.
/// Features: live friend online/last-seen header, real read receipts,
/// swipe-to-reply, edit, unsend, animated typing dots, image messages, and reactions.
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
  final TextEditingController _searchController = TextEditingController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  bool _isSending = false;
  bool _sendReadReceipts = true;
  bool _showSearch = false;
  String _searchQuery = '';
  Timer? _typingTimer;
  int _lastMsgCount = 0;
  final Set<String> _markedReadIds = {};
  ChatReplyTarget? _replyTarget;
  Set<String> _myBlocked = {};
  Set<String> _friendBlocked = {};
  StreamSubscription<DocumentSnapshot>? _myUserSub;
  StreamSubscription<DocumentSnapshot>? _friendUserSub;

  bool get _isBlockedByMe => _myBlocked.contains(widget.friendId);
  bool get _blocksMe => _friendBlocked.contains(widget.myId);
  bool get _isChatBlocked => _isBlockedByMe || _blocksMe;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.trim());
    });
    _listenSafetyAndPrivacy();
    _initReadState();
  }

  void _listenSafetyAndPrivacy() {
    _myUserSub =
        _firestore.collection('Users').doc(widget.myId).snapshots().listen((d) {
      if (!mounted || !d.exists) return;
      final data = d.data();
      if (data == null) return;
      setState(() {
        _sendReadReceipts = data['privacyReadReceipts'] as bool? ?? true;
        _myBlocked = ((data['blockedUsers'] as List?) ?? [])
            .map((e) => e.toString())
            .toSet();
      });
    }, onError: (_) {});

    _friendUserSub = _firestore
        .collection('Users')
        .doc(widget.friendId)
        .snapshots()
        .listen((d) {
      if (!mounted || !d.exists) return;
      final data = d.data();
      if (data == null) return;
      setState(() {
        _friendBlocked = ((data['blockedUsers'] as List?) ?? [])
            .map((e) => e.toString())
            .toSet();
      });
    }, onError: (_) {});
  }

  Future<void> _initReadState() async {
    try {
      final doc =
          await _firestore.collection('Users').doc(widget.myId).get();
      if (mounted) {
        setState(() {
          _sendReadReceipts =
              doc.data()?['privacyReadReceipts'] as bool? ?? true;
        });
      }
      await VibeService.markDirectMessagesRead(
        myId: widget.myId,
        friendId: widget.friendId,
        unreadDocs: const [],
        sendReadReceipts: false,
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _myUserSub?.cancel();
    _friendUserSub?.cancel();
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _searchController.dispose();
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
    if (text.isEmpty || _isSending || _isChatBlocked) return;

    final reply = _replyTarget;
    _controller.clear();
    setState(() {
      _replyTarget = null;
      _isSending = true;
    });
    _typingTimer?.cancel();
    _firestore.collection('typing').doc(widget.myId).delete();

    try {
      await VibeService.sendDirectMessage(
        myId: widget.myId,
        myName: widget.myName,
        friendId: widget.friendId,
        text: text,
        replyToId: reply?.id,
        replyToText: reply?.previewText,
        replyToSender: reply?.senderName,
      );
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
    if (_isChatBlocked) return;
    final picked =
        await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked == null) return;

    final reply = _replyTarget;
    setState(() {
      _replyTarget = null;
      _isSending = true;
    });
    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('chat_images')
          .child('${widget.myId}_${DateTime.now().millisecondsSinceEpoch}');
      await ref.putFile(File(picked.path));
      final url = await ref.getDownloadURL();

      await VibeService.sendDirectMessage(
        myId: widget.myId,
        myName: widget.myName,
        friendId: widget.friendId,
        type: 'image',
        imageUrl: url,
        replyToId: reply?.id,
        replyToText: reply?.previewText,
        replyToSender: reply?.senderName,
      );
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
      backgroundColor: vibe.scaffoldBg,
      body: Column(
        children: [
          StreamBuilder<DocumentSnapshot>(
            stream: _firestore
                .collection('Users')
                .doc(widget.friendId)
                .snapshots(),
            builder: (context, userSnap) {
              final u = userSnap.data?.data() as Map<String, dynamic>?;
              final pic = u?['profilepic'] as String? ?? '';
              final showOnline = u?['privacyShowOnline'] as bool? ?? true;
              final isOnline =
                  showOnline && (u?['isOnline'] as bool? ?? false);
              final lastSeen = u?['lastSeen'] as Timestamp?;
              final statusText = isOnline
                  ? 'Online'
                  : (showOnline && lastSeen != null
                      ? 'Last seen ${formatRelativeTime(lastSeen)}'
                      : 'Direct chat');

              return VibeHeader(
                title: widget.friendName,
                subtitle: statusText,
                leading: VibeAvatar(
                  imageUrl: pic,
                  name: widget.friendName,
                  radius: 19,
                  isOnline: isOnline,
                  onTap: () => Navigator.push(
                    context,
                    SlidePageRoute(
                      page: UserProfileScreen(
                        userId: widget.friendId,
                        initialName: widget.friendName,
                        initialPic: pic,
                      ),
                    ),
                  ),
                ),
                actions: [
                  IconButton(
                    tooltip: 'Search chat',
                    icon: Icon(
                      _showSearch ? Icons.search_off_rounded : Icons.search_rounded,
                      color: Colors.white,
                    ),
                    onPressed: () {
                      setState(() {
                        _showSearch = !_showSearch;
                        if (!_showSearch) _searchController.clear();
                      });
                    },
                  ),
                  IconButton(
                    tooltip: 'Shared Media',
                    icon: const Icon(Icons.photo_library_outlined,
                        color: Colors.white),
                    onPressed: () => Navigator.push(
                      context,
                      SlidePageRoute(
                        page: SharedMediaScreen.direct(
                          title: widget.friendName,
                          myId: widget.myId,
                          friendId: widget.friendId,
                        ),
                      ),
                    ),
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Safety & options',
                    color: vibe.cardBg,
                    icon: const Icon(Icons.more_vert_rounded,
                        color: Colors.white),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    onSelected: (choice) async {
                      if (choice == 'profile') {
                        if (!mounted) return;
                        Navigator.push(
                          context,
                          SlidePageRoute(
                            page: UserProfileScreen(
                              userId: widget.friendId,
                              initialName: widget.friendName,
                              initialPic: pic,
                            ),
                          ),
                        );
                      } else if (choice == 'block') {
                        if (_isBlockedByMe) {
                          await VibeService.unblockUser(
                              widget.myId, widget.friendId);
                        } else {
                          final ok = await confirmBlockUserDialog(
                            context,
                            targetName: widget.friendName,
                          );
                          if (ok) {
                            await VibeService.blockUser(
                                widget.myId, widget.friendId);
                          }
                        }
                      } else if (choice == 'report') {
                        await showReportSheet(
                          context,
                          reportedBy: widget.myId,
                          targetType: 'user',
                          targetId: widget.friendId,
                          targetOwnerId: widget.friendId,
                          targetLabel: widget.friendName,
                        );
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'profile',
                        child: Row(
                          children: [
                            Icon(Icons.person_outline_rounded,
                                size: 18, color: vibe.gradientStart),
                            const SizedBox(width: 8),
                            Text('View Profile',
                                style: GoogleFonts.inter(
                                    color: vibe.textPrimary)),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'block',
                        child: Row(
                          children: [
                            const Icon(Icons.block_rounded,
                                size: 18, color: AppColors.error),
                            const SizedBox(width: 8),
                            Text(
                              _isBlockedByMe ? 'Unblock User' : 'Block User',
                              style: GoogleFonts.inter(color: AppColors.error),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'report',
                        child: Row(
                          children: [
                            Icon(Icons.flag_outlined,
                                size: 18, color: vibe.gradientStart),
                            const SizedBox(width: 8),
                            Text('Report User',
                                style: GoogleFonts.inter(
                                    color: vibe.textPrimary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),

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

                final unreadToMark = docs.where((doc) {
                  final d = doc.data() as Map<String, dynamic>;
                  return d['senderId'] == widget.friendId &&
                      d['isRead'] != true &&
                      !_markedReadIds.contains(doc.id);
                }).toList();
                if (unreadToMark.isNotEmpty) {
                  for (final d in unreadToMark) {
                    _markedReadIds.add(d.id);
                  }
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    VibeService.markDirectMessagesRead(
                      myId: widget.myId,
                      friendId: widget.friendId,
                      unreadDocs: unreadToMark,
                      sendReadReceipts: _sendReadReceipts,
                    ).catchError((_) {});
                  });
                }

                final visibleDocs = _searchQuery.isEmpty
                    ? docs
                    : docs.where((doc) {
                        final m = doc.data() as Map<String, dynamic>;
                        if (m['isDeleted'] == true) return false;
                        final msgText =
                            (m['message'] as String? ?? '').toLowerCase();
                        return msgText.contains(_searchQuery.toLowerCase());
                      }).toList();

                return Column(
                  children: [
                    if (_showSearch)
                      ChatSearchBar(
                        controller: _searchController,
                        matchCount: visibleDocs.length,
                        onClose: () {
                          _searchController.clear();
                          setState(() => _showSearch = false);
                        },
                      ),
                    Expanded(
                      child: visibleDocs.isEmpty
                          ? const VibeEmptyState(
                              icon: Icons.search_off_rounded,
                              title: 'No matching messages',
                              subtitle: 'Try a different keyword.',
                            )
                          : Builder(builder: (_) {
                              String previousDate = '';
                              return ListView.builder(
                                controller: _scrollController,
                                reverse: true,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                                itemCount: visibleDocs.length,
                                itemBuilder: (context, index) {
                                  final doc = visibleDocs[index];
                    final msg = doc.data() as Map<String, dynamic>;
                    final bool isMe = msg['senderId'] == widget.myId;
                    final bool isDeleted = msg['isDeleted'] == true;
                    final bool isEdited = msg['isEdited'] == true;
                    final timestamp = msg['timestamp'] as Timestamp?;
                    final String messageDate =
                        timestamp != null ? _formatDate(timestamp) : '';
                    final bool showDate =
                        messageDate != previousDate && messageDate.isNotEmpty;
                    previousDate = messageDate;
                    final String type = msg['type'] as String? ?? 'text';
                    final String text = msg['message'] as String? ?? '';
                    final String? imageUrl = msg['imageUrl'] as String?;
                    final replyToId = msg['replyToId'] as String?;
                    final replyToText = msg['replyToText'] as String? ?? '';
                    final replyToSender =
                        msg['replyToSender'] as String? ?? '';
                    final reactions = Map<String, dynamic>.from(
                        (msg['reactions'] as Map?) ?? {});

                    final previewForReply = type == 'image'
                        ? '📷 Photo'
                        : (type == 'post' ? '📌 Shared post' : text);
                    final senderLabel = isMe ? 'You' : widget.friendName;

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
                                  style: GoogleFonts.inter(
                                    color: vibe.textSecondary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        SwipeToReplyWrapper(
                          enabled: !isDeleted,
                          onReply: () => setState(() {
                            _replyTarget = ChatReplyTarget(
                              id: doc.id,
                              senderName: senderLabel,
                              previewText: previewForReply,
                            );
                          }),
                          child: Align(
                            alignment: isMe
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: GestureDetector(
                              onLongPress: isDeleted
                                  ? null
                                  : () => showMessageActionsSheet(
                                        context,
                                        myId: widget.myId,
                                        isMe: isMe,
                                        isDeleted: isDeleted,
                                        type: type,
                                        text: text,
                                        reactions: reactions,
                                        onReact: (emoji) => _toggleReaction(
                                            doc.reference, reactions, emoji),
                                        onReply: () => setState(() {
                                          _replyTarget = ChatReplyTarget(
                                            id: doc.id,
                                            senderName: senderLabel,
                                            previewText: previewForReply,
                                          );
                                        }),
                                        onEdit: (updated) =>
                                            VibeService.editMessage(
                                          docRef: doc.reference,
                                          newText: updated,
                                        ),
                                        onUnsend: () =>
                                            VibeService.unsendMessage(
                                          docRef: doc.reference,
                                        ),
                                      ),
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
                                        vertical: 2.5, horizontal: 12),
                                    padding: (type == 'image' && !isDeleted)
                                        ? const EdgeInsets.all(4)
                                        : const EdgeInsets.symmetric(
                                            horizontal: 14, vertical: 9),
                                    decoration: BoxDecoration(
                                      gradient: (isMe && !isDeleted)
                                          ? vibe.sentBubbleGradient
                                          : null,
                                      color: isDeleted
                                          ? vibe.elevatedBg
                                          : (isMe ? null : vibe.receivedBubble),
                                      border: isDeleted
                                          ? Border.all(color: vibe.border)
                                          : null,
                                      borderRadius: BorderRadius.only(
                                        topLeft: const Radius.circular(18),
                                        topRight: const Radius.circular(18),
                                        bottomLeft:
                                            Radius.circular(isMe ? 18 : 4),
                                        bottomRight:
                                            Radius.circular(isMe ? 4 : 18),
                                      ),
                                      boxShadow: isDeleted
                                          ? []
                                          : [
                                              BoxShadow(
                                                color: (isMe
                                                        ? vibe.gradientEnd
                                                        : Colors.black)
                                                    .withValues(alpha: 0.08),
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
                                        if (replyToId != null && !isDeleted)
                                          QuotedReplyBlock(
                                            senderName: replyToSender,
                                            text: replyToText,
                                            isSentBubble: isMe,
                                          ),
                                        if (isDeleted)
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.block_rounded,
                                                  size: 14,
                                                  color: vibe.textHint),
                                              const SizedBox(width: 6),
                                              Text(
                                                'This message was unsent',
                                                style: GoogleFonts.inter(
                                                  fontSize: 13,
                                                  fontStyle: FontStyle.italic,
                                                  color: vibe.textSecondary,
                                                ),
                                              ),
                                            ],
                                          )
                                        else if (type == 'image' &&
                                            imageUrl != null)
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
                                                    BorderRadius.circular(14),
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
                                        else if (type == 'post')
                                          SharedPostBubble(
                                            authorName: msg['sharedPostAuthor']
                                                    as String? ??
                                                '',
                                            caption: msg['sharedPostCaption']
                                                    as String? ??
                                                text,
                                            imageUrl:
                                                msg['sharedPostPic'] as String? ??
                                                    '',
                                            isSentBubble: isMe,
                                            onTapImage: () {
                                              final pic = msg['sharedPostPic']
                                                      as String? ??
                                                  '';
                                              if (pic.isEmpty) return;
                                              Navigator.push(
                                                context,
                                                FadePageRoute(
                                                  page: _ChatImageViewer(
                                                    imageUrl: pic,
                                                    heroTag: 'post_${doc.id}',
                                                  ),
                                                ),
                                              );
                                            },
                                          )
                                        else
                                          HighlightedMessageText(
                                            text: text,
                                            query: _searchQuery,
                                            isSentBubble: isMe,
                                            style: GoogleFonts.inter(
                                              fontSize: 14.5,
                                              height: 1.35,
                                              color: isMe
                                                  ? Colors.white
                                                  : vibe.textPrimary,
                                            ),
                                          ),
                                        if ((timestamp != null || isMe) &&
                                            !isDeleted) ...[
                                          const SizedBox(height: 3),
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (isEdited) ...[
                                                Text(
                                                  'edited · ',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    fontStyle: FontStyle.italic,
                                                    color: isMe
                                                        ? Colors.white70
                                                        : vibe.textSecondary,
                                                  ),
                                                ),
                                              ],
                                              if (timestamp != null)
                                                Text(
                                                  DateFormat('h:mm a').format(
                                                      timestamp.toDate()),
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    color: isMe
                                                        ? Colors.white70
                                                        : vibe.textSecondary,
                                                  ),
                                                ),
                                              if (isMe) ...[
                                                const SizedBox(width: 4),
                                                Icon(
                                                  timestamp == null
                                                      ? Icons.schedule_rounded
                                                      : (msg['isRead'] == true
                                                          ? Icons
                                                              .done_all_rounded
                                                          : Icons.done_rounded),
                                                  size: 13,
                                                  color: msg['isRead'] == true
                                                      ? const Color(0xFFFFF3C4)
                                                      : Colors.white70,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  if (reactions.isNotEmpty && !isDeleted)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 18),
                                      child: ReactionPill(reactions: reactions),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        )
                            .animate()
                            .slideX(
                              begin: isMe ? 0.08 : -0.08,
                              duration: 180.ms,
                              curve: Curves.easeOutCubic,
                            )
                            .fadeIn(duration: 160.ms),
                      ],
                    );
                  },
                );
              }),
            ),
          ],
        );
              },
            ),
          ),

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
                  .fadeIn(duration: 160.ms);
            },
          ),

          if (_isChatBlocked)
            Container(
              decoration: BoxDecoration(
                color: vibe.cardBg,
                border: Border(top: BorderSide(color: vibe.divider)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                  child: Row(
                    children: [
                      const Icon(Icons.block_rounded,
                          size: 18, color: AppColors.error),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _isBlockedByMe
                              ? 'You blocked ${widget.friendName}. Unblock to message.'
                              : 'You cannot send messages to this user.',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: vibe.textSecondary,
                          ),
                        ),
                      ),
                      if (_isBlockedByMe)
                        TextButton(
                          onPressed: () => VibeService.unblockUser(
                              widget.myId, widget.friendId),
                          child: const Text('Unblock'),
                        ),
                    ],
                  ),
                ),
              ),
            )
          else ...[
            if (_replyTarget != null)
              ReplyComposerBanner(
                target: _replyTarget!,
                onCancel: () => setState(() => _replyTarget = null),
              ),

            Container(
              decoration: BoxDecoration(
                color: vibe.cardBg,
                border: Border(top: BorderSide(color: vibe.divider)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.add_photo_alternate_outlined,
                            color: vibe.textSecondary),
                        onPressed: _isSending ? null : _sendImage,
                      ),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: vibe.elevatedBg,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: vibe.border),
                          ),
                          child: TextField(
                            controller: _controller,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendMessage(),
                            style: GoogleFonts.inter(
                              fontSize: 14.5,
                              color: vibe.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Message',
                              hintStyle:
                                  GoogleFonts.inter(color: vibe.textHint),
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
                              width: 40,
                              height: 40,
                              child: Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: vibe.gradientStart,
                                  ),
                                ),
                              ),
                            )
                          : Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                gradient: vibe.primaryGradient,
                                shape: BoxShape.circle,
                              ),
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(Icons.arrow_upward_rounded,
                                    color: Colors.white, size: 21),
                                onPressed: _sendMessage,
                              ),
                            ),
                    ],
                  ),
                ),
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
