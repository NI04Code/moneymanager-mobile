import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';

enum BackgroundAccessDialogAction {
  openAutostart,
  openBattery,
  dontAskAgain,
  later,
}

/// Prompts the user to allow Background Autostart and Battery Exemption so
/// swiping Movest from Recents does not disconnect the notification listener.
Future<BackgroundAccessDialogAction?> showCaptureBackgroundAccessDialog(
  BuildContext context, {
  required bool serviceBound,
  required bool ignoringBatteryOptimizations,
}) {
  return showDialog<BackgroundAccessDialogAction>(
    context: context,
    builder: (dialogCtx) {
      final colors = dialogCtx.appColors;
      return AlertDialog(
        title: const Text('Keep Notification Reader Running'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                !serviceBound
                    ? 'Closing or swiping Movest away causes Android / Xiaomi HyperOS to disconnect the background notification listener.'
                    : 'Your phone still applies battery limits that can stop Auto-Capture when Movest is swiped away.',
                style: AppTypography.bodySm(color: colors.onSurface),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'To stay connected in the background:\n'
                '1. Enable Autostart / Background Launch for Movest.\n'
                '2. Set Battery Saver to "No restrictions" (${ignoringBatteryOptimizations ? "Done" : "Recommended"}).',
                style: AppTypography.bodySm(color: colors.onSurfaceMuted),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx)
                .pop(BackgroundAccessDialogAction.dontAskAgain),
            child: const Text("Don't Ask Again"),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(dialogCtx).pop(BackgroundAccessDialogAction.later),
            child: const Text('Later'),
          ),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(dialogCtx)
                .pop(BackgroundAccessDialogAction.openBattery),
            icon: const Icon(Icons.battery_saver_outlined, size: 18),
            label: const Text('Battery Settings'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(dialogCtx)
                .pop(BackgroundAccessDialogAction.openAutostart),
            icon: const Icon(Icons.rocket_launch_outlined, size: 18),
            label: const Text('Allow Autostart'),
          ),
        ],
      );
    },
  );
}
