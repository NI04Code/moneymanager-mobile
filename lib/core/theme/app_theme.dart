import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';

/// App-wide Minimalist Ledger Material 3 theme definitions.
abstract final class AppTheme {
  static const Color seedColor = Color(0xFF1E40AF);
  static const Color profitColor = Color(0xFF15803D);
  static const Color lossColor = Color(0xFFB91C1C);
  static const Color warningColor = Color(0xFFB45309);

  static ThemeData light() => _buildTheme(Brightness.light, AppColors.light);

  static ThemeData dark() => _buildTheme(Brightness.dark, AppColors.dark);

  static ThemeData _buildTheme(Brightness brightness, AppColors colors) {
    final isLight = brightness == Brightness.light;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: colors.primary,
      onPrimary: colors.onPrimary,
      primaryContainer: colors.primaryContainer,
      onPrimaryContainer: colors.onPrimaryContainer,
      secondary: colors.onSurfaceMuted,
      onSecondary: colors.surfaceElevated,
      secondaryContainer: colors.surfaceSunken,
      onSecondaryContainer: colors.onSurface,
      tertiary: colors.gain,
      onTertiary: colors.onGain,
      tertiaryContainer: colors.gainContainer,
      onTertiaryContainer: colors.onGainContainer,
      error: colors.loss,
      onError: colors.onLoss,
      errorContainer: colors.lossContainer,
      onErrorContainer: colors.onLossContainer,
      surface: colors.surface,
      onSurface: colors.onSurface,
      surfaceContainerLowest: colors.surfaceElevated,
      surfaceContainerLow: colors.surface,
      surfaceContainer: colors.surfaceSunken,
      surfaceContainerHigh: colors.surfaceSunken,
      surfaceContainerHighest: colors.surfaceSunken,
      onSurfaceVariant: colors.onSurfaceMuted,
      outline: colors.outline,
      outlineVariant: colors.outlineStrong,
      shadow: Colors.transparent,
      scrim: colors.scrim,
      inverseSurface: colors.inverseSurface,
      onInverseSurface: colors.inverseOnSurface,
      inversePrimary: isLight ? AppColors.dark.primary : AppColors.light.primary,
    );

    final baseTextTheme = TextTheme(
      displayLarge: AppTypography.displayLg(color: colors.onSurface),
      displayMedium: AppTypography.displayLgMobile(color: colors.onSurface),
      headlineLarge: AppTypography.headlineLg(color: colors.onSurface),
      headlineMedium: AppTypography.headlineMd(color: colors.onSurface),
      headlineSmall: AppTypography.headlineMd(color: colors.onSurface),
      titleLarge: AppTypography.headlineMd(color: colors.onSurface),
      titleMedium: AppTypography.titleMd(color: colors.onSurface),
      titleSmall: AppTypography.labelLg(color: colors.onSurface),
      bodyLarge: AppTypography.bodyMd(color: colors.onSurface),
      bodyMedium: AppTypography.bodyMd(color: colors.onSurface),
      bodySmall: AppTypography.bodySm(color: colors.onSurfaceMuted),
      labelLarge: AppTypography.labelLg(color: colors.onSurface),
      labelMedium: AppTypography.labelSm(color: colors.onSurfaceMuted),
      labelSmall: AppTypography.labelSm(color: colors.onSurfaceMuted),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.surface,
      textTheme: baseTextTheme,
      fontFamily: AppTypography.uiFontFamily,
      extensions: [colors],
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppTypography.headlineMd(color: colors.onSurface),
        shape: Border(
          bottom: BorderSide(color: colors.outline, width: 1),
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surfaceElevated,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: colors.outline, width: 1),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.outline,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surfaceElevated,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        labelStyle: AppTypography.bodySm(color: colors.onSurfaceMuted),
        hintStyle: AppTypography.bodySm(color: colors.onSurfaceFaint),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.regular),
          borderSide: BorderSide(color: colors.outline, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.regular),
          borderSide: BorderSide(color: colors.outline, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.regular),
          borderSide: BorderSide(color: colors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.regular),
          borderSide: BorderSide(color: colors.loss, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          elevation: 0,
          minimumSize: const Size(0, 44),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.regular),
          ),
          textStyle: AppTypography.labelLg(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: colors.surfaceElevated,
          foregroundColor: colors.onSurface,
          elevation: 0,
          minimumSize: const Size(0, 40),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          side: BorderSide(color: colors.outline, width: 1),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.regular),
          ),
          textStyle: AppTypography.labelLg(),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          minimumSize: const Size(44, 40),
          textStyle: AppTypography.labelLg(),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: colors.scrim,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
          side: BorderSide(color: colors.outline, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: colors.outline, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.inverseSurface,
        contentTextStyle: AppTypography.bodySm(color: colors.inverseOnSurface),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.regular),
        ),
      ),
    );
  }
}
