// Vibe — Social & Messaging App
import 'package:flutter/material.dart';

/// Selectable chat-inspired palettes (zero purple, red, or green).
/// Modeled on Signal, Telegram, iMessage, and Minimalist Slate dark/light systems.
enum VibePalette {
  cobalt,
  sky,
  azure,
  graphite,
}

/// Colour specification for a Vibe theme preset.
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

/// Central neutral + blue-slate palette for the Vibe app.
/// Inspired by Signal (#3A76F0), Telegram (#24A1DE / #0E1621), and iMessage (#007AFF).
class AppColors {
  // ── Selectable Palettes ─────────────────────────────────────────────────
  static const Map<VibePalette, VibePaletteSpec> palettes = {
    VibePalette.cobalt: VibePaletteSpec(
      name: 'Signal Blue',
      subtitle: 'Crisp cobalt & cool slate',
      gradientStart: Color(0xFF3A76F0),
      gradientEnd: Color(0xFF2563EB),
      darkBubble: Color(0xFF2563EB),
      accent: Color(0xFFF59E0B),
      auroraGlow: Color(0xFF60A5FA),
    ),
    VibePalette.sky: VibePaletteSpec(
      name: 'Telegram Sky',
      subtitle: 'Sky blue & midnight slate',
      gradientStart: Color(0xFF24A1DE),
      gradientEnd: Color(0xFF0284C7),
      darkBubble: Color(0xFF2B5278),
      accent: Color(0xFF38BDF8),
      auroraGlow: Color(0xFF7DD3FC),
    ),
    VibePalette.azure: VibePaletteSpec(
      name: 'iOS Azure',
      subtitle: 'System azure & clean neutral',
      gradientStart: Color(0xFF007AFF),
      gradientEnd: Color(0xFF0055D4),
      darkBubble: Color(0xFF0A84FF),
      accent: Color(0xFFFF9F0A),
      auroraGlow: Color(0xFF5AC8FA),
    ),
    VibePalette.graphite: VibePaletteSpec(
      name: 'Steel Slate',
      subtitle: 'Minimalist monochrome & amber',
      gradientStart: Color(0xFF475569),
      gradientEnd: Color(0xFF334155),
      darkBubble: Color(0xFF3B495E),
      accent: Color(0xFFD97706),
      auroraGlow: Color(0xFF94A3B8),
    ),
  };

  static VibePaletteSpec specOf(VibePalette palette) => palettes[palette]!;

  // ── Primary defaults (Signal Blue) ──────────────────────────────────────
  static const Color gradientStart = Color(0xFF3A76F0);
  static const Color gradientEnd = Color(0xFF2563EB);

  // ── Accent (Warm Amber — zero red/purple/green) ─────────────────────────
  static const Color accent = Color(0xFFF59E0B);

  // ── Backgrounds (Signal / Telegram / Minimalist Blue Slate) ─────────────
  static const Color bgLight = Color(0xFFF7F8FA);
  static const Color bgDark = Color(0xFF0F141C);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color cardDark = Color(0xFF161D29);
  static const Color elevatedLight = Color(0xFFF3F6F9);
  static const Color elevatedDark = Color(0xFF1E2738);

  // ── Text ────────────────────────────────────────────────────────────────
  static const Color textPrimary = Color(0xFF222D3A);
  static const Color textSecondary = Color(0xFF6D7885);
  static const Color textHint = Color(0xFFA0B0BC);
  static const Color textOnGradient = Color(0xFFFFFFFF);

  // ── Border / Divider ────────────────────────────────────────────────────
  static const Color border = Color(0xFFE3E8EB);
  static const Color divider = Color(0xFFEDF1F4);

  // ── Semantic Status (Blue / Amber / Slate — no red or green) ────────────
  static const Color success = Color(0xFF2563EB); // Cobalt confirm
  static const Color error = Color(0xFFD97706); // Warm amber alert
  static const Color online = Color(0xFF38BDF8); // Ice sky online dot
  static const Color mutedSlate = Color(0xFF64748B);

  // ── Chat bubbles ────────────────────────────────────────────────────────
  static const Color sentBubbleStart = Color(0xFF3A76F0);
  static const Color sentBubbleEnd = Color(0xFF2563EB);
  static const Color receivedBubble = Color(0xFFE9E9EB);
  static const Color receivedBubbleDark = Color(0xFF1E2738);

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
    colors: [Color(0xFF161D29), Color(0xFF1E2738)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Shadows ─────────────────────────────────────────────────────────────
  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF0F141C).withValues(alpha: 0.06),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> get buttonShadow => [
        BoxShadow(
          color: const Color(0xFF2563EB).withValues(alpha: 0.28),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ];
}
