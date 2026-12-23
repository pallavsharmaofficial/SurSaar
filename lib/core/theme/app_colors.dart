import 'package:flutter/material.dart';

/// Legacy constants kept so screens that still hard-code a colour pick up the
/// new warm look. New code should read `AppPalette.of(context)` instead, which
/// follows the light, dark and stage themes.
class AppColors {
  /// Rosewood. 5.2:1 with white text, 3.4:1 against the dark background.
  static const Color primary = Color(0xFFC2410C);
  static const Color secondary = Color(0xFFF2A07B);
  static const Color backgroundDark = Color(0xFF16110D);
  static const Color surfaceLight = Color(0xFFFFFBF3);
  static const Color successGold = Color(0xFFF0B84A);

  static const Color textOnDark = Color(0xFFF5EBDB);
  static const Color textOnLight = Color(0xFF241B14);
}
