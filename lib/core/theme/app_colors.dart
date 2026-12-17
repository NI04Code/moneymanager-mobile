import 'package:flutter/material.dart';

/// Semantic color tokens for the Minimalist Ledger design system.
///
/// Mirrors the Stitch `Minimalist Ledger` light & dark palettes with strict
/// tonal layering and `1px` hairline outlines (zero decorative gradients).
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.surface,
    required this.onSurface,
    required this.surfaceElevated,
    required this.onSurfaceElevated,
    required this.surfaceSunken,
    required this.onSurfaceSunken,
    required this.onSurfaceMuted,
    required this.onSurfaceFaint,
    required this.outline,
    required this.outlineStrong,
    required this.inverseSurface,
    required this.inverseOnSurface,
    required this.gain,
    required this.onGain,
    required this.gainContainer,
    required this.onGainContainer,
    required this.loss,
    required this.onLoss,
    required this.lossContainer,
    required this.onLossContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.scrim,
  });

  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color surface;
  final Color onSurface;
  final Color surfaceElevated;
  final Color onSurfaceElevated;
  final Color surfaceSunken;
  final Color onSurfaceSunken;
  final Color onSurfaceMuted;
  final Color onSurfaceFaint;
  final Color outline;
  final Color outlineStrong;
  final Color inverseSurface;
  final Color inverseOnSurface;
  final Color gain;
  final Color onGain;
  final Color gainContainer;
  final Color onGainContainer;
  final Color loss;
  final Color onLoss;
  final Color lossContainer;
  final Color onLossContainer;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color scrim;

  /// Launch splash colors matched verbatim to the light/dark launcher icon art.
  static const Color splashLightBackground = Color(0xFFF7F8F3);
  static const Color splashDarkBackground = Color(0xFF11141B);
  static const Color splashDarkAccent = Color(0xFF7C94FF);
  static const Color splashDarkTrack = Color(0xFF232836);

  static const AppColors light = AppColors(
    primary: Color(0xFF1E40AF),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDBEAFE),
    onPrimaryContainer: Color(0xFF1E40AF),
    surface: Color(0xFFFAF9F6),
    onSurface: Color(0xFF141518),
    surfaceElevated: Color(0xFFFFFFFF),
    onSurfaceElevated: Color(0xFF141518),
    surfaceSunken: Color(0xFFF2F0EB),
    onSurfaceSunken: Color(0xFF141518),
    onSurfaceMuted: Color(0xFF646873),
    onSurfaceFaint: Color(0xFF9CA0AB),
    outline: Color(0xFFE5E2DC),
    outlineStrong: Color(0xFFD1CDC4),
    inverseSurface: Color(0xFF141518),
    inverseOnSurface: Color(0xFFFAF9F6),
    gain: Color(0xFF15803D),
    onGain: Color(0xFFFFFFFF),
    gainContainer: Color(0xFFDCFCE7),
    onGainContainer: Color(0xFF15803D),
    loss: Color(0xFFB91C1C),
    onLoss: Color(0xFFFFFFFF),
    lossContainer: Color(0xFFFEE2E2),
    onLossContainer: Color(0xFFB91C1C),
    warning: Color(0xFFB45309),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFEF3C7),
    onWarningContainer: Color(0xFF92400E),
    scrim: Color(0x66141518),
  );

  static const AppColors dark = AppColors(
    primary: Color(0xFF92A6FF),
    onPrimary: Color(0xFF001453),
    primaryContainer: Color(0xFF1E3A8A),
    onPrimaryContainer: Color(0xFFDBEAFE),
    surface: Color(0xFF0F1115),
    onSurface: Color(0xFFF3F4F6),
    surfaceElevated: Color(0xFF161920),
    onSurfaceElevated: Color(0xFFF3F4F6),
    surfaceSunken: Color(0xFF1C2029),
    onSurfaceSunken: Color(0xFFF3F4F6),
    onSurfaceMuted: Color(0xFF9CA0AB),
    onSurfaceFaint: Color(0xFF646873),
    outline: Color(0xFF262A34),
    outlineStrong: Color(0xFF363B48),
    inverseSurface: Color(0xFFFAF9F6),
    inverseOnSurface: Color(0xFF141518),
    gain: Color(0xFF22C55E),
    onGain: Color(0xFF052E16),
    gainContainer: Color(0xFF14532D),
    onGainContainer: Color(0xFFDCFCE7),
    loss: Color(0xFFF87171),
    onLoss: Color(0xFF450A0A),
    lossContainer: Color(0xFF7F1D1D),
    onLossContainer: Color(0xFFFEE2E2),
    warning: Color(0xFFF59E0B),
    onWarning: Color(0xFF451A03),
    warningContainer: Color(0xFF78350F),
    onWarningContainer: Color(0xFFFEF3C7),
    scrim: Color(0x99000000),
  );

  @override
  AppColors copyWith({
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? surface,
    Color? onSurface,
    Color? surfaceElevated,
    Color? onSurfaceElevated,
    Color? surfaceSunken,
    Color? onSurfaceSunken,
    Color? onSurfaceMuted,
    Color? onSurfaceFaint,
    Color? outline,
    Color? outlineStrong,
    Color? inverseSurface,
    Color? inverseOnSurface,
    Color? gain,
    Color? onGain,
    Color? gainContainer,
    Color? onGainContainer,
    Color? loss,
    Color? onLoss,
    Color? lossContainer,
    Color? onLossContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? scrim,
  }) {
    return AppColors(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      surface: surface ?? this.surface,
      onSurface: onSurface ?? this.onSurface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      onSurfaceElevated: onSurfaceElevated ?? this.onSurfaceElevated,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      onSurfaceSunken: onSurfaceSunken ?? this.onSurfaceSunken,
      onSurfaceMuted: onSurfaceMuted ?? this.onSurfaceMuted,
      onSurfaceFaint: onSurfaceFaint ?? this.onSurfaceFaint,
      outline: outline ?? this.outline,
      outlineStrong: outlineStrong ?? this.outlineStrong,
      inverseSurface: inverseSurface ?? this.inverseSurface,
      inverseOnSurface: inverseOnSurface ?? this.inverseOnSurface,
      gain: gain ?? this.gain,
      onGain: onGain ?? this.onGain,
      gainContainer: gainContainer ?? this.gainContainer,
      onGainContainer: onGainContainer ?? this.onGainContainer,
      loss: loss ?? this.loss,
      onLoss: onLoss ?? this.onLoss,
      lossContainer: lossContainer ?? this.lossContainer,
      onLossContainer: onLossContainer ?? this.onLossContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryContainer:
          Color.lerp(primaryContainer, other.primaryContainer, t)!,
      onPrimaryContainer:
          Color.lerp(onPrimaryContainer, other.onPrimaryContainer, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      onSurface: Color.lerp(onSurface, other.onSurface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      onSurfaceElevated:
          Color.lerp(onSurfaceElevated, other.onSurfaceElevated, t)!,
      surfaceSunken: Color.lerp(surfaceSunken, other.surfaceSunken, t)!,
      onSurfaceSunken: Color.lerp(onSurfaceSunken, other.onSurfaceSunken, t)!,
      onSurfaceMuted: Color.lerp(onSurfaceMuted, other.onSurfaceMuted, t)!,
      onSurfaceFaint: Color.lerp(onSurfaceFaint, other.onSurfaceFaint, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      outlineStrong: Color.lerp(outlineStrong, other.outlineStrong, t)!,
      inverseSurface: Color.lerp(inverseSurface, other.inverseSurface, t)!,
      inverseOnSurface:
          Color.lerp(inverseOnSurface, other.inverseOnSurface, t)!,
      gain: Color.lerp(gain, other.gain, t)!,
      onGain: Color.lerp(onGain, other.onGain, t)!,
      gainContainer: Color.lerp(gainContainer, other.gainContainer, t)!,
      onGainContainer: Color.lerp(onGainContainer, other.onGainContainer, t)!,
      loss: Color.lerp(loss, other.loss, t)!,
      onLoss: Color.lerp(onLoss, other.onLoss, t)!,
      lossContainer: Color.lerp(lossContainer, other.lossContainer, t)!,
      onLossContainer: Color.lerp(onLossContainer, other.onLossContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get appColors =>
      Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
