import 'package:flutter/material.dart';

/// Semantic color tokens for Hangout's dark-first and first-class light themes.
@immutable
class HangoutColors extends ThemeExtension<HangoutColors> {
  const HangoutColors({
    required this.bgBase,
    required this.bgElevated,
    required this.bgSurface,
    required this.bgSurfaceHighlight,
    required this.borderSubtle,
    required this.accentPrimary,
    required this.accentSecondary,
    required this.accentSoft,
    required this.onAccent,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.success,
    required this.warning,
    required this.error,
    required this.navBarBg,
  });

  final Color bgBase;
  final Color bgElevated;
  final Color bgSurface;
  final Color bgSurfaceHighlight;
  final Color borderSubtle;
  final Color accentPrimary;
  final Color accentSecondary;
  final Color accentSoft;
  final Color onAccent;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color success;
  final Color warning;
  final Color error;
  final Color navBarBg;

  static const dark = HangoutColors(
    bgBase: Color(0xFF09090D),
    bgElevated: Color(0xFF12121A),
    bgSurface: Color(0xFF1A1A26),
    bgSurfaceHighlight: Color(0xFF252536),
    borderSubtle: Color(0xFF262636),
    accentPrimary: Color(0xFF8B5CF6),
    accentSecondary: Color(0xFFA78BFA),
    accentSoft: Color(0xFF281E42),
    onAccent: Color(0xFFFFFFFF),
    textPrimary: Color(0xFFF5F5FA),
    textSecondary: Color(0xFFA4A4BC),
    textMuted: Color(0xFF707089),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    error: Color(0xFFF87171),
    navBarBg: Color(0xFF0E0E15),
  );

  static const light = HangoutColors(
    bgBase: Color(0xFFF7F6FB),
    bgElevated: Color(0xFFFFFFFF),
    bgSurface: Color(0xFFEEEAF8),
    bgSurfaceHighlight: Color(0xFFE3DCF5),
    borderSubtle: Color(0xFFE2DDF0),
    accentPrimary: Color(0xFF6D28D9),
    accentSecondary: Color(0xFF7C3AED),
    accentSoft: Color(0xFFEDE9FE),
    onAccent: Color(0xFFFFFFFF),
    textPrimary: Color(0xFF14121D),
    textSecondary: Color(0xFF4F4A63),
    textMuted: Color(0xFF736D8A),
    success: Color(0xFF059669),
    warning: Color(0xFFD97706),
    error: Color(0xFFDC2626),
    navBarBg: Color(0xFFFFFFFF),
  );

  @override
  HangoutColors copyWith({
    Color? bgBase,
    Color? bgElevated,
    Color? bgSurface,
    Color? bgSurfaceHighlight,
    Color? borderSubtle,
    Color? accentPrimary,
    Color? accentSecondary,
    Color? accentSoft,
    Color? onAccent,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? success,
    Color? warning,
    Color? error,
    Color? navBarBg,
  }) {
    return HangoutColors(
      bgBase: bgBase ?? this.bgBase,
      bgElevated: bgElevated ?? this.bgElevated,
      bgSurface: bgSurface ?? this.bgSurface,
      bgSurfaceHighlight: bgSurfaceHighlight ?? this.bgSurfaceHighlight,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      accentPrimary: accentPrimary ?? this.accentPrimary,
      accentSecondary: accentSecondary ?? this.accentSecondary,
      accentSoft: accentSoft ?? this.accentSoft,
      onAccent: onAccent ?? this.onAccent,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      navBarBg: navBarBg ?? this.navBarBg,
    );
  }

  @override
  HangoutColors lerp(ThemeExtension<HangoutColors>? other, double t) {
    if (other is! HangoutColors) return this;
    return HangoutColors(
      bgBase: Color.lerp(bgBase, other.bgBase, t)!,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgSurfaceHighlight:
          Color.lerp(bgSurfaceHighlight, other.bgSurfaceHighlight, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      accentPrimary: Color.lerp(accentPrimary, other.accentPrimary, t)!,
      accentSecondary: Color.lerp(accentSecondary, other.accentSecondary, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      navBarBg: Color.lerp(navBarBg, other.navBarBg, t)!,
    );
  }
}

extension HangoutColorContext on BuildContext {
  HangoutColors get colors =>
      Theme.of(this).extension<HangoutColors>() ?? HangoutColors.dark;
}

abstract final class HangoutSpacing {
  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double minTouchTarget = 48;
}

abstract final class HangoutRadii {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double pill = 999;
}

abstract final class HangoutMotion {
  static const Duration fast = Duration(milliseconds: 160);
  static const Duration standard = Duration(milliseconds: 260);
  static const Duration emphasized = Duration(milliseconds: 380);
  static const Curve standardCurve = Curves.easeOutCubic;

  static Duration effective(BuildContext context, Duration base) {
    final disable = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return disable ? Duration.zero : base;
  }
}
