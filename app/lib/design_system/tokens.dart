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
    this.live = const Color(0xFFFF5A5F),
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

  /// "On air" indicator. Always paired with a text label, never colour alone.
  final Color live;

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
    Color? live,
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
      live: live ?? this.live,
    );
  }

  @override
  HangoutColors lerp(ThemeExtension<HangoutColors>? other, double t) {
    if (other is! HangoutColors) return this;
    return HangoutColors(
      bgBase: Color.lerp(bgBase, other.bgBase, t)!,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgSurfaceHighlight: Color.lerp(
        bgSurfaceHighlight,
        other.bgSurfaceHighlight,
        t,
      )!,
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
      live: Color.lerp(live, other.live, t)!,
    );
  }
}

/// User-selectable visual palettes. Each has a dark and a light variant tuned
/// for WCAG AA text contrast on its surfaces.
enum HangoutPalette {
  midnight('Midnight', 'Violet after dark'),
  aurora('Aurora', 'Teal northern light'),
  ember('Ember', 'Warm dusk coral'),
  monsoon('Monsoon', 'Deep rain blue'),
  gold('Gold', 'Black and gold record', premium: true),
  vinyl('Vinyl', 'Warm retro cream', premium: true),
  neon('Neon', 'Electric pink and cyan', premium: true);

  const HangoutPalette(this.label, this.description, {this.premium = false});
  final String label;
  final String description;

  /// Premium-only themes; the four originals stay free.
  final bool premium;

  HangoutColors get dark => switch (this) {
    HangoutPalette.midnight => HangoutColors.dark,
    HangoutPalette.aurora => const HangoutColors(
      bgBase: Color(0xFF061110),
      bgElevated: Color(0xFF0C1A18),
      bgSurface: Color(0xFF122522),
      bgSurfaceHighlight: Color(0xFF1B3430),
      borderSubtle: Color(0xFF1C302D),
      accentPrimary: Color(0xFF2DD4BF),
      accentSecondary: Color(0xFF5EEAD4),
      accentSoft: Color(0xFF113A35),
      onAccent: Color(0xFF032420),
      textPrimary: Color(0xFFEFFAF8),
      textSecondary: Color(0xFF9EC3BD),
      textMuted: Color(0xFF6E918B),
      success: Color(0xFF4ADE80),
      warning: Color(0xFFFBBF24),
      error: Color(0xFFF87171),
      navBarBg: Color(0xFF081513),
    ),
    HangoutPalette.ember => const HangoutColors(
      bgBase: Color(0xFF110A08),
      bgElevated: Color(0xFF1B120F),
      bgSurface: Color(0xFF261915),
      bgSurfaceHighlight: Color(0xFF34231D),
      borderSubtle: Color(0xFF33221C),
      accentPrimary: Color(0xFFFF8A5B),
      accentSecondary: Color(0xFFFFB38A),
      accentSoft: Color(0xFF45241A),
      onAccent: Color(0xFF2A0D03),
      textPrimary: Color(0xFFFFF4EE),
      textSecondary: Color(0xFFCDB0A4),
      textMuted: Color(0xFF977C71),
      success: Color(0xFF4ADE80),
      warning: Color(0xFFFCD34D),
      error: Color(0xFFFB7185),
      navBarBg: Color(0xFF150D0A),
      live: Color(0xFFFF4D6D),
    ),
    HangoutPalette.monsoon => const HangoutColors(
      bgBase: Color(0xFF060A13),
      bgElevated: Color(0xFF0C1322),
      bgSurface: Color(0xFF131D31),
      bgSurfaceHighlight: Color(0xFF1C2943),
      borderSubtle: Color(0xFF1B2740),
      accentPrimary: Color(0xFF60A5FA),
      accentSecondary: Color(0xFF93C5FD),
      accentSoft: Color(0xFF14284A),
      onAccent: Color(0xFF041431),
      textPrimary: Color(0xFFF0F5FF),
      textSecondary: Color(0xFFA3B4D1),
      textMuted: Color(0xFF6F809E),
      success: Color(0xFF34D399),
      warning: Color(0xFFFBBF24),
      error: Color(0xFFF87171),
      navBarBg: Color(0xFF080E19),
    ),
    HangoutPalette.gold => const HangoutColors(
      bgBase: Color(0xFF0B0907),
      bgElevated: Color(0xFF15110B),
      bgSurface: Color(0xFF1E1810),
      bgSurfaceHighlight: Color(0xFF2B2216),
      borderSubtle: Color(0xFF2D2417),
      accentPrimary: Color(0xFFE3B341),
      accentSecondary: Color(0xFFF2CF72),
      accentSoft: Color(0xFF33270F),
      onAccent: Color(0xFF1A1205),
      textPrimary: Color(0xFFFBF5E8),
      textSecondary: Color(0xFFC4B497),
      textMuted: Color(0xFF8E8068),
      success: Color(0xFF34D399),
      warning: Color(0xFFFBBF24),
      error: Color(0xFFF87171),
      navBarBg: Color(0xFF0E0B08),
    ),
    HangoutPalette.vinyl => const HangoutColors(
      bgBase: Color(0xFF14100D),
      bgElevated: Color(0xFF1D1814),
      bgSurface: Color(0xFF27201A),
      bgSurfaceHighlight: Color(0xFF342A22),
      borderSubtle: Color(0xFF362C23),
      accentPrimary: Color(0xFFE0784A),
      accentSecondary: Color(0xFFEFA07A),
      accentSoft: Color(0xFF3B2519),
      onAccent: Color(0xFF1F0E06),
      textPrimary: Color(0xFFF6EDE2),
      textSecondary: Color(0xFFC9B8A6),
      textMuted: Color(0xFF948372),
      success: Color(0xFF6EE7B7),
      warning: Color(0xFFFCD34D),
      error: Color(0xFFFB7185),
      navBarBg: Color(0xFF17120F),
    ),
    HangoutPalette.neon => const HangoutColors(
      bgBase: Color(0xFF07060F),
      bgElevated: Color(0xFF0F0D1C),
      bgSurface: Color(0xFF171429),
      bgSurfaceHighlight: Color(0xFF221D3A),
      borderSubtle: Color(0xFF231F3B),
      accentPrimary: Color(0xFFFF3EA5),
      accentSecondary: Color(0xFF22D3EE),
      accentSoft: Color(0xFF3A1030),
      onAccent: Color(0xFFFFFFFF),
      textPrimary: Color(0xFFF7F3FF),
      textSecondary: Color(0xFFB3A9D6),
      textMuted: Color(0xFF7A71A0),
      success: Color(0xFF34D399),
      warning: Color(0xFFFBBF24),
      error: Color(0xFFF87171),
      navBarBg: Color(0xFF0A0815),
      live: Color(0xFFFF4D6D),
    ),
  };

