// Vibe — Social & Messaging App
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Adaptive theme tokens registered as a [ThemeExtension] so light/dark mode
/// and live [VibePalette] switches animate smoothly across every screen.
class VibeThemeColors extends ThemeExtension<VibeThemeColors> {
  final VibePalette palette;
  final Color gradientStart;
  final Color gradientEnd;
  final Color darkBubble;
  final Color accent;
  final Color auroraGlow;
  final Color scaffoldBg;
  final Color cardBg;
  final Color elevatedBg;
  final Color glassBg;
  final Color glassBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color textHint;
  final Color receivedBubble;
  final Color divider;
  final Color border;
  final Color shimmerBase;
  final Color shimmerHighlight;
  final Color shadowColor;

  const VibeThemeColors({
    required this.palette,
    required this.gradientStart,
    required this.gradientEnd,
    required this.darkBubble,
    required this.accent,
    required this.auroraGlow,
    required this.scaffoldBg,
    required this.cardBg,
    required this.elevatedBg,
    required this.glassBg,
    required this.glassBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.textHint,
    required this.receivedBubble,
    required this.divider,
    required this.border,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.shadowColor,
  });

  factory VibeThemeColors.from(VibePalette palette, {required bool isDark}) {
    final spec = AppColors.specOf(palette);
    return VibeThemeColors(
      palette: palette,
      gradientStart: spec.gradientStart,
      gradientEnd: spec.gradientEnd,
      darkBubble: spec.darkBubble,
      accent: spec.accent,
      auroraGlow: spec.auroraGlow,
      scaffoldBg: isDark ? AppColors.bgDark : AppColors.bgLight,
      cardBg: isDark ? AppColors.cardDark : AppColors.cardLight,
      elevatedBg: isDark ? AppColors.elevatedDark : AppColors.elevatedLight,
      glassBg: isDark
          ? const Color(0xFF161D29).withValues(alpha: 0.84)
          : Colors.white.withValues(alpha: 0.88),
      glassBorder: isDark
          ? Colors.white.withValues(alpha: 0.08)
          : const Color(0xFFE3E8EB),
      textPrimary: isDark ? const Color(0xFFF1F5F9) : AppColors.textPrimary,
      textSecondary:
          isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
      textHint: isDark ? const Color(0xFF475569) : AppColors.textHint,
      receivedBubble:
          isDark ? AppColors.receivedBubbleDark : AppColors.receivedBubble,
      divider: isDark ? Colors.white10 : AppColors.divider,
      border: isDark ? Colors.white12 : AppColors.border,
      shimmerBase: isDark ? const Color(0xFF161D29) : const Color(0xFFE3E8EB),
      shimmerHighlight:
          isDark ? const Color(0xFF1E2738) : const Color(0xFFF7F8FA),
      shadowColor: isDark
          ? Colors.black.withValues(alpha: 0.36)
          : const Color(0xFF0F141C).withValues(alpha: 0.06),
    );
  }

  LinearGradient get primaryGradient => LinearGradient(
        colors: [gradientStart, gradientEnd],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      );

