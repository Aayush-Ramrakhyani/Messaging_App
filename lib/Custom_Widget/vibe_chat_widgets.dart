// Vibe — Social & Messaging App
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/Custom_Widget/app_colors.dart';
import 'package:my_project1/Custom_Widget/app_theme.dart';

/// Metadata for a message being quoted in a reply.
class ChatReplyTarget {
  final String id;
  final String senderName;
  final String previewText;

  const ChatReplyTarget({
    required this.id,
    required this.senderName,
    required this.previewText,
  });
}

/// Horizontal swipe-right gesture wrapper that triggers [onReply] cleanly
/// without interfering with vertical chat scrolling.
class SwipeToReplyWrapper extends StatefulWidget {
  final Widget child;
  final VoidCallback onReply;
  final bool enabled;

  const SwipeToReplyWrapper({
    super.key,
    required this.child,
    required this.onReply,
    this.enabled = true,
  });

  @override
  State<SwipeToReplyWrapper> createState() => _SwipeToReplyWrapperState();
}

class _SwipeToReplyWrapperState extends State<SwipeToReplyWrapper> {
  double _dragX = 0;
  bool _triggered = false;

  static const _threshold = 44.0;
  static const _maxDrag = 68.0;

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;
    final vibe = context.vibe;
    final progress = (_dragX / _threshold).clamp(0.0, 1.0);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: (d) {
        if (d.delta.dx > 0 || _dragX > 0) {
          final next = (_dragX + d.delta.dx).clamp(0.0, _maxDrag);
          if (next >= _threshold && !_triggered) {
            _triggered = true;
            HapticFeedback.mediumImpact();
          } else if (next < _threshold) {
            _triggered = false;
          }
          setState(() => _dragX = next);
        }
      },
      onHorizontalDragEnd: (_) {
        if (_dragX >= _threshold) {
          widget.onReply();
        }
        setState(() {
          _dragX = 0;
          _triggered = false;
        });
      },
      onHorizontalDragCancel: () => setState(() {
        _dragX = 0;
        _triggered = false;
      }),
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (_dragX > 4)
            Positioned(
              left: 12,
              child: Opacity(
                opacity: progress,
                child: Transform.scale(
                  scale: 0.65 + progress * 0.35,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: vibe.gradientStart.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.reply_rounded,
                      size: 18,
                      color: vibe.gradientStart,
                    ),
                  ),
                ),
              ),
            ),
          AnimatedContainer(
            duration: _dragX == 0
                ? const Duration(milliseconds: 180)
                : Duration.zero,
            curve: Curves.easeOutCubic,
            transform: Matrix4.translationValues(_dragX, 0, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

/// Composer preview strip shown above the chat input when replying to a message.
class ReplyComposerBanner extends StatelessWidget {
  final ChatReplyTarget target;
  final VoidCallback onCancel;

  const ReplyComposerBanner({
    super.key,
    required this.target,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 8, 8, 6),
      decoration: BoxDecoration(
        color: vibe.cardBg,
        border: Border(top: BorderSide(color: vibe.divider)),
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 7, 6, 7),
        decoration: BoxDecoration(
          color: vibe.elevatedBg,
          borderRadius: BorderRadius.circular(12),
          border: Border(
            left: BorderSide(color: vibe.gradientStart, width: 3.5),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Replying to ${target.senderName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: vibe.gradientStart,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    target.previewText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: vibe.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(Icons.close_rounded,
                  size: 18, color: vibe.textSecondary),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
              onPressed: onCancel,
            ),
          ],
        ),
      ),
    );
  }
}

/// Quoted reply snippet rendered inside a chat bubble.
class QuotedReplyBlock extends StatelessWidget {
  final String senderName;
  final String text;
  final bool isSentBubble;

