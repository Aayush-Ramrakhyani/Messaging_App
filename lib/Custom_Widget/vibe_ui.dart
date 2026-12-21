// Vibe — Social & Messaging App
import 'dart:math' as math;
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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

/// Clean Signal/Telegram-inspired surface backdrop with restrained ambient
/// sky-blue lighting on auth/splash screens and calm neutral canvas in chat/feed.
class AuroraBackground extends StatefulWidget {
  final Widget child;
  final double topIntensity;
  final bool animate;

  const AuroraBackground({
    super.key,
    required this.child,
    this.topIntensity = 0.25,
    this.animate = false,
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

    if (widget.topIntensity <= 0.35 && !widget.animate) {
      return Container(
        color: vibe.scaffoldBg,
        child: widget.child,
      );
    }

    return Container(
      color: vibe.scaffoldBg,
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: _controller,
            builder: (_, __) {
              final t = _controller.value * math.pi;
              final driftX = math.sin(t) * 20;
              final driftY = math.cos(t) * 14;

              return Stack(
                children: [
                  Positioned(
                    top: -120 + driftY,
                    left: -70 + driftX,
                    child: _GlowOrb(
                      size: 290,
                      color: vibe.gradientStart.withValues(
                        alpha: (isDark ? 0.22 : 0.14) * widget.topIntensity,
                      ),
                    ),
                  ),
                  Positioned(
                    top: -70 - driftY,
                    right: -80 - driftX,
                    child: _GlowOrb(
                      size: 260,
                      color: vibe.auroraGlow.withValues(
                        alpha: (isDark ? 0.18 : 0.12) * widget.topIntensity,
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

/// Frosted glass container modeled after iOS/Telegram Liquid Glass controls.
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

/// Minimalist Signal/Telegram-style frosted top navigation header with hairline
/// divider and clean typography.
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

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: vibe.cardBg.withValues(alpha: context.isDark ? 0.92 : 0.96),
            border: Border(
              bottom: BorderSide(color: vibe.divider, width: 1),
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                showBack ? 6 : 20,
                8,
                14,
                bottom != null ? 12 : 12,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (showBack)
                        IconButton(
                          icon: Icon(Icons.arrow_back_ios_new_rounded,
                              color: vibe.gradientStart, size: 20),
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
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                color: vibe.textPrimary,
                                letterSpacing: -0.2,
                              ),
                            ),
                            if (subtitle != null && subtitle!.isNotEmpty)
                              Text(
                                subtitle!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: vibe.textSecondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (actions != null) ...actions!,
                    ],
                  ),
                  if (bottom != null) ...[
                    const SizedBox(height: 10),
                    bottom!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable user avatar with optional blue-slate ring, initials fallback,
/// Hero animation, and ice-blue online status dot.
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
      padding: showRing ? const EdgeInsets.all(2.0) : EdgeInsets.zero,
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
                    color: AppColors.online.withValues(alpha: 0.45),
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
            Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                color: vibe.gradientStart.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: vibe.gradientStart.withValues(alpha: 0.25),
                ),
              ),
              child: Icon(icon, color: vibe.gradientStart, size: 34),
            ),
            const SizedBox(height: 16),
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
