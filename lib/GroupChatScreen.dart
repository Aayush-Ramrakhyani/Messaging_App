// Vibe — Social & Messaging App
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_chat_widgets.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';
import 'package:my_project1/group_info_screen.dart';
import 'package:my_project1/services/vibe_service.dart';
import 'package:my_project1/shared_media_screen.dart';

/// Group chat screen with sequential message grouping, read receipts,
/// swipe-to-reply, edit, unsend, reactions, and zoomable photo previews.
class GroupChatScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final String myId;
  final String myName;
  final String myPic;

  const GroupChatScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    required this.myId,
    required this.myName,
    required this.myPic,
  });

  @override
  State<GroupChatScreen> createState() => _GroupChatScreenState();
}

class _GroupChatScreenState extends State<GroupChatScreen> {
  final _controller = TextEditingController();
  final _searchController = TextEditingController();
  final _firestore = FirebaseFirestore.instance;
  final _scrollController = ScrollController();
  final _picker = ImagePicker();
  bool _isSending = false;
  bool _showSearch = false;
  String _searchQuery = '';
  List<String> _memberIds = [];
  final Set<String> _markedReadIds = {};
  ChatReplyTarget? _replyTarget;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text.trim());
    });
    _loadGroupAndResetUnread();
  }

  Future<void> _loadGroupAndResetUnread() async {
    try {
      final doc =
          await _firestore.collection('groups').doc(widget.groupId).get();
      if (mounted) {
        setState(() {
          _memberIds = List<String>.from(
              (doc.data()?['members'] as List?) ?? <String>[]);
        });
      }
      await VibeService.markGroupMessagesRead(
        groupId: widget.groupId,
        myId: widget.myId,
        unreadDocs: const [],
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _controller.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Color _senderColor(String name) {
    const palette = [
      Color(0xFFD97706),
      Color(0xFFB45309),
      Color(0xFFE09F3E),
      Color(0xFFCD7F32),
      Color(0xFFA95C20),
      Color(0xFF786D63),
    ];
    return palette[name.hashCode.abs() % palette.length];
  }

  bool _isFirstInGroup(List<Map<String, dynamic>> msgs, int i) {
    if (i == msgs.length - 1) return true;
    if (msgs[i]['senderId'] != msgs[i + 1]['senderId']) return true;
    final t1 = (msgs[i]['timestamp'] as Timestamp?)?.toDate();
    final t2 = (msgs[i + 1]['timestamp'] as Timestamp?)?.toDate();
    return t1 != null && t2 != null && t1.difference(t2).inMinutes >= 2;
  }

  bool _isLastInGroup(List<Map<String, dynamic>> msgs, int i) {
    if (i == 0) return true;
    if (msgs[i]['senderId'] != msgs[i - 1]['senderId']) return true;
    final t1 = (msgs[i]['timestamp'] as Timestamp?)?.toDate();
    final t2 = (msgs[i - 1]['timestamp'] as Timestamp?)?.toDate();
    return t1 != null && t2 != null && t2.difference(t1).inMinutes >= 2;
  }

  String _formatDate(Timestamp ts) {
    final date = ts.toDate();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (date.isAfter(today)) return 'Today';
    if (date.isAfter(today.subtract(const Duration(days: 1)))) {
      return 'Yesterday';
    }
    return DateFormat('dd/MM/yyyy').format(date);
  }

  BorderRadius _bubbleRadius(bool isMe, bool isLast) {
    const full = Radius.circular(18);
    const tail = Radius.circular(4);
    if (isMe) {
      return BorderRadius.only(
          topLeft: full,
          topRight: full,
          bottomLeft: full,
          bottomRight: isLast ? tail : full);
    }
    return BorderRadius.only(
        topLeft: full,
        topRight: full,
        bottomLeft: isLast ? tail : full,
        bottomRight: full);
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSending) return;
    final reply = _replyTarget;
    _controller.clear();
    setState(() {
      _replyTarget = null;
      _isSending = true;
    });
    try {
      await VibeService.sendGroupMessage(
        groupId: widget.groupId,
        myId: widget.myId,
        myName: widget.myName,
        myPic: widget.myPic,
        memberIds: _memberIds,
        text: text,
        replyToId: reply?.id,
        replyToText: reply?.previewText,
        replyToSender: reply?.senderName,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Failed to send'),
            duration: Duration(seconds: 2)),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _sendImage() async {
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
          .child('group_images')
          .child('${widget.groupId}_${DateTime.now().millisecondsSinceEpoch}');
      await ref.putFile(File(picked.path));
      final url = await ref.getDownloadURL();

      await VibeService.sendGroupMessage(
        groupId: widget.groupId,
        myId: widget.myId,
        myName: widget.myName,
        myPic: widget.myPic,
        memberIds: _memberIds,
        type: 'image',
        imageUrl: url,
        replyToId: reply?.id,
        replyToText: reply?.previewText,
        replyToSender: reply?.senderName,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('Failed to send image'),
            duration: Duration(seconds: 2)),
      );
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

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Scaffold(
      backgroundColor: vibe.scaffoldBg,
      body: Column(
        children: [
          StreamBuilder<DocumentSnapshot>(
            stream: _firestore
                .collection('groups')
                .doc(widget.groupId)
                .snapshots(),
            builder: (context, gSnap) {
              final gData = gSnap.data?.data() as Map<String, dynamic>?;
              final liveName =
                  gData?['name'] as String? ?? widget.groupName;
              final members =
                  List<String>.from((gData?['members'] as List?) ?? []);
              final mutedBy =
                  List<String>.from((gData?['mutedBy'] as List?) ?? []);
              final isMuted = mutedBy.contains(widget.myId);
              final pinnedText = gData?['pinnedMessageText'] as String?;
              final pinnedSender = gData?['pinnedMessageSender'] as String?;
              final subtitle = members.isNotEmpty
                  ? '${members.length} members${isMuted ? " · Muted" : ""}'
                  : 'Group conversation';

              void openInfo() => Navigator.push(
                    context,
                    SlidePageRoute(
                      page: GroupInfoScreen(
                        groupId: widget.groupId,
                        initialGroupName: liveName,
                        myId: widget.myId,
                      ),
                    ),
                  );

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  VibeHeader(
                    title: liveName,
                    subtitle: subtitle,
                    leading: GestureDetector(
                      onTap: openInfo,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Center(
                          child: Text(
                            liveName.isNotEmpty
                                ? liveName[0].toUpperCase()
                                : 'G',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    actions: [
                      IconButton(
                        tooltip: 'Search chat',
                        icon: Icon(
                          _showSearch
                              ? Icons.search_off_rounded
                              : Icons.search_rounded,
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
                            page: SharedMediaScreen.group(
                              title: liveName,
                              groupId: widget.groupId,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Group Info',
                        icon: const Icon(Icons.info_outline_rounded,
                            color: Colors.white),
                        onPressed: openInfo,
                      ),
                    ],
                  ),
                  if (pinnedText != null && pinnedText.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.fromLTRB(14, 8, 8, 8),
                      decoration: BoxDecoration(
                        color: vibe.cardBg,
                        border: Border(bottom: BorderSide(color: vibe.divider)),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.push_pin_rounded,
                              size: 16, color: vibe.gradientStart),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pinned · ${pinnedSender ?? "Message"}',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: vibe.gradientStart,
                                  ),
                                ),
                                Text(
                                  pinnedText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 12.5,
                                    color: vibe.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Unpin',
                            icon: Icon(Icons.close_rounded,
                                size: 17, color: vibe.textSecondary),
                            onPressed: () => VibeService.pinGroupMessage(
                              groupId: widget.groupId,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('groups')
                  .doc(widget.groupId)
                  .collection('messages')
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

                final docs = snapshot.data?.docs ?? [];
                final messages =
                    docs.map((d) => d.data() as Map<String, dynamic>).toList();

                if (messages.isEmpty) {
                  return const VibeEmptyState(
                    icon: Icons.waving_hand_rounded,
                    title: 'No messages yet',
                    subtitle: 'Say hello to the group!',
                  );
                }

                final unreadDocs = docs.where((d) {
                  final m = d.data() as Map<String, dynamic>;
                  final readBy = (m['readBy'] as List?) ?? [];
                  return !readBy.contains(widget.myId) &&
                      !_markedReadIds.contains(d.id);
                }).toList();
                if (unreadDocs.isNotEmpty) {
                  for (final d in unreadDocs) {
                    _markedReadIds.add(d.id);
                  }
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    VibeService.markGroupMessagesRead(
                      groupId: widget.groupId,
                      myId: widget.myId,
                      unreadDocs: unreadDocs,
                    ).catchError((_) {});
                  });
                }

                final visibleDocs = _searchQuery.isEmpty
                    ? docs
                    : docs.where((d) {
                        final m = d.data() as Map<String, dynamic>;
                        if (m['isDeleted'] == true) return false;
                        final txt =
                            (m['text'] as String? ?? '').toLowerCase();
                        return txt.contains(_searchQuery.toLowerCase());
                      }).toList();
                final visibleMessages = visibleDocs
                    .map((d) => d.data() as Map<String, dynamic>)
                    .toList();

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
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                                itemCount: visibleMessages.length,
                                itemBuilder: (context, index) {
                                  final msg = visibleMessages[index];
                                  final doc = visibleDocs[index];
                                  final isMe = msg['senderId'] == widget.myId;
                                  final isDeleted = msg['isDeleted'] == true;
                                  final isEdited = msg['isEdited'] == true;
                                  final isFirst =
                                      _isFirstInGroup(visibleMessages, index);
                                  final isLast =
                                      _isLastInGroup(visibleMessages, index);
                    final senderName = msg['senderName'] as String? ?? '';
                    final senderPic = msg['senderPic'] as String? ?? '';
                    final type = msg['type'] as String? ?? 'text';
                    final text = msg['text'] as String? ?? '';
                    final imageUrl = msg['imageUrl'] as String?;
                    final timestamp = msg['timestamp'] as Timestamp?;
                    final replyToId = msg['replyToId'] as String?;
                    final replyToText = msg['replyToText'] as String? ?? '';
                    final replyToSender =
                        msg['replyToSender'] as String? ?? '';
                    final reactions = Map<String, dynamic>.from(
                        (msg['reactions'] as Map?) ?? {});

                    final dateStr =
                        timestamp != null ? _formatDate(timestamp) : '';
                    final showDate =
                        dateStr.isNotEmpty && dateStr != previousDate;
                    previousDate = dateStr;

                    final previewForReply = type == 'image'
                        ? '📷 Photo'
                        : (type == 'post' ? '📌 Shared post' : text);
                    final replySenderLabel = isMe ? 'You' : senderName;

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
                                  dateStr,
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
                              senderName: replySenderLabel,
                              previewText: previewForReply,
                            );
                          }),
                          child: Container(
                            margin: EdgeInsets.only(
                              bottom: isLast ? 8 : 2,
                              top: isFirst && !showDate ? 4 : 0,
                            ),
                            child: Row(
                              mainAxisAlignment: isMe
                                  ? MainAxisAlignment.end
                                  : MainAxisAlignment.start,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (!isMe) ...[
                                  if (isLast)
                                    VibeAvatar(
                                      imageUrl: senderPic,
                                      name: senderName,
                                      radius: 16,
                                    )
                                  else
                                    const SizedBox(width: 32),
                                  const SizedBox(width: 6),
                                ],
                                Flexible(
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
                                              onReact: (emoji) =>
                                                  _toggleReaction(doc.reference,
                                                      reactions, emoji),
                                              onReply: () => setState(() {
                                                _replyTarget = ChatReplyTarget(
                                                  id: doc.id,
                                                  senderName: replySenderLabel,
                                                  previewText: previewForReply,
                                                );
                                              }),
                                              onEdit: (updated) =>
                                                  VibeService.editMessage(
                                                docRef: doc.reference,
                                                newText: updated,
                                                isGroup: true,
                                              ),
                                              onUnsend: () =>
                                                  VibeService.unsendMessage(
                                                docRef: doc.reference,
                                                isGroup: true,
                                              ),
                                              onPin: () =>
                                                  VibeService.pinGroupMessage(
                                                groupId: widget.groupId,
                                                messageId: doc.id,
                                                previewText: previewForReply,
                                                senderName: replySenderLabel,
                                              ),
                                            ),
                                    child: Column(
                                      crossAxisAlignment: isMe
                                          ? CrossAxisAlignment.end
                                          : CrossAxisAlignment.start,
                                      children: [
                                        if (!isMe && isFirst)
                                          Padding(
                                            padding: const EdgeInsets.only(
                                                left: 4, bottom: 2),
                                            child: Text(
                                              senderName,
                                              style: GoogleFonts.inter(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w600,
                                                color: _senderColor(senderName),
                                              ),
                                            ),
                                          ),
                                        Container(
                                          constraints: BoxConstraints(
                                            maxWidth: MediaQuery.of(context)
                                                    .size
                                                    .width *
                                                0.68,
                                          ),
                                          padding: (type == 'image' &&
                                                  !isDeleted)
                                              ? const EdgeInsets.all(4)
                                              : const EdgeInsets.symmetric(
                                                  horizontal: 13, vertical: 8),
                                          decoration: BoxDecoration(
                                            gradient: (isMe && !isDeleted)
                                                ? vibe.sentBubbleGradient
                                                : null,
                                            color: isDeleted
                                                ? vibe.elevatedBg
                                                : (isMe
                                                    ? null
                                                    : vibe.receivedBubble),
                                            border: isDeleted
                                                ? Border.all(color: vibe.border)
                                                : null,
                                            borderRadius:
                                                _bubbleRadius(isMe, isLast),
                                            boxShadow: isDeleted
                                                ? []
                                                : [
                                                    BoxShadow(
                                                      color: (isMe
                                                              ? vibe.gradientEnd
                                                              : Colors.black)
                                                          .withValues(
                                                              alpha: 0.08),
                                                      blurRadius: 6,
                                                      offset:
                                                          const Offset(0, 2),
                                                    ),
                                                  ],
                                          ),
                                          child: Column(
                                            crossAxisAlignment: isMe
                                                ? CrossAxisAlignment.end
                                                : CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              if (replyToId != null &&
                                                  !isDeleted)
                                                QuotedReplyBlock(
                                                  senderName: replyToSender,
                                                  text: replyToText,
                                                  isSentBubble: isMe,
                                                ),
                                              if (isDeleted)
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(Icons.block_rounded,
                                                        size: 14,
                                                        color: vibe.textHint),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      'This message was unsent',
                                                      style: GoogleFonts.inter(
                                                        fontSize: 13,
                                                        fontStyle:
                                                            FontStyle.italic,
                                                        color:
                                                            vibe.textSecondary,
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
                                                      page: _GroupImageViewer(
                                                        imageUrl: imageUrl,
                                                        heroTag:
                                                            'gchat_${doc.id}',
                                                      ),
                                                    ),
                                                  ),
                                                  child: Hero(
                                                    tag: 'gchat_${doc.id}',
                                                    child: ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                      child: Image.network(
                                                        imageUrl,
                                                        width: 200,
                                                        fit: BoxFit.cover,
                                                        errorBuilder: (_, __,
                                                                ___) =>
                                                            const Icon(
                                                                Icons
                                                                    .broken_image,
                                                                size: 50),
                                                      ),
                                                    ),
                                                  ),
                                                )
                                              else if (type == 'post')
                                                SharedPostBubble(
                                                  authorName:
                                                      msg['sharedPostAuthor']
                                                              as String? ??
                                                          '',
                                                  caption:
                                                      msg['sharedPostCaption']
                                                              as String? ??
                                                          text,
                                                  imageUrl: msg['sharedPostPic']
                                                          as String? ??
                                                      '',
                                                  isSentBubble: isMe,
                                                  onTapImage: () {
                                                    final pic =
                                                        msg['sharedPostPic']
                                                                as String? ??
                                                            '';
                                                    if (pic.isEmpty) return;
                                                    Navigator.push(
                                                      context,
                                                      FadePageRoute(
                                                        page: _GroupImageViewer(
                                                          imageUrl: pic,
                                                          heroTag:
                                                              'gpost_${doc.id}',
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
                                                const SizedBox(height: 2),
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    if (isEdited)
                                                      Text(
                                                        'edited · ',
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          fontStyle:
                                                              FontStyle.italic,
                                                          color: isMe
                                                              ? Colors.white70
                                                              : vibe
                                                                  .textSecondary,
                                                        ),
                                                      ),
                                                    if (timestamp != null)
                                                      Text(
                                                        DateFormat('h:mm a')
                                                            .format(timestamp
                                                                .toDate()),
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          color: isMe
                                                              ? Colors.white70
                                                              : vibe
                                                                  .textSecondary,
                                                        ),
                                                      ),
                                                    if (isMe) ...[
                                                      const SizedBox(width: 3),
                                                      Builder(builder: (_) {
                                                        final readBy =
                                                            (msg['readBy']
                                                                    as List?) ??
                                                                [];
                                                        final seenByOthers =
                                                            readBy.any((id) =>
                                                                id !=
                                                                widget.myId);
                                                        return Icon(
                                                          timestamp == null
                                                              ? Icons
                                                                  .schedule_rounded
                                                              : (seenByOthers
                                                                  ? Icons
                                                                      .done_all_rounded
                                                                  : Icons
                                                                      .done_rounded),
                                                          size: 13,
                                                          color: seenByOthers
                                                              ? const Color(
                                                                  0xFFFFF3C4)
                                                              : Colors.white70,
                                                        );
                                                      }),
                                                    ],
                                                  ],
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                        if (reactions.isNotEmpty && !isDeleted)
                                          ReactionPill(reactions: reactions),
                                      ],
                                    ),
                                  ),
                                ),
                                if (isMe) const SizedBox(width: 4),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                        .animate()
                        .slideX(
                          begin: isMe ? 0.08 : -0.08,
                          duration: 180.ms,
                          curve: Curves.easeOutCubic,
                        )
                        .fadeIn(duration: 160.ms);
                  },
                );
              }),
            ),
          ],
        );
              },
            ),
          ),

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
      ),
    );
  }
}

class _GroupImageViewer extends StatelessWidget {
  final String imageUrl;
  final String heroTag;
  const _GroupImageViewer({required this.imageUrl, required this.heroTag});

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
