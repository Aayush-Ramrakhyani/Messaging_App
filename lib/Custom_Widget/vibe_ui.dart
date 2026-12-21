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

/// Ambient aurora mesh background with soft glowing blobs driven by the active
/// [VibePalette] and dark/light theme.
class AuroraBackground extends StatefulWidget {
  final Widget child;
  final double topIntensity;
  final bool animate;

  const AuroraBackground({
    super.key,
    required this.child,
    this.topIntensity = 0.9,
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
      duration: const Duration(seconds: 9),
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
              final driftX = math.sin(t) * 26;
              final driftY = math.cos(t) * 18;

              return Stack(
                children: [
                  Positioned(
                    top: -110 + driftY,
                    left: -70 + driftX,
                    child: _GlowOrb(
                      size: 300,
                      color: vibe.gradientStart.withValues(
                        alpha: (isDark ? 0.34 : 0.28) * widget.topIntensity,
                      ),
                    ),
                  ),
                  Positioned(
                    top: -60 - driftY,
                    right: -80 - driftX,
                    child: _GlowOrb(
                      size: 280,
                      color: vibe.gradientEnd.withValues(
                        alpha: (isDark ? 0.36 : 0.24) * widget.topIntensity,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 120 + driftX * 0.5,
                    left: MediaQuery.of(context).size.width * 0.25,
                    child: _GlowOrb(
                      size: 210,
                      color: vibe.auroraGlow.withValues(
                        alpha: (isDark ? 0.18 : 0.16) * widget.topIntensity,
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

/// Frosted glass container with adaptive border and shadow.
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
    this.borderRadius = 24,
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
              border: Border.all(color: vibe.glassBorder, width: 1.2),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Unified gradient header used across Messaging, Friends, Groups, and Posts.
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

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: vibe.diagonalGradient,
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: vibe.gradientEnd.withValues(alpha: 0.24),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: SafeArea(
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
                          style: GoogleFonts.outfit(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            letterSpacing: 0.2,
                          ),
                        ),
                        if (subtitle != null && subtitle!.isNotEmpty)
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.8),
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
    );
  }
}

/// Reusable user avatar with optional gradient ring, initials fallback,
/// Hero animation, and pulsing online status dot.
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
      padding: showRing ? const EdgeInsets.all(2.2) : EdgeInsets.zero,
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
          backgroundColor: vibe.gradientStart.withValues(alpha: 0.16),
          backgroundImage:
              imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
          child: imageUrl.isEmpty
              ? (initial.isNotEmpty
                  ? Text(
                      initial,
                      style: GoogleFonts.outfit(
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
              width: radius * 0.56,
              height: radius * 0.56,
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
            Container(
              width: 78,
              height: 78,
              decoration: BoxDecoration(
                gradient: vibe.diagonalGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: vibe.buttonShadow,
              ),
              child: Icon(icon, color: Colors.white, size: 38),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.outfit(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: vibe.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 13,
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
            style: GoogleFonts.poppins(
              fontSize: 11,
              color: vibe.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}
