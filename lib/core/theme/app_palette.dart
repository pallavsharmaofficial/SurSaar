import 'dart:math' as math;

import 'package:flutter/material.dart';

/// WCAG 2.x contrast helpers. The palette tests pin every text pair with these.
class Contrast {
  const Contrast._();

  static double _channel(double c) =>
      c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

  /// Relative luminance of an opaque colour.
  static double luminance(Color c) =>
      0.2126 * _channel(c.r) + 0.7152 * _channel(c.g) + 0.0722 * _channel(c.b);

  /// Contrast ratio between two opaque colours, 1..21.
  static double ratio(Color a, Color b) {
    final la = luminance(a);
    final lb = luminance(b);
    final hi = math.max(la, lb);
    final lo = math.min(la, lb);
    return (hi + 0.05) / (lo + 0.05);
  }
}

/// A named foreground on a named background, with the minimum ratio it must
/// meet. 4.5 is WCAG AA for text; 3.0 is AA for UI boundaries and icons.
class ContrastPair {
  const ContrastPair(this.name, this.foreground, this.background, this.minimum);

  final String name;
  final Color foreground;
  final Color background;
  final double minimum;

  double get ratio => Contrast.ratio(foreground, background);
}

/// The SurSaar palette: rosewood, brass and a tanpura-green for 'running'.
///
/// One class holds the colours of all three looks so a widget can ask for a
/// role (`palette.running`) instead of a hex value. Every text pair is listed
/// in [pairs] and checked by `test/core/palette_contrast_test.dart`.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.name,
    required this.brightness,
    required this.background,
    required this.surface,
    required this.raised,
    required this.text,
    required this.muted,
    required this.outline,
    required this.divider,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.onSecondary,
    required this.accent,
    required this.running,
    required this.onRunning,
    required this.error,
    required this.onError,
    required this.selected,
    required this.onSelected,
  });

  final String name;
  final Brightness brightness;

  /// The page behind everything.
  final Color background;

  /// Cards and sheets.
  final Color surface;

  /// A step above [surface]: dock, chips, inputs.
  final Color raised;

  /// Body text.
  final Color text;

  /// Secondary text. Still AA on every surface.
  final Color muted;

  /// Borders of controls (3:1 against the surfaces).
  final Color outline;

  /// Hairlines that carry no information.
  final Color divider;
  final Color primary;
  final Color onPrimary;
  final Color secondary;
  final Color onSecondary;

  /// Brass. Swara names and the Sa marker.
  final Color accent;

  /// A tool that is sounding right now.
  final Color running;
  final Color onRunning;
  final Color error;
  final Color onError;

  /// Selected nav item and selected chips.
  final Color selected;
  final Color onSelected;

  bool get isDark => brightness == Brightness.dark;

  static const AppPalette light = AppPalette(
    name: 'light',
    brightness: Brightness.light,
    background: Color(0xFFF7F1E6),
    surface: Color(0xFFFFFBF3),
    raised: Color(0xFFEFE5D2),
    text: Color(0xFF241B14),
    muted: Color(0xFF5F5143),
    outline: Color(0xFF8A7757),
    divider: Color(0xFFD9CCB4),
    primary: Color(0xFF9A3412),
    onPrimary: Color(0xFFFFFFFF),
    secondary: Color(0xFF0F5F5A),
    onSecondary: Color(0xFFFFFFFF),
    accent: Color(0xFF8A5A00),
    running: Color(0xFF0B6B3A),
    onRunning: Color(0xFFFFFFFF),
    error: Color(0xFFB42318),
    onError: Color(0xFFFFFFFF),
    selected: Color(0xFFF6D9C6),
    onSelected: Color(0xFF4A1A07),
  );

  static const AppPalette dark = AppPalette(
    name: 'dark',
    brightness: Brightness.dark,
    background: Color(0xFF16110D),
    surface: Color(0xFF211A14),
    raised: Color(0xFF2C231B),
    text: Color(0xFFF5EBDB),
    muted: Color(0xFFC2B29B),
    outline: Color(0xFF8E7E69),
    divider: Color(0xFF3B3026),
    primary: Color(0xFFF0A04B),
    onPrimary: Color(0xFF1E1006),
    secondary: Color(0xFF5FC2B5),
    onSecondary: Color(0xFF06201D),
    accent: Color(0xFFE9C46A),
    running: Color(0xFF6FD08C),
    onRunning: Color(0xFF06210F),
    error: Color(0xFFFF8A7A),
    onError: Color(0xFF2B0A05),
    selected: Color(0xFF4A3320),
    onSelected: Color(0xFFFBE3C8),
  );

  /// Pure black for OLED, amber and cream so a dim room is not lit up. No blue.
  static const AppPalette stage = AppPalette(
    name: 'stage',
    brightness: Brightness.dark,
    background: Color(0xFF000000),
    surface: Color(0xFF0C0A08),
    raised: Color(0xFF1A1511),
    text: Color(0xFFF4E7CF),
    muted: Color(0xFFCDBDA3),
    outline: Color(0xFF9C8B72),
    divider: Color(0xFF2A221B),
    primary: Color(0xFFFFB347),
    onPrimary: Color(0xFF000000),
    secondary: Color(0xFF7FE0D2),
    onSecondary: Color(0xFF000000),
    accent: Color(0xFFFFD479),
    running: Color(0xFF7CE69B),
    onRunning: Color(0xFF000000),
    error: Color(0xFFFF9C8F),
    onError: Color(0xFF000000),
    selected: Color(0xFF3A2608),
    onSelected: Color(0xFFFFE2B0),
  );

  static const List<AppPalette> all = <AppPalette>[light, dark, stage];

  /// The palette of the theme in [context].
  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? dark;

  /// Every foreground/background pair the app actually draws, with the AA
  /// threshold each must clear.
  List<ContrastPair> get pairs => <ContrastPair>[
    ContrastPair('text on background', text, background, 4.5),
    ContrastPair('text on surface', text, surface, 4.5),
    ContrastPair('text on raised', text, raised, 4.5),
    ContrastPair('muted on background', muted, background, 4.5),
    ContrastPair('muted on surface', muted, surface, 4.5),
    ContrastPair('muted on raised', muted, raised, 4.5),
    ContrastPair('onPrimary on primary', onPrimary, primary, 4.5),
    ContrastPair('primary on background', primary, background, 4.5),
    ContrastPair('primary on surface', primary, surface, 4.5),
    ContrastPair('primary on raised', primary, raised, 4.5),
    ContrastPair('onSecondary on secondary', onSecondary, secondary, 4.5),
    ContrastPair('secondary on surface', secondary, surface, 4.5),
    ContrastPair('secondary on raised', secondary, raised, 4.5),
    ContrastPair('accent on surface', accent, surface, 4.5),
    ContrastPair('accent on raised', accent, raised, 4.5),
    ContrastPair('onRunning on running', onRunning, running, 4.5),
    ContrastPair('running on surface', running, surface, 4.5),
    ContrastPair('running on raised', running, raised, 4.5),
    ContrastPair('error on surface', error, surface, 4.5),
    ContrastPair('onError on error', onError, error, 4.5),
    ContrastPair('onSelected on selected', onSelected, selected, 4.5),
    ContrastPair('outline on background', outline, background, 3),
    ContrastPair('outline on surface', outline, surface, 3),
    ContrastPair('outline on raised', outline, raised, 3),
  ];

  @override
  AppPalette copyWith({Color? primary}) => primary == null
      ? this
      : AppPalette(
          name: name,
          brightness: brightness,
          background: background,
          surface: surface,
          raised: raised,
          text: text,
          muted: muted,
          outline: outline,
          divider: divider,
          primary: primary,
          onPrimary: onPrimary,
          secondary: secondary,
          onSecondary: onSecondary,
          accent: accent,
          running: running,
          onRunning: onRunning,
          error: error,
          onError: onError,
          selected: selected,
          onSelected: onSelected,
        );

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) =>
      t < 0.5 || other is! AppPalette ? this : other;
}