  LinearGradient get diagonalGradient => LinearGradient(
        colors: [gradientStart, gradientEnd],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  LinearGradient get verticalGradient => LinearGradient(
        colors: [gradientStart, gradientEnd],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      );

  LinearGradient get sentBubbleGradient => LinearGradient(
        colors: [gradientStart, gradientEnd],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  LinearGradient get headerGradient => LinearGradient(
        colors: [gradientStart, auroraGlow, gradientEnd],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: shadowColor,
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ];

  List<BoxShadow> get buttonShadow => [
        BoxShadow(
          color: gradientEnd.withValues(alpha: 0.28),
          blurRadius: 14,
          offset: const Offset(0, 6),
        ),
      ];

  @override
  VibeThemeColors copyWith({
    VibePalette? palette,
    Color? gradientStart,
    Color? gradientEnd,
    Color? darkBubble,
    Color? accent,
    Color? auroraGlow,
    Color? scaffoldBg,
    Color? cardBg,
    Color? elevatedBg,
    Color? glassBg,
    Color? glassBorder,
    Color? textPrimary,
    Color? textSecondary,
    Color? textHint,
    Color? receivedBubble,
    Color? divider,
    Color? border,
    Color? shimmerBase,
    Color? shimmerHighlight,
    Color? shadowColor,
  }) {
    return VibeThemeColors(
      palette: palette ?? this.palette,
      gradientStart: gradientStart ?? this.gradientStart,
      gradientEnd: gradientEnd ?? this.gradientEnd,
      darkBubble: darkBubble ?? this.darkBubble,
      accent: accent ?? this.accent,
      auroraGlow: auroraGlow ?? this.auroraGlow,
      scaffoldBg: scaffoldBg ?? this.scaffoldBg,
      cardBg: cardBg ?? this.cardBg,
      elevatedBg: elevatedBg ?? this.elevatedBg,
      glassBg: glassBg ?? this.glassBg,
      glassBorder: glassBorder ?? this.glassBorder,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textHint: textHint ?? this.textHint,
      receivedBubble: receivedBubble ?? this.receivedBubble,
      divider: divider ?? this.divider,
      border: border ?? this.border,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
      shadowColor: shadowColor ?? this.shadowColor,
    );
  }

  @override
  VibeThemeColors lerp(ThemeExtension<VibeThemeColors>? other, double t) {
    if (other is! VibeThemeColors) return this;
    return VibeThemeColors(
      palette: t < 0.5 ? palette : other.palette,
      gradientStart: Color.lerp(gradientStart, other.gradientStart, t)!,
      gradientEnd: Color.lerp(gradientEnd, other.gradientEnd, t)!,
      darkBubble: Color.lerp(darkBubble, other.darkBubble, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      auroraGlow: Color.lerp(auroraGlow, other.auroraGlow, t)!,
      scaffoldBg: Color.lerp(scaffoldBg, other.scaffoldBg, t)!,
      cardBg: Color.lerp(cardBg, other.cardBg, t)!,
      elevatedBg: Color.lerp(elevatedBg, other.elevatedBg, t)!,
      glassBg: Color.lerp(glassBg, other.glassBg, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textHint: Color.lerp(textHint, other.textHint, t)!,
      receivedBubble: Color.lerp(receivedBubble, other.receivedBubble, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      border: Color.lerp(border, other.border, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight:
          Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
    );
  }
}

/// Convenience accessor for adaptive Vibe theme tokens anywhere in widgets.
extension VibeThemeContext on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  VibeThemeColors get vibe =>
      Theme.of(this).extension<VibeThemeColors>() ??
      VibeThemeColors.from(VibePalette.cobalt, isDark: isDark);
}

/// Material 3 theme definitions for light and dark modes.
class AppTheme {
  static ThemeData get light => lightFor(VibePalette.cobalt);
  static ThemeData get dark => darkFor(VibePalette.cobalt);

  static ThemeData lightFor(VibePalette palette) =>
      _build(palette: palette, isDark: false);

  static ThemeData darkFor(VibePalette palette) =>
      _build(palette: palette, isDark: true);

  static ThemeData _build({
    required VibePalette palette,
    required bool isDark,
  }) {
    final tokens = VibeThemeColors.from(palette, isDark: isDark);
    final baseText = isDark
        ? GoogleFonts.interTextTheme(ThemeData.dark().textTheme)
        : GoogleFonts.interTextTheme();

    final displayStyle = GoogleFonts.plusJakartaSans(
      fontWeight: FontWeight.w700,
      color: tokens.textPrimary,
    );

    final textTheme = baseText
        .copyWith(
          displayLarge: displayStyle.copyWith(fontSize: 36),
          headlineLarge: displayStyle.copyWith(fontSize: 28),
          headlineMedium: displayStyle.copyWith(fontSize: 22),
          titleLarge: displayStyle.copyWith(fontSize: 18),
        )
        .apply(
          bodyColor: tokens.textPrimary,
          displayColor: tokens.textPrimary,
        );

    final colorScheme = isDark
        ? ColorScheme.dark(
            primary: tokens.gradientStart,
            secondary: tokens.auroraGlow,
            tertiary: tokens.accent,
            surface: tokens.cardBg,
            error: AppColors.error,
            onPrimary: Colors.white,
            onSurface: tokens.textPrimary,
          )
        : ColorScheme.light(
            primary: tokens.gradientStart,
            secondary: tokens.gradientEnd,
            tertiary: tokens.accent,
            surface: tokens.cardBg,
            error: AppColors.error,
            onPrimary: Colors.white,
            onSurface: tokens.textPrimary,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: isDark ? Brightness.dark : Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.scaffoldBg,
      textTheme: textTheme,
      extensions: [tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle:
            isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: tokens.textPrimary,
        ),
        iconTheme: IconThemeData(color: tokens.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: tokens.cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        margin: EdgeInsets.zero,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.elevatedBg,
        hintStyle: TextStyle(color: tokens.textHint, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.gradientStart, width: 1.8),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: tokens.border),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: tokens.gradientStart,
          foregroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 0,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tokens.gradientStart,
        foregroundColor: Colors.white,
        elevation: lerpDouble(3, 2, isDark ? 1 : 0),
      ),
      dividerColor: tokens.divider,
      listTileTheme: ListTileThemeData(
        iconColor: tokens.gradientStart,
      ),
    );
  }
}