  const QuotedReplyBlock({
    super.key,
    required this.senderName,
    required this.text,
    required this.isSentBubble,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(9, 5, 10, 5),
      decoration: BoxDecoration(
        color: isSentBubble
            ? Colors.black.withValues(alpha: 0.16)
            : vibe.cardBg.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(10),
        border: Border(
          left: BorderSide(
            color: isSentBubble ? Colors.white70 : vibe.gradientStart,
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (senderName.isNotEmpty)
            Text(
              senderName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isSentBubble ? Colors.white : vibe.gradientStart,
              ),
            ),
          Text(
            text.isNotEmpty ? text : '📷 Photo',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 12,
              color: isSentBubble ? Colors.white70 : vibe.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Reaction counter chip shared by DM and Group chat bubbles.
class ReactionPill extends StatelessWidget {
  final Map<String, dynamic> reactions;

  const ReactionPill({super.key, required this.reactions});

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final unique = reactions.values.map((e) => e.toString()).toSet().take(3);

    return Container(
      margin: const EdgeInsets.only(top: 3, bottom: 2),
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
              style: GoogleFonts.inter(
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

/// Long-press message action sheet supporting Reactions, Reply, Copy, Edit, and Unsend.
Future<void> showMessageActionsSheet(
  BuildContext context, {
  required String myId,
  required bool isMe,
  required bool isDeleted,
  required String type,
  required String text,
  required Map<String, dynamic> reactions,
  required ValueChanged<String> onReact,
  required VoidCallback onReply,
  required ValueChanged<String> onEdit,
  required VoidCallback onUnsend,
  VoidCallback? onPin,
}) {
  HapticFeedback.mediumImpact();
  final vibe = context.vibe;
  const emojis = ['👍', '🔥', '✨', '😂', '💛'];

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: vibe.cardBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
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
            if (!isDeleted) ...[
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: emojis.map((emoji) {
                  final selected = reactions[myId] == emoji;
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(ctx);
                      onReact(emoji);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: selected
                            ? vibe.gradientStart.withValues(alpha: 0.2)
                            : vibe.elevatedBg,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected
                              ? vibe.gradientStart
                              : vibe.glassBorder,
                        ),
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 22)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Divider(color: vibe.divider),
              ListTile(
                leading: Icon(Icons.reply_rounded, color: vibe.gradientStart),
                title: Text('Reply',
                    style: GoogleFonts.inter(
                        fontWeight: FontWeight.w500, color: vibe.textPrimary)),
                onTap: () {
                  Navigator.pop(ctx);
                  onReply();
                },
              ),
              if (type == 'text' && text.isNotEmpty)
                ListTile(
                  leading: Icon(Icons.copy_rounded, color: vibe.gradientStart),
                  title: Text('Copy Text',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w500,
                          color: vibe.textPrimary)),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: text));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text('Copied to clipboard'),
                      duration: Duration(seconds: 2),
                    ));
                  },
                ),
              if (onPin != null)
                ListTile(
                  leading:
                      Icon(Icons.push_pin_outlined, color: vibe.gradientStart),
                  title: Text('Pin Message',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w500,
                          color: vibe.textPrimary)),
                  onTap: () {
                    Navigator.pop(ctx);
                    onPin();
                  },
                ),
              if (isMe && type == 'text')
                ListTile(
                  leading: Icon(Icons.edit_outlined, color: vibe.gradientStart),
                  title: Text('Edit Message',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w500,
                          color: vibe.textPrimary)),
                  onTap: () {
                    Navigator.pop(ctx);
                    _showEditMessageDialog(context, text, onEdit);
                  },
                ),
              if (isMe)
                ListTile(
                  leading: const Icon(Icons.delete_outline_rounded,
                      color: AppColors.error),
                  title: Text('Unsend for Everyone',
                      style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          color: AppColors.error)),
                  onTap: () {
                    Navigator.pop(ctx);
                    onUnsend();
                  },
                ),
            ],
          ],
        ),
      ),
    ),
  );
}

