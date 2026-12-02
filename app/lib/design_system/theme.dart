import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

abstract final class HangoutTheme {
  static ThemeData dark([HangoutPalette palette = HangoutPalette.midnight]) =>
      _build(palette.dark, Brightness.dark);
  static ThemeData light([HangoutPalette palette = HangoutPalette.midnight]) =>
      _build(palette.light, Brightness.light);

  static ThemeData _build(HangoutColors c, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.accentPrimary,
      onPrimary: c.onAccent,
      secondary: c.accentSecondary,
      onSecondary: c.onAccent,
      error: c.error,
      onError: Colors.white,
      surface: c.bgElevated,
      onSurface: c.textPrimary,
      outline: c.borderSubtle,
    );

    final baseTextTheme =
        (isDark
                ? Typography.material2021().white
                : Typography.material2021().black)
            .apply(bodyColor: c.textPrimary, displayColor: c.textPrimary);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.bgBase,
      extensions: [c],
      appBarTheme: AppBarTheme(
        backgroundColor: c.bgBase,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        titleTextStyle: baseTextTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.3,
          color: c.textPrimary,
        ),
      ),
      textTheme: baseTextTheme.copyWith(
        headlineMedium: baseTextTheme.headlineMedium?.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          height: 1.2,
        ),
        titleLarge: baseTextTheme.titleLarge?.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        titleMedium: baseTextTheme.titleMedium?.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
        ),
        bodyLarge: baseTextTheme.bodyLarge?.copyWith(fontSize: 15, height: 1.4),
        bodyMedium: baseTextTheme.bodyMedium?.copyWith(
          fontSize: 13.5,
          color: c.textSecondary,
          height: 1.35,
        ),
        labelMedium: baseTextTheme.labelMedium?.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: c.textSecondary,
        ),
      ),
      cardTheme: CardThemeData(
        color: c.bgElevated,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HangoutRadii.md),
          side: BorderSide(color: c.borderSubtle, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: c.borderSubtle,
        thickness: 1,
        space: 1,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.accentPrimary,
        inactiveTrackColor: c.bgSurfaceHighlight,
        thumbColor: c.accentPrimary,
        overlayColor: c.accentPrimary.withValues(alpha: 0.16),
        trackHeight: 4,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.onAccent;
          return c.textSecondary;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.accentPrimary;
          return c.bgSurfaceHighlight;
        }),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.bgElevated,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.bgElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(HangoutRadii.lg),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        // Selected tab: accent icon and label on the soft accent pill, so the
        // active tab reads clearly in every palette and in light mode.
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? c.accentPrimary
                : c.textSecondary,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11.5,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? c.textPrimary
                : c.textSecondary,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
