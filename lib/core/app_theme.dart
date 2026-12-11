import 'package:flutter/material.dart';

class AppColors {
  AppColors._();
  static const Color income = Color(0xFF16A34A);
  static const Color expense = Color(0xFFE11D48);
  static const Color heroStart = Color(0xFF0F766E);
  static const Color heroEnd = Color(0xFF1E40AF);
}

class AppTheme {
  AppTheme._();

  static const Color seed = Color(0xFF0F766E);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final bool dark = brightness == Brightness.dark;
    final ColorScheme scheme =
        ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor:
          dark ? const Color(0xFF0D1311) : const Color(0xFFF3F6F5),
    );
  }
}
