// Vibe — Social & Messaging App
import 'dart:math' as math;
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_project1/services/vibe_service.dart';

import 'app_colors.dart';
import 'app_theme.dart';

/// Shared relative timestamp formatter (e.g. "Just now", "5m ago", "2h ago").
String formatRelativeTime(Timestamp? timestamp) {
  if (timestamp == null) return '';
  final diff = DateTime.now().difference(timestamp.toDate());
  if (diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays < 7) return '${diff.inDays}d ago';
  final d = timestamp.toDate();
  return '${d.day}/${d.month}/${d.year}';
}

/// Warm ambient glow background with soft golden/bronze radial orbs over
/// Champagne (#F7F4EF) light mode or Obsidian (#12100E) dark mode.
class AuroraBackground extends StatefulWidget {
  final Widget child;
  final double topIntensity;
  final bool animate;

  const AuroraBackground({
    super.key,
    required this.child,
    this.topIntensity = 0.65,
    this.animate = true,
  });

  @override
  State<AuroraBackground> createState() => _AuroraBackgroundState();
}

class _AuroraBackgroundState extends State<AuroraBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    );
    if (widget.animate) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final isDark = context.isDark;

    return Container(
      color: vibe.scaffoldBg,
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (_, __) {
              final t = _controller.value * math.pi;
              final driftX = math.sin(t) * 22;
              final driftY = math.cos(t) * 14;

              return Stack(
                children: [
                  Positioned(
                    top: -115 + driftY,
                    left: -70 + driftX,
                    child: _GlowOrb(
                      size: 300,
                      color: vibe.gradientStart.withValues(
                        alpha: (isDark ? 0.24 : 0.16) * widget.topIntensity,
                      ),
                    ),
                  ),
                  Positioned(
                    top: -65 - driftY,
                    right: -80 - driftX,
                    child: _GlowOrb(
                      size: 270,
                      color: vibe.auroraGlow.withValues(
                        alpha: (isDark ? 0.22 : 0.18) * widget.topIntensity,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _GlowOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color, color.withValues(alpha: 0.0)],
          ),
        ),
      ),
    );
  }
}

/// Frosted glass container with warm champagne/obsidian border and shadow.
class GlassContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double borderRadius;
  final double blur;
  final Color? color;

  const GlassContainer({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderRadius = 22,
    this.blur = 14,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final radius = BorderRadius.circular(borderRadius);
    final isDark = context.isDark;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: vibe.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: color ?? vibe.glassBg,
              gradient: color == null
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: isDark ? 0.06 : 0.42),
                        Colors.transparent,
                      ],
                    )
                  : null,
              borderRadius: radius,
              border: Border.all(color: vibe.glassBorder, width: 1.0),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Curated 135-degree luxury gradient header shared across Vibe screens.
class VibeHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool showBack;
  final VoidCallback? onBack;
  final Widget? leading;
  final List<Widget>? actions;
  final Widget? bottom;

  const VibeHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = true,
    this.onBack,
    this.leading,
    this.actions,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    const headerRadius = BorderRadius.vertical(bottom: Radius.circular(26));

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: vibe.diagonalGradient,
        borderRadius: headerRadius,
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withValues(alpha: 0.22),
            width: 0.8,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: vibe.gradientEnd.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: headerRadius,
        child: Stack(
          children: [
            Positioned(
              top: -42,
              right: -28,
              child: IgnorePointer(
                child: Container(
                  width: 165,
                  height: 165,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withValues(alpha: 0.20),
                        Colors.white.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  showBack ? 6 : 20,
                  8,
                  14,
                  bottom != null ? 14 : 16,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (showBack)
                          IconButton(
                            icon: const Icon(Icons.arrow_back_ios_new_rounded,
                                color: Colors.white, size: 20),
                            onPressed: onBack ?? () => Navigator.pop(context),
                          ),
                        if (leading != null) ...[
                          leading!,
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 21.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                  letterSpacing: -0.35,
                                ),
                              ),
                              if (subtitle != null && subtitle!.isNotEmpty)
                                Text(
                                  subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color:
                                        Colors.white.withValues(alpha: 0.88),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (actions != null) ...actions!,
                      ],
                    ),
                    if (bottom != null) ...[
                      const SizedBox(height: 12),
                      bottom!,
                    ],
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

/// Reusable user avatar with optional gradient ring, initials fallback,
/// Hero animation, and warm amber-gold online status dot.
class VibeAvatar extends StatelessWidget {
  final String imageUrl;
  final String name;
  final double radius;
  final bool showRing;
  final bool isOnline;
  final String? heroTag;
  final VoidCallback? onTap;

  const VibeAvatar({
    super.key,
    required this.imageUrl,
    this.name = '',
    this.radius = 22,
    this.showRing = false,
    this.isOnline = false,
    this.heroTag,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '';

    Widget avatar = Container(
      padding: showRing ? const EdgeInsets.all(2.1) : EdgeInsets.zero,
      decoration: showRing
          ? BoxDecoration(
              shape: BoxShape.circle,
              gradient: vibe.diagonalGradient,
            )
          : null,
      child: Container(
        padding: showRing ? const EdgeInsets.all(2) : EdgeInsets.zero,
        decoration: showRing
            ? BoxDecoration(
                shape: BoxShape.circle,
                color: vibe.cardBg,
              )
            : null,
        child: CircleAvatar(
          radius: radius,
          backgroundColor: vibe.gradientStart.withValues(alpha: 0.14),
          backgroundImage:
              imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
          child: imageUrl.isEmpty
              ? (initial.isNotEmpty
                  ? Text(
                      initial,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: radius * 0.78,
                        fontWeight: FontWeight.w700,
                        color: vibe.gradientStart,
                      ),
                    )
                  : Icon(Icons.person_rounded,
                      size: radius * 0.95, color: vibe.textSecondary))
              : null,
        ),
      ),
    );

    if (heroTag != null && heroTag!.isNotEmpty) {
      avatar = Hero(tag: heroTag!, child: avatar);
    }

    if (isOnline) {
      avatar = Stack(
        clipBehavior: Clip.none,
        children: [
          avatar,
          Positioned(
            right: -1,
            bottom: -1,
            child: Container(
              width: radius * 0.54,
              height: radius * 0.54,
              decoration: BoxDecoration(
                color: AppColors.online,
                shape: BoxShape.circle,
                border: Border.all(color: vibe.cardBg, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.online.withValues(alpha: 0.5),
                    blurRadius: 6,
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: avatar);
    }
    return avatar;
  }
}

/// Consistent, theme-aware empty state card across all screens.
class VibeEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  const VibeEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        vibe.auroraGlow.withValues(alpha: 0.22),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    gradient: vibe.diagonalGradient,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.26),
                      width: 1,
                    ),
                    boxShadow: vibe.buttonShadow,
                  ),
                  child: Icon(icon, color: Colors.white, size: 36),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: vibe.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 13.5,
                color: vibe.textSecondary,
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 20),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}

/// Animated three-dot wave bubble shown when a chat friend is typing.
class TypingDotsBubble extends StatefulWidget {
  final String friendName;

  const TypingDotsBubble({super.key, required this.friendName});

  @override
  State<TypingDotsBubble> createState() => _TypingDotsBubbleState();
}

class _TypingDotsBubbleState extends State<TypingDotsBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: vibe.receivedBubble,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(18),
                topRight: Radius.circular(18),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(18),
              ),
            ),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (_, __) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (i) {
                    final phase = (_controller.value - i * 0.2) % 1.0;
                    final bounce = math.sin(phase * math.pi).clamp(0.0, 1.0);
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: Transform.translate(
                        offset: Offset(0, -bounce * 4.5),
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: vibe.gradientStart
                                .withValues(alpha: 0.45 + bounce * 0.55),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${widget.friendName} is typing',
            style: GoogleFonts.inter(
              fontSize: 11.5,
              color: vibe.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

/// Normalizes a `MyPost` document into a list of image URLs, supporting both
/// multi-photo `postPics` arrays and legacy single-photo `postpic` strings.
List<String> resolvePostImages(Map<String, dynamic> data) {
  final list = (data['postPics'] as List<dynamic>?)
      ?.map((e) => e.toString().trim())
      .where((e) => e.isNotEmpty)
      .toList();
  if (list != null && list.isNotEmpty) return list;

  final single = (data['postpic'] as String? ?? '').trim();
  if (single.isNotEmpty) return [single];
  return const [];
}

/// Swipeable multi-photo carousel for feed posts, saved posts, and post history.
/// Renders a single photo directly when `images.length == 1`, or a horizontal
/// PageView with page count pill and animated dot indicators for 2+ photos.
class PostPhotoCarousel extends StatefulWidget {
  final List<String> images;
  final double height;
  final String? heroTag;
  final ValueChanged<int>? onTapImage;
  final VoidCallback? onDoubleTap;
  final Widget Function(BuildContext context, String url)? imageBuilder;

  const PostPhotoCarousel({
    super.key,
    required this.images,
    this.height = 296,
    this.heroTag,
    this.onTapImage,
    this.onDoubleTap,
    this.imageBuilder,
  });

  @override
  State<PostPhotoCarousel> createState() => _PostPhotoCarouselState();
}

class _PostPhotoCarouselState extends State<PostPhotoCarousel> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Widget _buildImage(BuildContext context, String url) {
    if (widget.imageBuilder != null) {
      return widget.imageBuilder!(context, url);
    }
    final vibe = context.vibe;
    return Image.network(
      url,
      width: double.infinity,
      height: widget.height,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => Container(
        height: widget.height,
        color: vibe.elevatedBg,
        child: Icon(Icons.broken_image_rounded,
            size: 60, color: vibe.textHint),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.images.isEmpty) return const SizedBox.shrink();
    final vibe = context.vibe;
    final count = widget.images.length;

    if (count == 1) {
      final child = GestureDetector(
        onTap: widget.onTapImage != null ? () => widget.onTapImage!(0) : null,
        onDoubleTap: widget.onDoubleTap,
        child: _buildImage(context, widget.images.first),
      );
      if (widget.heroTag != null) {
        return Hero(tag: widget.heroTag!, child: child);
      }
      return child;
    }

    final safeIndex = _currentIndex.clamp(0, count - 1);

    final slider = SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            physics: const BouncingScrollPhysics(),
            itemCount: count,
            onPageChanged: (i) => setState(() => _currentIndex = i),
            itemBuilder: (context, index) => GestureDetector(
              onTap: widget.onTapImage != null
                  ? () => widget.onTapImage!(index)
                  : null,
              onDoubleTap: widget.onDoubleTap,
              child: _buildImage(context, widget.images[index]),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: IgnorePointer(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.58),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${safeIndex + 1}/$count',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.only(bottom: 10, top: 18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.42),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(count, (i) {
                    final active = i == safeIndex;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: active ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        gradient: active ? vibe.primaryGradient : null,
                        color: active
                            ? null
                            : Colors.white.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.heroTag != null) {
      return Hero(tag: widget.heroTag!, child: slider);
    }
    return slider;
  }
}

/// Segmented pill toggle switching the social feed between All Posts and Friends Only.
class FeedFilterBar extends StatelessWidget {
  final bool friendsOnly;
  final int friendCount;
  final ValueChanged<bool> onChanged;

  const FeedFilterBar({
    super.key,
    required this.friendsOnly,
    required this.friendCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 6),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: vibe.elevatedBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: vibe.glassBorder),
          boxShadow: vibe.cardShadow,
        ),
        child: Row(
          children: [
            Expanded(
              child: _FilterPill(
                label: 'All Posts',
                icon: Icons.public_rounded,
                selected: !friendsOnly,
                onTap: () => onChanged(false),
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _FilterPill(
                label: friendCount > 0
                    ? 'Friends Only ($friendCount)'
                    : 'Friends Only',
                icon: Icons.people_outline_rounded,
                selected: friendsOnly,
                onTap: () => onChanged(true),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return GestureDetector(
      onTap: selected ? null : onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        decoration: BoxDecoration(
          gradient: selected ? vibe.diagonalGradient : null,
          borderRadius: BorderRadius.circular(14),
          boxShadow: selected ? vibe.buttonShadow : [],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : vibe.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : vibe.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const List<String> vibeReportReasons = [
  'Spam or scam',
  'Harassment or bullying',
  'Inappropriate content',
  'Impersonation',
];

/// Shared safety modal sheet for reporting any user or post to `reports`.
Future<bool> showReportSheet(
  BuildContext context, {
  required String reportedBy,
  required String targetType,
  required String targetId,
  required String targetOwnerId,
  required String targetLabel,
}) async {
  final vibe = context.vibe;
  final titleLabel =
      targetType == 'post' ? 'Report post by $targetLabel' : 'Report $targetLabel';

  final reason = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: vibe.cardBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: vibe.textHint.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                titleLabel,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: vibe.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                'Select a reason so our safety team can review this.',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  color: vibe.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 8),
            for (final r in vibeReportReasons)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                leading: const Icon(Icons.flag_outlined, color: AppColors.error),
                title: Text(
                  r,
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w500,
                    color: vibe.textPrimary,
                  ),
                ),
                onTap: () => Navigator.pop(ctx, r),
              ),
          ],
        ),
      ),
    ),
  );

  if (reason == null || !context.mounted) return false;
  await VibeService.submitReport(
    reportedBy: reportedBy,
    targetType: targetType,
    targetId: targetId,
    targetOwnerId: targetOwnerId,
    reason: reason,
  );
  if (!context.mounted) return true;
  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
    behavior: SnackBarBehavior.floating,
    content: Text('Report submitted. Thank you for keeping Vibe safe.'),
  ));
  return true;
}

/// Shared confirmation dialog shown before blocking a user.
Future<bool> confirmBlockUserDialog(
  BuildContext context, {
  required String targetName,
}) async {
  final vibe = context.vibe;
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: vibe.cardBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'Block $targetName?',
        style: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w700,
          color: vibe.textPrimary,
        ),
      ),
      content: Text(
        'Their posts and stories will be hidden, and neither of you will be able to send direct messages. You can unblock anytime from Privacy & Safety.',
        style: GoogleFonts.inter(
          fontSize: 13.5,
          color: vibe.textSecondary,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Block'),
        ),
      ],
    ),
  );
  return result == true;
}
