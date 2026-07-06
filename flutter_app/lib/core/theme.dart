import 'package:flutter/material.dart';

/// M3 light ThemeData driven by a hue.
ThemeData buildLightTheme(int hue) {
  final seed = HSVColor.fromAHSV(1.0, hue.toDouble(), 0.25, 0.3).toColor();
  final scheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: Brightness.light,
  );
  return ThemeData.light(useMaterial3: true).copyWith(
    colorScheme: scheme,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 1,
    ),
  );
}

/// M3 dark ThemeData driven by a hue.
ThemeData buildDarkTheme(int hue) {
  final seed = HSVColor.fromAHSV(1.0, hue.toDouble(), 0.25, 0.35).toColor();
  final scheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: Brightness.dark,
  );
  return ThemeData.dark(useMaterial3: true).copyWith(
    colorScheme: scheme,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: scheme.surfaceDim,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 1,
    ),
  );
}

ThemeMode resolveThemeMode(String mode) {
  switch (mode) {
    case 'light':
      return ThemeMode.light;
    case 'dark':
      return ThemeMode.dark;
    default:
      return ThemeMode.system;
  }
}