Future<void> _showEditMessageDialog(
  BuildContext context,
  String currentText,
  ValueChanged<String> onSave,
) async {
  final controller = TextEditingController(text: currentText);
  final vibe = context.vibe;

  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: vibe.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Edit Message',
        style: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700,
          color: vibe.textPrimary,
        ),
      ),
      content: TextField(
        controller: controller,
        autofocus: true,
        maxLines: 4,
        style: GoogleFonts.inter(color: vibe.textPrimary),
        decoration: const InputDecoration(hintText: 'Update message…'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: vibe.gradientStart,
            foregroundColor: Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: () {
            final updated = controller.text.trim();
            if (updated.isNotEmpty) Navigator.pop(ctx, updated);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );

  controller.dispose();
  if (result != null && result != currentText) {
    onSave(result);
  }
}

/// Collapsible inline search bar for filtering messages inside a chat thread.
class ChatSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final int matchCount;
  final VoidCallback onClose;

  const ChatSearchBar({
    super.key,
    required this.controller,
    required this.matchCount,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final hasQuery = controller.text.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      decoration: BoxDecoration(
        color: vibe.cardBg,
        border: Border(bottom: BorderSide(color: vibe.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: vibe.elevatedBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: vibe.border),
              ),
              child: TextField(
                controller: controller,
                autofocus: true,
                style: GoogleFonts.inter(fontSize: 13.5, color: vibe.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Search in conversation…',
                  hintStyle:
                      GoogleFonts.inter(fontSize: 13, color: vibe.textHint),
                  prefixIcon: Icon(Icons.search_rounded,
                      size: 19, color: vibe.textSecondary),
                  suffixIcon: hasQuery
                      ? IconButton(
                          icon: Icon(Icons.clear_rounded,
                              size: 17, color: vibe.textSecondary),
                          onPressed: controller.clear,
                        )
                      : null,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                ),
              ),
            ),
          ),
          if (hasQuery) ...[
            const SizedBox(width: 8),
            Text(
              '$matchCount',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: vibe.gradientStart,
              ),
            ),
          ],
          IconButton(
            tooltip: 'Close search',
            icon: Icon(Icons.close_rounded, color: vibe.textSecondary),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

/// Renders chat text while highlighting matching [query] substrings cleanly.
class HighlightedMessageText extends StatelessWidget {
  final String text;
  final String query;
  final TextStyle style;
  final bool isSentBubble;

  const HighlightedMessageText({
    super.key,
    required this.text,
    required this.query,
    required this.style,
    required this.isSentBubble,
  });

  @override
  Widget build(BuildContext context) {
    final q = query.trim();
    if (q.isEmpty) {
      return Text(text, style: style);
    }

    final lower = text.toLowerCase();
    final lowerQ = q.toLowerCase();
    final spans = <TextSpan>[];
    int start = 0;

    while (true) {
      final idx = lower.indexOf(lowerQ, start);
      if (idx < 0) {
        if (start < text.length) {
          spans.add(TextSpan(text: text.substring(start)));
        }
        break;
      }
      if (idx > start) {
        spans.add(TextSpan(text: text.substring(start, idx)));
      }
      spans.add(
        TextSpan(
          text: text.substring(idx, idx + q.length),
          style: style.copyWith(
            fontWeight: FontWeight.w700,
            backgroundColor: isSentBubble
                ? Colors.white.withValues(alpha: 0.28)
                : context.vibe.accent.withValues(alpha: 0.35),
          ),
        ),
      );
      start = idx + q.length;
    }

    return RichText(
      text: TextSpan(style: style, children: spans),
    );
  }
}

/// Embedded card displaying a forwarded post inside a DM or group chat bubble.
class SharedPostBubble extends StatelessWidget {
  final String authorName;
  final String caption;
  final String imageUrl;
  final bool isSentBubble;
  final VoidCallback? onTapImage;

  const SharedPostBubble({
    super.key,
    required this.authorName,
    required this.caption,
    required this.imageUrl,
    required this.isSentBubble,
    this.onTapImage,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final fg = isSentBubble ? Colors.white : vibe.textPrimary;
    final sub = isSentBubble ? Colors.white70 : vibe.textSecondary;

    return Container(
      width: 214,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isSentBubble
            ? Colors.black.withValues(alpha: 0.16)
            : vibe.elevatedBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSentBubble
              ? Colors.white.withValues(alpha: 0.22)
              : vibe.glassBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(Icons.bookmarks_outlined, size: 13, color: sub),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  authorName.isNotEmpty ? 'Post by $authorName' : 'Shared post',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: sub,
                  ),
                ),
              ),
            ],
          ),
          if (imageUrl.isNotEmpty) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: onTapImage,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.network(
                  imageUrl,
                  width: double.infinity,
                  height: 130,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 90,
                    color: vibe.cardBg,
                    child: Icon(Icons.broken_image_outlined,
                        color: vibe.textHint),
                  ),
                ),
              ),
            ),
          ],
          if (caption.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              caption,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 13,
                height: 1.3,
                color: fg,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
