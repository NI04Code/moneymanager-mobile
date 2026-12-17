import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/config/app_info.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';

/// Full-screen initial loading canvas matching the light/dark launcher icon
/// backdrop, app wordmark, subtle progress indicator, and app version.
class AppLaunchSplash extends StatelessWidget {
  const AppLaunchSplash({super.key});

  static const Color lightBackground = AppColors.splashLightBackground;
  static const Color darkBackground = AppColors.splashDarkBackground;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark ? AppColors.dark : AppColors.light;
    final bg = isDark ? darkBackground : lightBackground;
    final accentColor =
        isDark ? AppColors.splashDarkAccent : palette.primary;
    final trackColor = isDark ? AppColors.splashDarkTrack : palette.outline;
    final iconAsset = isDark
        ? 'assets/images/icon-dark.jpeg'
        : 'assets/images/icon-light.jpeg';

    return Material(
      color: bg,
      child: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    iconAsset,
                    width: 140,
                    height: 140,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    AppInfo.appName,
                    style: AppTypography.headlineLg(color: palette.onSurface),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: 108,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      child: LinearProgressIndicator(
                        minHeight: 2.5,
                        color: accentColor,
                        backgroundColor: trackColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xl),
              child: Text(
                AppInfo.versionLabel,
                style: AppTypography.labelSm(
                  color: palette.onSurfaceMuted,
                  tabular: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
