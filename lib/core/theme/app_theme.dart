import 'package:flutter/material.dart';

/// App-wide Material 3 design tokens and typography.
abstract final class AppTheme {
  static const Color seedColor = Color(0xFF0F766E);
  static const Color profitColor = Color(0xFF16A34A);
  static const Color lossColor = Color(0xFFDC2626);

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seedColor,
        brightness: Brightness.light,
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seedColor,
        brightness: Brightness.dark,
      ),
    );
  }
}
