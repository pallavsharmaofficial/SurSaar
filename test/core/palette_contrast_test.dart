import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sursaar/core/theme/app_palette.dart';
import 'package:sursaar/core/theme/app_theme.dart';
import 'package:sursaar/models/user_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  test('contrast maths matches the WCAG reference values', () {
    expect(Contrast.ratio(Colors.black, Colors.white), closeTo(21, 1e-9));
    expect(Contrast.ratio(Colors.white, Colors.white), closeTo(1, 1e-9));
    // #767676 on white is the classic 4.54:1 boundary.
    expect(
      Contrast.ratio(const Color(0xFF767676), Colors.white),
      closeTo(4.54, 0.01),
    );
  });

  for (final palette in AppPalette.all) {
    test('${palette.name}: every text pair clears WCAG AA', () {
      final failures = <String>[];
      final table = StringBuffer('\n${palette.name}\n');
      for (final pair in palette.pairs) {
        table.writeln(
          '  ${pair.name.padRight(28)} ${pair.ratio.toStringAsFixed(2)}:1'
          '  (needs ${pair.minimum})',
        );
        if (pair.ratio < pair.minimum) {
          failures.add('${pair.name} ${pair.ratio.toStringAsFixed(2)}');
        }
      }
      // ignore: avoid_print
      print(table);
      expect(failures, isEmpty);
    });
  }

  test('stage mode clears AAA (7:1) for body text and the primary button', () {
    final s = AppPalette.stage;
    expect(Contrast.ratio(s.text, s.background), greaterThanOrEqualTo(7));
    expect(Contrast.ratio(s.text, s.surface), greaterThanOrEqualTo(7));
    expect(Contrast.ratio(s.muted, s.surface), greaterThanOrEqualTo(7));
    expect(Contrast.ratio(s.onPrimary, s.primary), greaterThanOrEqualTo(7));
    expect(s.background, const Color(0xFF000000));
  });

  test('stage mode carries no blue light: amber, cream and teal only', () {
    // A dim room is lit by the phone. Text stays warm: red channel leads.
    final s = AppPalette.stage;
    for (final c in <Color>[s.text, s.muted, s.primary, s.accent]) {
      expect(c.r, greaterThan(c.b), reason: '$c');
    }
  });

  test('the ColorScheme the widgets read is the palette, pair for pair', () {
    for (final palette in AppPalette.all) {
      final theme = AppTheme.fromPalette(palette);
      final scheme = theme.colorScheme;
      expect(theme.extension<AppPalette>(), same(palette));
      expect(
        Contrast.ratio(scheme.onSurface, scheme.surface),
        greaterThan(4.5),
      );
      expect(
        Contrast.ratio(scheme.onSurfaceVariant, scheme.surface),
        greaterThan(4.5),
      );
      expect(
        Contrast.ratio(scheme.onPrimary, scheme.primary),
        greaterThan(4.5),
      );
      expect(
        Contrast.ratio(scheme.onSecondary, scheme.secondary),
        greaterThan(4.5),
      );
      expect(Contrast.ratio(scheme.onError, scheme.error), greaterThan(4.5));
      expect(
        Contrast.ratio(scheme.onSecondaryContainer, scheme.secondaryContainer),
        greaterThan(4.5),
      );
      expect(
        Contrast.ratio(scheme.onTertiary, scheme.tertiary),
        greaterThan(4.5),
      );
      expect(
        Contrast.ratio(scheme.onInverseSurface, scheme.inverseSurface),
        greaterThan(4.5),
      );
      expect(scheme.brightness, palette.brightness);
    }
  });

  test('buttons and fields are at least 48dp, primary buttons 56dp', () {
    final theme = AppTheme.dark;
    final filled = theme.filledButtonTheme.style!.minimumSize!.resolve(
      <WidgetState>{},
    );
    expect(filled!.height, 56);
    final outlined = theme.outlinedButtonTheme.style!.minimumSize!.resolve(
      <WidgetState>{},
    );
    expect(outlined!.height, 56);
    final text = theme.textButtonTheme.style!.minimumSize!.resolve(
      <WidgetState>{},
    );
    expect(text!.height, greaterThanOrEqualTo(48));
    final icon = theme.iconButtonTheme.style!.minimumSize!.resolve(
      <WidgetState>{},
    );
    expect(icon!.height, greaterThanOrEqualTo(48));
    expect(theme.materialTapTargetSize, MaterialTapTargetSize.padded);
  });

  test('themes map from the saved choice, and light is not offered yet', () {
    expect(
      AppTheme.forChoice(ThemeChoice.stage).extension<AppPalette>()!.name,
      'stage',
    );
    expect(
      AppTheme.forChoice(ThemeChoice.dark).extension<AppPalette>()!.name,
      'dark',
    );
    expect(
      AppTheme.forChoice(ThemeChoice.light).extension<AppPalette>()!.name,
      'light',
    );
    expect(AppTheme.lightSelectable, isFalse);
  });

  test('legacy constants keep white text readable on the primary', () {
    const legacyPrimary = Color(0xFFC2410C);
    expect(Contrast.ratio(Colors.white, legacyPrimary), greaterThan(4.5));
  });
}
