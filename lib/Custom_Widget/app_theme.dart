// Vibe — Social & Messaging App
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Adaptive theme tokens registered as a [ThemeExtension] so light/dark mode
/// and live [VibePalette] gradient switches animate smoothly across every screen.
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
          ? const Color(0xFF1B1815).withValues(alpha: 0.84)
          : Colors.white.withValues(alpha: 0.86),
      glassBorder: isDark
          ? spec.auroraGlow.withValues(alpha: 0.22)
          : const Color(0xFFE5DDD2),
      textPrimary: isDark ? const Color(0xFFF7F4EF) : AppColors.textPrimary,
      textSecondary:
          isDark ? const Color(0xFFB2A79B) : AppColors.textSecondary,
      textHint: isDark ? const Color(0xFF695F56) : AppColors.textHint,
      receivedBubble:
          isDark ? AppColors.receivedBubbleDark : AppColors.receivedBubble,
      divider: isDark ? const Color(0xFF28221C) : AppColors.divider,
      border: isDark ? const Color(0xFF322B24) : AppColors.border,
      shimmerBase: isDark ? const Color(0xFF1B1815) : const Color(0xFFE8E2D9),
      shimmerHighlight:
          isDark ? const Color(0xFF2A241E) : const Color(0xFFF7F4EF),
      shadowColor: isDark
          ? Colors.black.withValues(alpha: 0.44)
          : const Color(0xFF1F1A17).withValues(alpha: 0.08),
    );
  }

  LinearGradient get primaryGradient => LinearGradient(
        colors: [gradientStart, gradientEnd],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
      );

  LinearGradient get diagonalGradient => LinearGradient(
        colors: [gradientStart, auroraGlow, gradientEnd],
        stops: const [0.0, 0.48, 1.0],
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
        stops: const [0.0, 0.48, 1.0],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: shadowColor,
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ];

  List<BoxShadow> get buttonShadow => [
        BoxShadow(
          color: gradientStart.withValues(alpha: 0.34),
          blurRadius: 18,
          offset: const Offset(0, 7),
        ),
        BoxShadow(
          color: gradientEnd.withValues(alpha: 0.16),
          blurRadius: 6,
          offset: const Offset(0, 2),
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
      VibeThemeColors.from(VibePalette.solar, isDark: isDark);
}

/// Material 3 theme definitions for light and dark modes.
class AppTheme {
  static ThemeData get light => lightFor(VibePalette.solar);
  static ThemeData get dark => darkFor(VibePalette.solar);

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
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        titleTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      cardTheme: CardThemeData(
        color: tokens.cardBg,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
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
        elevation: lerpDouble(4, 2, isDark ? 1 : 0),
      ),
      dividerColor: tokens.divider,
      listTileTheme: ListTileThemeData(
        iconColor: tokens.gradientStart,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.cardBg,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: tokens.glassBorder),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: tokens.cardBg,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: tokens.glassBorder),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? tokens.elevatedBg : const Color(0xFF2B2622),
        contentTextStyle: GoogleFonts.inter(
          color: Colors.white,
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: tokens.accent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return tokens.textHint;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.gradientStart;
          return tokens.elevatedBg;
        }),
        trackOutlineColor: WidgetStateProperty.all(tokens.border),
      ),
    );
  }
}
