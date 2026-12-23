import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';

class CaptureStatusCard extends StatelessWidget {
  const CaptureStatusCard({
    super.key,
    required this.supportsAndroidListener,
    required this.checkingPermission,
    required this.scanningNow,
    required this.diagnostics,
    required this.readerEnabled,
    required this.autoPostEnabled,
    required this.onOpenSettings,
    required this.onReconnect,
    required this.onPasteAlert,
    required this.onToggleReader,
    required this.onToggleAutoPost,
  });

  final bool supportsAndroidListener;
  final bool checkingPermission;
  final bool scanningNow;
  final CaptureListenerDiagnostics diagnostics;
  final bool readerEnabled;
  final bool autoPostEnabled;
  final VoidCallback onOpenSettings;
  final VoidCallback onReconnect;
  final VoidCallback onPasteAlert;
  final ValueChanged<bool> onToggleReader;
  final ValueChanged<bool> onToggleAutoPost;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final permOn = diagnostics.permissionEnabled;
    final bound = diagnostics.serviceBound;

    final IconData icon;
    final Color iconColor;
    final String title;
    final String subtitle;

    if (!supportsAndroidListener) {
      icon = Icons.content_paste_go_outlined;
      iconColor = colors.primary;
      title = '1-Tap Paste & Share Capture';
      subtitle =
          'Copy or share any bank/e-wallet alert text and tap Paste Alert below or inside Record to parse and map it.';
    } else if (!readerEnabled) {
      icon = Icons.notifications_off_outlined;
      iconColor = colors.onSurfaceMuted;
      title = 'Notification Reader Disabled';
      subtitle =
          'Background notification reading is paused. Toggle "Read transaction notifications" below to resume, or use Paste Alert.';
    } else if (checkingPermission) {
      icon = Icons.sync_outlined;
      iconColor = colors.onSurfaceMuted;
      title = 'Checking Notification Listener...';
      subtitle = 'Verifying Android Notification Access and live service binding.';
    } else if (!permOn) {
      icon = Icons.notifications_paused_outlined;
      iconColor = colors.warning;
      title = 'Enable Android Notification Access';
      subtitle =
          'Allow Movest in Notification Access settings so background alerts from e-wallets and banks can be captured.';
    } else if (!bound) {
      icon = Icons.link_off_outlined;
      iconColor = colors.warning;
      title = 'Permission On, Listener Disconnected by OS';
      subtitle =
          'Your phone disconnected the background listener when closed/swiped. Enable Autostart & Unrestricted Battery so it stays active.';
    } else {
      icon = Icons.notifications_active_outlined;
      iconColor = colors.gain;
      title = 'Android Notification Listener Connected';
      subtitle =
          'Matched alerts auto-post when both Account & Category match. Unmatched alerts and Top-Ups wait here for review.';
    }

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.titleMd(color: colors.onSurface),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppTypography.bodySm(color: colors.onSurfaceMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              if (supportsAndroidListener && readerEnabled && !permOn)
                FilledButton.icon(
                  onPressed: onOpenSettings,
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: const Text('Grant Access'),
                ),
              if (supportsAndroidListener && readerEnabled && permOn && !bound)
                FilledButton.tonalIcon(
                  onPressed: scanningNow ? null : onReconnect,
                  icon: const Icon(Icons.sync_problem_outlined, size: 18),
                  label: Text(scanningNow ? 'Reconnecting...' : 'Reconnect'),
                ),
              if (supportsAndroidListener && readerEnabled && permOn && !bound)
                OutlinedButton.icon(
                  onPressed: onOpenSettings,
                  icon: const Icon(Icons.settings_outlined, size: 18),
                  label: const Text('Notification Settings'),
                ),
              OutlinedButton.icon(
                onPressed: onPasteAlert,
                icon: const Icon(Icons.content_paste_go_outlined, size: 18),
                label: const Text('Paste Alert'),
              ),
            ],
          ),
          if (supportsAndroidListener) ...[
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Read transaction notifications'),
              subtitle: const Text(
                'Disable to stop reading background alerts completely',
              ),
              value: readerEnabled,
              onChanged: onToggleReader,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Auto-post matched notifications'),
              subtitle: const Text(
                'Top-ups and unmapped items always stay in Inbox',
              ),
              value: autoPostEnabled,
              onChanged: readerEnabled ? onToggleAutoPost : null,
            ),
          ],
        ],
      ),
    );
  }
}
