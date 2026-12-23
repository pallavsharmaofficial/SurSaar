import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/user_settings.dart';
import 'app_palette.dart';

/// Builds the three looks from [AppPalette].
///
/// Sizing rules come from playing with a guitar in your lap: every button is
/// at least 48dp, primary buttons 56dp, and body text starts at 16.
class AppTheme {
  const AppTheme._();

  /// Smallest touch target anywhere in the app.
  static const double minTarget = 48;

  /// Height of primary buttons.
  static const double buttonHeight = 56;

  /// Set to true once every screen reads its colours from the theme. Until
  /// then the light theme exists and is tested but is not offered, because
  /// several older screens still draw white text on a dark surface.
  static const bool lightSelectable = false;

  static ThemeData get light => fromPalette(AppPalette.light);
  static ThemeData get dark => fromPalette(AppPalette.dark);
  static ThemeData get stage => fromPalette(AppPalette.stage);

  static ThemeData forChoice(ThemeChoice choice) {
    switch (choice) {
      case ThemeChoice.light:
        return light;
      case ThemeChoice.dark:
        return dark;
      case ThemeChoice.stage:
        return stage;
    }
  }

  static ThemeData fromPalette(AppPalette p) {
    final scheme = ColorScheme(
      brightness: p.brightness,
      primary: p.primary,
      onPrimary: p.onPrimary,
      primaryContainer: p.selected,
      onPrimaryContainer: p.onSelected,
      secondary: p.secondary,
      onSecondary: p.onSecondary,
      secondaryContainer: p.selected,
      onSecondaryContainer: p.onSelected,
      tertiary: p.accent,
      onTertiary: p.onPrimary,
      error: p.error,
      onError: p.onError,
      surface: p.surface,
      onSurface: p.text,
      onSurfaceVariant: p.muted,
      outline: p.outline,
      outlineVariant: p.divider,
      surfaceContainerLowest: p.background,
      surfaceContainerLow: p.surface,
      surfaceContainer: p.surface,
      surfaceContainerHigh: p.raised,
      surfaceContainerHighest: p.raised,
      inverseSurface: p.text,
      onInverseSurface: p.background,
      inversePrimary: p.primary,
      shadow: Colors.black,
      scrim: Colors.black,
    );

    final base = ThemeData(brightness: p.brightness);
    final textTheme = GoogleFonts.poppinsTextTheme(
      base.textTheme,
    ).apply(bodyColor: p.text, displayColor: p.text);
    // Body copy is 16 and labels 14: nothing is read from a metre away at 12.
    final text = textTheme.copyWith(
      bodyLarge: textTheme.bodyLarge?.copyWith(fontSize: 17, height: 1.45),
      bodyMedium: textTheme.bodyMedium?.copyWith(fontSize: 16, height: 1.45),
      bodySmall: textTheme.bodySmall?.copyWith(
        fontSize: 14,
        height: 1.4,
        color: p.muted,
      ),
      labelLarge: textTheme.labelLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: textTheme.labelMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: p.muted,
      ),
      titleLarge: textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      titleMedium: textTheme.titleMedium?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
      headlineSmall: textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        height: 1.2,
      ),
    );

    final shape12 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    OutlineInputBorder border(Color c, [double w = 1.2]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: w),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.background,
      textTheme: text,
      primaryTextTheme: text,
      extensions: <ThemeExtension<dynamic>>[p],
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      dividerTheme: DividerThemeData(color: p.divider, thickness: 1, space: 1),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.text,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        centerTitle: false,
        elevation: 0,
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: p.text,
        ),
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.divider),
        ),
      ),
      listTileTheme: ListTileThemeData(
        tileColor: p.surface,
        iconColor: p.text,
        textColor: p.text,
        minTileHeight: 56,
        shape: shape12,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.raised,
        selectedColor: p.selected,
        disabledColor: p.raised,
        side: BorderSide(color: p.outline),
        labelStyle: GoogleFonts.poppins(
          color: p.text,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
        secondaryLabelStyle: GoogleFonts.poppins(
          color: p.onSelected,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        checkmarkColor: p.onSelected,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          minimumSize: const Size(minTarget, buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: shape12,
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          minimumSize: const Size(minTarget, buttonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          side: BorderSide(color: p.outline, width: 1.4),
          shape: shape12,
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.primary,
          minimumSize: const Size(minTarget, minTarget),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: p.text,
          minimumSize: const Size(minTarget, minTarget),
          iconSize: 26,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: const Size(minTarget, buttonHeight),
          foregroundColor: p.text,
          backgroundColor: p.raised,
          selectedForegroundColor: p.onSelected,
          selectedBackgroundColor: p.selected,
          side: BorderSide(color: p.outline),
          textStyle: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.primary,
        foregroundColor: p.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: p.selected,
        height: 68,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 26,
            color: s.contains(WidgetState.selected) ? p.onSelected : p.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => GoogleFonts.poppins(
            fontSize: 13,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? p.text : p.muted,
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 8,
        activeTrackColor: p.primary,
        inactiveTrackColor: p.raised,
        thumbColor: p.primary,
        overlayColor: p.primary.withValues(alpha: 0.16),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
        valueIndicatorColor: p.primary,
        valueIndicatorTextStyle: GoogleFonts.poppins(
          color: p.onPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.onPrimary : p.outline,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.primary : p.raised,
        ),
        trackOutlineColor: WidgetStateProperty.all(p.outline),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.raised,
        border: border(p.outline),
        enabledBorder: border(p.outline),
        focusedBorder: border(p.primary, 2.4),
        errorBorder: border(p.error),
        hintStyle: TextStyle(color: p.muted),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: p.outline,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.text,
        contentTextStyle: GoogleFonts.poppins(
          color: p.background,
          fontSize: 15,
        ),
        behavior: SnackBarBehavior.floating,
        shape: shape12,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.primary,
        linearTrackColor: p.raised,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: p.text,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: GoogleFonts.poppins(color: p.background, fontSize: 14),
      ),
    );
  }
}
