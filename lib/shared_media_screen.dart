// Vibe — Social & Messaging App
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:my_project1/Custom_Widget/app_routes.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';
import 'package:my_project1/Custom_Widget/vibe_ui.dart';

/// Shared Media & Links Gallery supporting both 1-to-1 DMs and Group Chats.
class SharedMediaScreen extends StatefulWidget {
  final String title;
  final String? myId;
  final String? friendId;
  final String? groupId;

  const SharedMediaScreen.direct({
    super.key,
    required this.title,
    required String this.myId,
    required String this.friendId,
  }) : groupId = null;

  const SharedMediaScreen.group({
    super.key,
    required this.title,
    required String this.groupId,
  })  : myId = null,
        friendId = null;

  @override
  State<SharedMediaScreen> createState() => _SharedMediaScreenState();
}

class _SharedMediaScreenState extends State<SharedMediaScreen> {
  int _tabIndex = 0; // 0 = Photos, 1 = Links

  static final RegExp _urlRegex = RegExp(r'https?:\/\/[^\s]+');

  Stream<QuerySnapshot> _messageStream() {
    final db = FirebaseFirestore.instance;
    if (widget.groupId != null) {
      return db
          .collection('groups')
          .doc(widget.groupId)
          .collection('messages')
          .orderBy('timestamp', descending: true)
          .snapshots();
    }
    return db
        .collection('chats')
        .where('participants', arrayContains: widget.myId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  List<Map<String, dynamic>> _filterMessages(List<QueryDocumentSnapshot> docs) {
    final isGroup = widget.groupId != null;
    final list = <Map<String, dynamic>>[];

    for (final doc in docs) {
      final d = doc.data() as Map<String, dynamic>;
      if (d['isDeleted'] == true) continue;
      if (!isGroup) {
        final matchPair =
            (d['senderId'] == widget.myId && d['receiverId'] == widget.friendId) ||
                (d['receiverId'] == widget.myId &&
                    d['senderId'] == widget.friendId);
        if (!matchPair) continue;
      }
      list.add({'id': doc.id, ...d});
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final isGroup = widget.groupId != null;

    return Scaffold(
      backgroundColor: vibe.scaffoldBg,
      body: Column(
        children: [
          VibeHeader(
            title: 'Shared Media',
            subtitle: widget.title,
            bottom: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  _TabPill(
                    label: 'Photos',
                    selected: _tabIndex == 0,
                    onTap: () => setState(() => _tabIndex = 0),
                  ),
                  _TabPill(
                    label: 'Links',
                    selected: _tabIndex == 1,
                    onTap: () => setState(() => _tabIndex = 1),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _messageStream(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all = _filterMessages(snap.data?.docs ?? []);

                if (_tabIndex == 0) {
                  final media = all.where((m) {
                    final img = (m['imageUrl'] as String?) ??
                        (m['sharedPostPic'] as String?) ??
                        '';
                    return img.isNotEmpty;
                  }).toList();

                  if (media.isEmpty) {
                    return const VibeEmptyState(
                      icon: Icons.photo_library_outlined,
                      title: 'No shared photos',
                      subtitle: 'Photos sent in this chat will appear here.',
                    );
                  }

                  return GridView.builder(
                    padding: const EdgeInsets.all(12),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                    ),
                    itemCount: media.length,
                    itemBuilder: (context, index) {
                      final m = media[index];
                      final url = (m['imageUrl'] as String?) ??
                          (m['sharedPostPic'] as String?) ??
                          '';
                      final tag = 'media_${m['id']}';
                      final ts = m['timestamp'] as Timestamp?;
                      final sender = m['senderName'] as String? ?? '';

                      return GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          FadePageRoute(
                            page: _MediaDetailViewer(
                              imageUrl: url,
                              heroTag: tag,
                              subtitle: ts != null
                                  ? '${sender.isNotEmpty ? "$sender · " : ""}${DateFormat('MMM d, h:mm a').format(ts.toDate())}'
                                  : sender,
                            ),
                          ),
                        ),
                        child: Hero(
                          tag: tag,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.network(
                              url,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                color: vibe.elevatedBg,
                                child: Icon(Icons.broken_image_rounded,
                                    color: vibe.textHint),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                }

                // Links tab
                final linkMsgs = <({String url, String text, Timestamp? ts, String sender})>[];
                for (final m in all) {
                  final text = isGroup
                      ? (m['text'] as String? ?? '')
                      : (m['message'] as String? ?? '');
                  final match = _urlRegex.firstMatch(text);
                  if (match != null) {
                    linkMsgs.add((
                      url: match.group(0) ?? text,
                      text: text,
                      ts: m['timestamp'] as Timestamp?,
                      sender: m['senderName'] as String? ?? '',
                    ));
                  }
                }

                if (linkMsgs.isEmpty) {
                  return const VibeEmptyState(
                    icon: Icons.link_off_rounded,
                    title: 'No shared links',
                    subtitle: 'Links shared in messages will be collected here.',
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(14),
                  itemCount: linkMsgs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = linkMsgs[index];
                    return Container(
                      decoration: BoxDecoration(
                        color: vibe.cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: vibe.glassBorder),
                        boxShadow: vibe.cardShadow,
                      ),
                      child: ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: vibe.gradientStart.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(Icons.link_rounded,
                              color: vibe.gradientStart),
                        ),
                        title: Text(
                          item.url,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                            color: vibe.gradientStart,
                          ),
                        ),
                        subtitle: Text(
                          item.ts != null
                              ? '${item.sender.isNotEmpty ? "${item.sender} · " : ""}${DateFormat('MMM d, h:mm a').format(item.ts!.toDate())}'
                              : item.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: vibe.textSecondary,
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: 'Copy link',
                          icon: Icon(Icons.copy_rounded,
                              size: 18, color: vibe.textSecondary),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: item.url));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                behavior: SnackBarBehavior.floating,
                                content: Text('Link copied!'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withValues(alpha: 0.95)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? vibe.gradientStart : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MediaDetailViewer extends StatelessWidget {
  final String imageUrl;
  final String heroTag;
  final String subtitle;

  const _MediaDetailViewer({
    required this.imageUrl,
    required this.heroTag,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.45),
        foregroundColor: Colors.white,
        elevation: 0,
        title: subtitle.isNotEmpty
            ? Text(subtitle, style: const TextStyle(fontSize: 14))
            : null,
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