  HangoutColors get light => switch (this) {
    HangoutPalette.midnight => HangoutColors.light,
    HangoutPalette.aurora => const HangoutColors(
      bgBase: Color(0xFFF2FAF8),
      bgElevated: Color(0xFFFFFFFF),
      bgSurface: Color(0xFFE2F3EF),
      bgSurfaceHighlight: Color(0xFFCDEBE4),
      borderSubtle: Color(0xFFD3E9E4),
      accentPrimary: Color(0xFF0F766E),
      accentSecondary: Color(0xFF0D9488),
      accentSoft: Color(0xFFD5F5EF),
      onAccent: Color(0xFFFFFFFF),
      textPrimary: Color(0xFF0B1F1C),
      textSecondary: Color(0xFF3F5A55),
      textMuted: Color(0xFF5E7873),
      success: Color(0xFF047857),
      warning: Color(0xFFB45309),
      error: Color(0xFFDC2626),
      navBarBg: Color(0xFFFFFFFF),
      live: Color(0xFFD92D3A),
    ),
    HangoutPalette.ember => const HangoutColors(
      bgBase: Color(0xFFFFF7F2),
      bgElevated: Color(0xFFFFFFFF),
      bgSurface: Color(0xFFFBE8DE),
      bgSurfaceHighlight: Color(0xFFF6D7C7),
      borderSubtle: Color(0xFFF0DCD1),
      accentPrimary: Color(0xFFB93C0F),
      accentSecondary: Color(0xFFD9541E),
      accentSoft: Color(0xFFFDE3D6),
      onAccent: Color(0xFFFFFFFF),
      textPrimary: Color(0xFF24120C),
      textSecondary: Color(0xFF5E4237),
      textMuted: Color(0xFF7D6157),
      success: Color(0xFF047857),
      warning: Color(0xFFB45309),
      error: Color(0xFFBE123C),
      navBarBg: Color(0xFFFFFFFF),
      live: Color(0xFFC81E3A),
    ),
    HangoutPalette.monsoon => const HangoutColors(
      bgBase: Color(0xFFF4F7FC),
      bgElevated: Color(0xFFFFFFFF),
      bgSurface: Color(0xFFE5ECF8),
      bgSurfaceHighlight: Color(0xFFD3DFF3),
      borderSubtle: Color(0xFFDAE2F0),
      accentPrimary: Color(0xFF1D4ED8),
      accentSecondary: Color(0xFF2563EB),
      accentSoft: Color(0xFFDDE7FD),
      onAccent: Color(0xFFFFFFFF),
      textPrimary: Color(0xFF0C1424),
      textSecondary: Color(0xFF3C4B66),
      textMuted: Color(0xFF5B6A85),
      success: Color(0xFF047857),
      warning: Color(0xFFB45309),
      error: Color(0xFFDC2626),
      navBarBg: Color(0xFFFFFFFF),
      live: Color(0xFFD92D3A),
    ),
    HangoutPalette.gold => const HangoutColors(
      bgBase: Color(0xFFFBF7EE),
      bgElevated: Color(0xFFFFFFFF),
      bgSurface: Color(0xFFF3EAD5),
      bgSurfaceHighlight: Color(0xFFEADCBB),
      borderSubtle: Color(0xFFEBE0C8),
      accentPrimary: Color(0xFF8A6100),
      accentSecondary: Color(0xFFA87A0C),
      accentSoft: Color(0xFFF6E7BF),
      onAccent: Color(0xFFFFFFFF),
      textPrimary: Color(0xFF1E1709),
      textSecondary: Color(0xFF594B30),
      textMuted: Color(0xFF786A4E),
      success: Color(0xFF047857),
      warning: Color(0xFFB45309),
      error: Color(0xFFDC2626),
      navBarBg: Color(0xFFFFFFFF),
      live: Color(0xFFD92D3A),
    ),
    HangoutPalette.vinyl => const HangoutColors(
      bgBase: Color(0xFFF8F1E7),
      bgElevated: Color(0xFFFFFBF5),
      bgSurface: Color(0xFFEFE2D1),
      bgSurfaceHighlight: Color(0xFFE4D2BC),
      borderSubtle: Color(0xFFE6D8C6),
      accentPrimary: Color(0xFFA9431A),
      accentSecondary: Color(0xFFC2572A),
      accentSoft: Color(0xFFF6DDCD),
      onAccent: Color(0xFFFFFFFF),
      textPrimary: Color(0xFF26180F),
      textSecondary: Color(0xFF5E4A3B),
      textMuted: Color(0xFF7C6857),
      success: Color(0xFF047857),
      warning: Color(0xFFB45309),
      error: Color(0xFFBE123C),
      navBarBg: Color(0xFFFFFBF5),
      live: Color(0xFFC81E3A),
    ),
    HangoutPalette.neon => const HangoutColors(
      bgBase: Color(0xFFFAF5FF),
      bgElevated: Color(0xFFFFFFFF),
      bgSurface: Color(0xFFF0E6FB),
      bgSurfaceHighlight: Color(0xFFE3D3F6),
      borderSubtle: Color(0xFFE8DCF5),
      accentPrimary: Color(0xFFC0127A),
      accentSecondary: Color(0xFF0E7490),
      accentSoft: Color(0xFFFCDDEE),
      onAccent: Color(0xFFFFFFFF),
      textPrimary: Color(0xFF1A1030),
      textSecondary: Color(0xFF4F4470),
      textMuted: Color(0xFF6E638F),
      success: Color(0xFF047857),
      warning: Color(0xFFB45309),
      error: Color(0xFFDC2626),
      navBarBg: Color(0xFFFFFFFF),
      live: Color(0xFFD92D3A),
    ),
  };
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
