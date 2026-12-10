import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Spacing scale following Minimalist Ledger's strict 4px / 8px rhythm.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double section = 24;
  static const double pageMargin = 16;

  /// Bottom system-bar inset for scrollable pushed routes without a bottom nav bar.
  static double screenBottomInset(BuildContext context) =>
      MediaQuery.paddingOf(context).bottom;

  /// Bottom system-bar inset when no software keyboard is covering the nav bar.
  static double sheetNavInset(BuildContext context) {
    if (MediaQuery.viewInsetsOf(context).bottom > 0) return 0;
    return math.max(
      MediaQuery.paddingOf(context).bottom,
      MediaQuery.viewPaddingOf(context).bottom,
    );
  }

  /// Effective bottom inset for modal sheets (clears keyboard or Android nav bar
  /// without double-counting both).
  static double sheetBottomInset(BuildContext context) => math.max(
        MediaQuery.viewInsetsOf(context).bottom,
        math.max(
          MediaQuery.paddingOf(context).bottom,
          MediaQuery.viewPaddingOf(context).bottom,
        ),
      );
}

/// Border radius tokens matching the Stitch Minimalist Ledger specification.
abstract final class AppRadius {
  static const double xs = 4;
  static const double sm = 6;
  static const double regular = 8;
  static const double md = 10;
  static const double lg = 12;
  static const double xl = 16;
  static const double full = 9999;
}

/// Crisp, restrained motion timings from the Minimalist Ledger specification.
abstract final class AppDurations {
  static const Duration stateChange = Duration(milliseconds: 100);
  static const Duration surfaceEnter = Duration(milliseconds: 240);
  static const Duration surfaceExit = Duration(milliseconds: 160);
}

/// Swiss-typographic scale with strict `tabular-nums` precision helpers.
abstract final class AppTypography {
  static const String uiFontFamily = 'Inter';
  static const String monoFontFamily = 'SplineSansMono';

  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle displayLg({Color? color}) => TextStyle(
        fontFamily: uiFontFamily,
        fontSize: 36,
        height: 42 / 36,
        letterSpacing: -0.72,
        fontWeight: FontWeight.w600,
        color: color,
        fontFeatures: tabularFeatures,
      );

  static TextStyle displayLgMobile({Color? color}) => TextStyle(
        fontFamily: uiFontFamily,
        fontSize: 30,
        height: 36 / 30,
        letterSpacing: -0.60,
        fontWeight: FontWeight.w600,
        color: color,
        fontFeatures: tabularFeatures,
      );

  static TextStyle headlineLg({Color? color}) => TextStyle(
        fontFamily: uiFontFamily,
        fontSize: 22,
        height: 28 / 22,
        letterSpacing: -0.44,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle headlineMd({Color? color}) => TextStyle(
        fontFamily: uiFontFamily,
        fontSize: 18,
        height: 24 / 18,
        letterSpacing: -0.36,
        fontWeight: FontWeight.w600,
        color: color,
      );

  static TextStyle titleMd({Color? color, bool tabular = false}) => TextStyle(
        fontFamily: uiFontFamily,
        fontSize: 15,
        height: 20 / 15,
        letterSpacing: -0.15,
        fontWeight: FontWeight.w600,
        color: color,
        fontFeatures: tabular ? tabularFeatures : null,
      );

  static TextStyle bodyMd({
    Color? color,
    FontWeight fontWeight = FontWeight.w400,
    bool tabular = false,
  }) =>
      TextStyle(
        fontFamily: uiFontFamily,
        fontSize: 14,
        height: 20 / 14,
        letterSpacing: 0,
        fontWeight: fontWeight,
        color: color,
        fontFeatures: tabular ? tabularFeatures : null,
      );

  static TextStyle bodySm({
    Color? color,
    FontWeight fontWeight = FontWeight.w400,
    bool tabular = false,
  }) =>
      TextStyle(
        fontFamily: uiFontFamily,
        fontSize: 13,
        height: 18 / 13,
        letterSpacing: 0,
        fontWeight: fontWeight,
        color: color,
        fontFeatures: tabular ? tabularFeatures : null,
      );

  static TextStyle labelLg({Color? color, bool tabular = false}) => TextStyle(
        fontFamily: uiFontFamily,
        fontSize: 13,
        height: 18 / 13,
        letterSpacing: 0,
        fontWeight: FontWeight.w500,
        color: color,
        fontFeatures: tabular ? tabularFeatures : null,
      );

  static TextStyle labelSm({Color? color, bool tabular = false}) => TextStyle(
        fontFamily: uiFontFamily,
        fontSize: 11,
        height: 14 / 11,
        letterSpacing: 0.2,
        fontWeight: FontWeight.w500,
        color: color,
        fontFeatures: tabular ? tabularFeatures : null,
      );

  static TextStyle monoSm({
    Color? color,
    FontWeight fontWeight = FontWeight.w500,
  }) =>
      TextStyle(
        fontFamily: monoFontFamily,
        fontSize: 12,
        height: 16 / 12,
        letterSpacing: 0,
        fontWeight: fontWeight,
        color: color,
        fontFeatures: tabularFeatures,
      );
}
