// Vibe — Social & Messaging App
import 'package:flutter/material.dart';

/// Selectable gradient theme presets — warm luxury, amber-gold, honey-caramel,
/// and obsidian-chrome (zero blue, purple, red, or green).
enum VibePalette {
  solar,
  bronze,
  honey,
  obsidian,
}

/// Colour specification for a Vibe gradient preset.
class VibePaletteSpec {
  final String name;
  final String subtitle;
  final Color gradientStart;
  final Color gradientEnd;
  final Color darkBubble;
  final Color accent;
  final Color auroraGlow;

  const VibePaletteSpec({
    required this.name,
    required this.subtitle,
    required this.gradientStart,
    required this.gradientEnd,
    required this.darkBubble,
    required this.accent,
    required this.auroraGlow,
  });
}

/// Central Solar Luxury & Warm Champagne / Obsidian colour palette.
class AppColors {
  // ── Selectable Gradient Palettes ────────────────────────────────────────
  static const Map<VibePalette, VibePaletteSpec> palettes = {
    VibePalette.solar: VibePaletteSpec(
      name: 'Solar Gold',
      subtitle: 'Tangerine orange to amber gold',
      gradientStart: Color(0xFFFF7A00),
      gradientEnd: Color(0xFFD49218),
      darkBubble: Color(0xFFC96A0B),
      accent: Color(0xFFFBBF24),
      auroraGlow: Color(0xFFFFB020),
    ),
    VibePalette.bronze: VibePaletteSpec(
      name: 'Royal Bronze',
      subtitle: 'Liquid gold to rich bronze',
      gradientStart: Color(0xFFD4A024),
      gradientEnd: Color(0xFF9A5818),
      darkBubble: Color(0xFF9A5818),
      accent: Color(0xFFE5C158),
      auroraGlow: Color(0xFFE5C158),
    ),
    VibePalette.honey: VibePaletteSpec(
      name: 'Desert Honey',
      subtitle: 'Warm honey to toasted caramel',
      gradientStart: Color(0xFFE68A1E),
      gradientEnd: Color(0xFFB45309),
      darkBubble: Color(0xFFB45309),
      accent: Color(0xFFF3C677),
      auroraGlow: Color(0xFFF59E0B),
    ),
    VibePalette.obsidian: VibePaletteSpec(
      name: 'Obsidian Gold',
      subtitle: 'Brushed titanium & champagne glow',
      gradientStart: Color(0xFF524B44),
      gradientEnd: Color(0xFF2B2622),
      darkBubble: Color(0xFF3E362E),
      accent: Color(0xFFD4AF37),
      auroraGlow: Color(0xFFD4AF37),
    ),
  };

  static VibePaletteSpec specOf(VibePalette palette) => palettes[palette]!;

  // ── Primary defaults (Solar Gold) ───────────────────────────────────────
  static const Color gradientStart = Color(0xFFFF7A00);
  static const Color gradientEnd = Color(0xFFD49218);

  // ── Accent ──────────────────────────────────────────────────────────────
  static const Color accent = Color(0xFFFBBF24);

  // ── Backgrounds (Champagne Minimalist Light / Deep Obsidian Dark) ───────
  static const Color bgLight = Color(0xFFF7F4EF);
  static const Color bgDark = Color(0xFF12100E);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF1B1815);
  static const Color elevatedLight = Color(0xFFEFECE6);
  static const Color elevatedDark = Color(0xFF26211C);

  // ── Text ────────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF1F1A17);
  static const Color textSecondary = Color(0xFF786D63);
  static const Color textHint = Color(0xFFABA096);
  static const Color textOnGradient = Color(0xFFFFFFFF);

  // ── Border / Divider ────────────────────────────────────────────────────
  static const Color border = Color(0xFFE5DDD2);
  static const Color divider = Color(0xFFEDE6DC);

  // ── Status (Warm Amber / Gold / Bronze / Taupe — zero red/green/blue) ───
  static const Color success = Color(0xFFD97706);
  static const Color error = Color(0xFF9A5818);
  static const Color online = Color(0xFFFBBF24);
  static const Color mutedSlate = Color(0xFF6E655D);

  // ── Chat bubbles ────────────────────────────────────────────────────────
  static const Color sentBubbleStart = Color(0xFFFF7A00);
  static const Color sentBubbleEnd = Color(0xFFD49218);
  static const Color receivedBubble = Color(0xFFEDE8DF);
  static const Color receivedBubbleDark = Color(0xFF26211C);

  // ── Gradients ───────────────────────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [gradientStart, gradientEnd],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient primaryGradientVertical = LinearGradient(
    colors: [gradientStart, gradientEnd],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient sentBubbleGradient = LinearGradient(
    colors: [sentBubbleStart, sentBubbleEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient headerGradient = LinearGradient(
    colors: [Color(0xFFFF7A00), Color(0xFFF39C12), Color(0xFFD4AF37)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Shadows ─────────────────────────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF1F1A17).withValues(alpha: 0.07),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  static List<BoxShadow> get buttonShadow => [
        BoxShadow(
          color: const Color(0xFFD97706).withValues(alpha: 0.34),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ];
}
