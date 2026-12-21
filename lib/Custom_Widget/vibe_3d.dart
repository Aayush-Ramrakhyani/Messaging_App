// Vibe — Social & Messaging App
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_theme.dart';

/// 3D orbiting brand emblem with dual tilted rings and an animated sine-wave crest.
/// Works purely with Flutter transforms + [CustomPainter] at 60 fps.
class Vibe3DEmblem extends StatefulWidget {
  final double size;
  final bool showRings;

  const Vibe3DEmblem({
    super.key,
    this.size = 116,
    this.showRings = true,
  });

  @override
  State<Vibe3DEmblem> createState() => _Vibe3DEmblemState();
}

class _Vibe3DEmblemState extends State<Vibe3DEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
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
    final s = widget.size;

    return AnimatedBuilder(
      animation: _controller,
      builder: (_, __) {
        final t = _controller.value * 2 * math.pi;
        final floatY = math.sin(t) * (s * 0.03);
        final tiltX = math.sin(t) * 0.14;
        final tiltY = math.cos(t) * 0.18;

        return Transform.translate(
          offset: Offset(0, floatY),
          child: SizedBox(
            width: s * 1.28,
            height: s * 1.28,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Ambient outer glow halo
                Container(
                  width: s * 1.05,
                  height: s * 1.05,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        vibe.auroraGlow.withValues(alpha: 0.42),
                        vibe.gradientEnd.withValues(alpha: 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),

                // Outer orbital 3D ring 1
                if (widget.showRings)
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.002)
                      ..rotateX(1.12 + math.sin(t) * 0.12)
                      ..rotateY(0.38)
                      ..rotateZ(t),
                    child: Container(
                      width: s * 1.2,
                      height: s * 1.2,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.38),
                          width: 2.0,
                        ),
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: vibe.auroraGlow,
                                blurRadius: 10,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                // Outer orbital 3D ring 2 (counter-tilted)
                if (widget.showRings)
                  Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.002)
                      ..rotateX(-1.05 + math.cos(t) * 0.1)
                      ..rotateY(-0.48)
                      ..rotateZ(-t * 0.8),
                    child: Container(
                      width: s * 1.12,
                      height: s * 1.12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: vibe.auroraGlow.withValues(alpha: 0.45),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),

                // Central 3D glossy emblem sphere
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, 0.002)
                    ..rotateX(tiltX)
                    ..rotateY(tiltY),
                  child: Container(
                    width: s * 0.84,
                    height: s * 0.84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withValues(alpha: 0.34),
                          vibe.gradientStart.withValues(alpha: 0.45),
                          vibe.gradientEnd.withValues(alpha: 0.65),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.55),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: vibe.gradientEnd.withValues(alpha: 0.45),
                          blurRadius: 24,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CustomPaint(
                      painter: _WaveEmblemPainter(phase: t),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _WaveEmblemPainter extends CustomPainter {
  final double phase;
  const _WaveEmblemPainter({required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    // Glossy specular top arc
    final glossPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.42),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.5));
    canvas.drawOval(
      Rect.fromLTWH(
        size.width * 0.14,
        size.height * 0.06,
        size.width * 0.72,
        size.height * 0.34,
      ),
      glossPaint,
    );

    // Three layered flowing sound/vibe waves
    final configs = [
      (0.50, 0.11, 1.0, 0.42),
      (0.57, 0.09, 1.6, 0.68),
      (0.64, 0.07, 2.3, 0.92),
    ];

    for (final (yRatio, ampRatio, freqOffset, opacity) in configs) {
      final path = Path();
      final baseY = size.height * yRatio;
      final amp = size.height * ampRatio;
      path.moveTo(0, size.height);
      path.lineTo(0, baseY);
      for (double x = 0; x <= size.width; x += 2) {
        final norm = x / size.width;
        final y = baseY +
            math.sin(norm * 2 * math.pi * 1.4 + phase + freqOffset) * amp;
        path.lineTo(x, y);
      }
      path.lineTo(size.width, size.height);
      path.close();

      canvas.drawPath(
        path,
        Paint()..color = Colors.white.withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveEmblemPainter oldDelegate) =>
      oldDelegate.phase != phase;
}

/// Interactive 3D perspective tilt card driven by pointer touch/hover without
/// interfering with vertical list scrolling. Adds a subtle specular light sheen.
class Vibe3DTiltCard extends StatefulWidget {
  final Widget child;
  final double maxTilt;
  final BorderRadius borderRadius;
  final bool enabled;

  const Vibe3DTiltCard({
    super.key,
    required this.child,
    this.maxTilt = 0.055,
    this.borderRadius = const BorderRadius.all(Radius.circular(22)),
    this.enabled = true,
  });

  @override
  State<Vibe3DTiltCard> createState() => _Vibe3DTiltCardState();
}

class _Vibe3DTiltCardState extends State<Vibe3DTiltCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _resetController;
  Offset _targetTilt = Offset.zero;
  Offset _currentTilt = Offset.zero;
  Offset _startTilt = Offset.zero;

  @override
  void initState() {
    super.initState();
    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )..addListener(() {
        final t = Curves.easeOutCubic.transform(_resetController.value);
        setState(() {
          _currentTilt = Offset.lerp(_startTilt, Offset.zero, t)!;
        });
      });
  }

  @override
  void dispose() {
    _resetController.dispose();
    super.dispose();
  }

  void _updateFromLocal(Offset localPos, Size size) {
    if (!widget.enabled || size.width == 0 || size.height == 0) return;
    _resetController.stop();
    final nx = ((localPos.dx / size.width) - 0.5) * 2;
    final ny = ((localPos.dy / size.height) - 0.5) * 2;
    _targetTilt = Offset(
      (-ny).clamp(-1.0, 1.0) * widget.maxTilt,
      nx.clamp(-1.0, 1.0) * widget.maxTilt,
    );
    setState(() => _currentTilt = _targetTilt);
  }

  void _resetTilt() {
    if (_currentTilt == Offset.zero) return;
    _startTilt = _currentTilt;
    _resetController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    return LayoutBuilder(
      builder: (context, constraints) {
        return Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (e) {
            final box = context.findRenderObject() as RenderBox?;
            if (box != null) _updateFromLocal(e.localPosition, box.size);
          },
          onPointerMove: (e) {
            final box = context.findRenderObject() as RenderBox?;
            if (box != null) _updateFromLocal(e.localPosition, box.size);
          },
          onPointerUp: (_) => _resetTilt(),
          onPointerCancel: (_) => _resetTilt(),
          child: MouseRegion(
            onHover: (e) {
              final box = context.findRenderObject() as RenderBox?;
              if (box != null) _updateFromLocal(e.localPosition, box.size);
            },
            onExit: (_) => _resetTilt(),
            child: Transform(
              alignment: Alignment.center,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012)
                ..rotateX(_currentTilt.dx)
                ..rotateY(_currentTilt.dy),
              child: Stack(
                children: [
                  widget.child,
                  if (_currentTilt != Offset.zero)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: ClipRRect(
                          borderRadius: widget.borderRadius,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(
                                  -_currentTilt.dy * 10,
                                  _currentTilt.dx * 10,
                                ),
                                end: Alignment(
                                  _currentTilt.dy * 10,
                                  -_currentTilt.dx * 10,
                                ),
                                colors: [
                                  Colors.white.withValues(alpha: 0.14),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 3D Y-axis card flip between [front] and [back] widgets with true perspective
/// and automatic mirror correction at 90 degrees.
class Vibe3DFlipCard extends StatelessWidget {
  final bool isFlipped;
  final Widget front;
  final Widget back;
  final Duration duration;

  const Vibe3DFlipCard({
    super.key,
    required this.isFlipped,
    required this.front,
    required this.back,
    this.duration = const Duration(milliseconds: 580),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: isFlipped ? math.pi : 0),
      duration: duration,
      curve: Curves.easeInOutCubic,
      builder: (_, angle, __) {
        final showBack = angle > math.pi / 2;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0011)
            ..rotateY(angle),
          child: showBack
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()..rotateY(math.pi),
                  child: back,
                )
              : front,
        );
      },
    );
  }
}

/// 3D cover-flow depth transform wrapper for items inside a [PageView].
class Vibe3DCarouselItem extends StatelessWidget {
  final PageController controller;
  final int index;
  final Widget child;

  const Vibe3DCarouselItem({
    super.key,
    required this.controller,
    required this.index,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        double page = index.toDouble();
        if (controller.hasClients && controller.position.haveDimensions) {
          page = controller.page ?? controller.initialPage.toDouble();
        }
        final delta = (page - index).clamp(-1.5, 1.5);
        final absDelta = delta.abs();
        final scale = (1.0 - absDelta * 0.14).clamp(0.82, 1.0);
        final angleY = delta * 0.36;

        return Center(
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0013)
              ..rotateY(angleY)
              ..scaleByDouble(scale, scale, 1.0, 1.0),
            child: Opacity(
              opacity: (1.0 - absDelta * 0.25).clamp(0.55, 1.0),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

/// Interactive 3D swipeable card for Accept/Decline actions (e.g. Friend Requests).
class Vibe3DSwipeCard extends StatefulWidget {
  final Widget child;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const Vibe3DSwipeCard({
    super.key,
    required this.child,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  State<Vibe3DSwipeCard> createState() => _Vibe3DSwipeCardState();
}

class _Vibe3DSwipeCardState extends State<Vibe3DSwipeCard>
    with SingleTickerProviderStateMixin {
  Offset _drag = Offset.zero;
  late final AnimationController _snapController;
  Offset _snapStart = Offset.zero;
  Offset _snapEnd = Offset.zero;
  VoidCallback? _pendingAction;

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    )
      ..addListener(() {
        final t = Curves.easeOutCubic.transform(_snapController.value);
        setState(() {
          _drag = Offset.lerp(_snapStart, _snapEnd, t)!;
        });
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && _pendingAction != null) {
          final act = _pendingAction!;
          _pendingAction = null;
          act();
        }
      });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  void _animateTo(Offset end, {VoidCallback? then}) {
    _snapStart = _drag;
    _snapEnd = end;
    _pendingAction = then;
    _snapController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_drag.dx / 130).clamp(-1.0, 1.0);
    final isAccepting = progress > 0.12;
    final isDeclining = progress < -0.12;

    return GestureDetector(
      onPanUpdate: (d) {
        _snapController.stop();
        setState(() => _drag += d.delta);
      },
      onPanEnd: (d) {
        if (_drag.dx > 105 || d.velocity.pixelsPerSecond.dx > 550) {
          HapticFeedback.mediumImpact();
          _animateTo(const Offset(460, 40), then: widget.onAccept);
        } else if (_drag.dx < -105 || d.velocity.pixelsPerSecond.dx < -550) {
          HapticFeedback.lightImpact();
          _animateTo(const Offset(-460, 40), then: widget.onDecline);
        } else {
          _animateTo(Offset.zero);
        }
      },
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..translateByDouble(_drag.dx, _drag.dy * 0.35, 0.0, 1.0)
          ..rotateZ(progress * 0.16)
          ..rotateY(-progress * 0.18),
        child: Stack(
          children: [
            widget.child,
            if (isAccepting)
              Positioned(
                top: 20,
                left: 20,
                child: Opacity(
                  opacity: progress.abs().clamp(0.0, 1.0),
                  child: const _SwipeStamp(
                    label: 'ACCEPT',
                    color: AppColors.success,
                    angle: -0.18,
                  ),
                ),
              ),
            if (isDeclining)
              Positioned(
                top: 20,
                right: 20,
                child: Opacity(
                  opacity: progress.abs().clamp(0.0, 1.0),
                  child: const _SwipeStamp(
                    label: 'DECLINE',
                    color: AppColors.error,
                    angle: 0.18,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SwipeStamp extends StatelessWidget {
  final String label;
  final Color color;
  final double angle;

  const _SwipeStamp({
    required this.label,
    required this.color,
    required this.angle,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color, width: 2.5),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.w800,
            fontSize: 15,
            letterSpacing: 1.5,
          ),
        ),
      ),
    );
  }
}
