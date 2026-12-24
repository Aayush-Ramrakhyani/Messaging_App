// Vibe — Social & Messaging App
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_theme.dart';

/// Tactile 3D-extruded primary action button using the active Solar Luxury
/// gradient palette (Solar Gold, Royal Bronze, Desert Honey, Obsidian Gold).
class GradientButton extends StatefulWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;
  final double? width;
  final IconData? icon;

  const GradientButton({
    super.key,
    required this.text,
    this.onPressed,
    this.isLoading = false,
    this.width,
    this.icon,
  });

  @override
  State<GradientButton> createState() => _GradientButtonState();
}

class _GradientButtonState extends State<GradientButton> {
  bool _pressed = false;

  bool get _enabled => widget.onPressed != null && !widget.isLoading;

  @override
  Widget build(BuildContext context) {
    final vibe = context.vibe;

    return GestureDetector(
      onTapDown: _enabled
          ? (_) {
              HapticFeedback.lightImpact();
              setState(() => _pressed = true);
            }
          : null,
      onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: _enabled ? () => setState(() => _pressed = false) : null,
      onTap: _enabled ? widget.onPressed : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        width: widget.width ?? double.infinity,
        height: 52,
        transform: Matrix4.identity()
          ..translateByDouble(0.0, _pressed ? 2.5 : 0.0, 0.0, 1.0)
          ..scaleByDouble(
              _pressed ? 0.985 : 1.0, _pressed ? 0.985 : 1.0, 1.0, 1.0),
        transformAlignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: _enabled || widget.isLoading
              ? vibe.diagonalGradient
              : LinearGradient(
                  colors: [
                    vibe.textHint.withValues(alpha: 0.45),
                    vibe.textHint.withValues(alpha: 0.35),
                  ],
                ),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: Colors.white.withValues(alpha: _pressed ? 0.14 : 0.28),
            width: 1,
          ),
          boxShadow: (_enabled && !_pressed)
              ? [
                  ...vibe.buttonShadow,
                  BoxShadow(
                    color: vibe.gradientEnd.withValues(alpha: 0.48),
                    offset: const Offset(0, 3),
                    blurRadius: 0,
                  ),
                ]
              : [],
        ),
        child: Center(
          child: widget.isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.icon != null) ...[
                      Icon(widget.icon, color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      widget.text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
