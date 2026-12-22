import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_segmented_control.dart';
import 'package:moneymanager_mobile/features/backup/domain/entities/cloud_backup_state.dart';
import 'package:moneymanager_mobile/features/backup/domain/usecases/cloud_backup_usecases.dart';
import 'package:moneymanager_mobile/features/backup/presentation/widgets/google_drive_backup_dialogs.dart';

/// Settings panel for WhatsApp-style AES-256 encrypted Google Drive
/// (`appDataFolder`) backup, automatic periodic sync, and cloud restore.
class GoogleDriveBackupCard extends ConsumerStatefulWidget {
  const GoogleDriveBackupCard({super.key});

  @override
  ConsumerState<GoogleDriveBackupCard> createState() =>
      _GoogleDriveBackupCardState();
}

class _GoogleDriveBackupCardState extends ConsumerState<GoogleDriveBackupCard> {
  bool _busy = false;
  String? _busyLabel;
  RemoteBackupMetadata? _remotePreview;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final coordinator = ref.watch(cloudBackupCoordinatorProvider);
    final email = (ref.watch(cloudBackupEmailProvider).valueOrNull ?? '').trim();
    final frequency = ref.watch(cloudBackupFrequencyProvider).valueOrNull ??
        CloudBackupFrequency.off;
    final wifiOnly = ref.watch(cloudBackupWifiOnlyProvider).valueOrNull ?? true;
    final lastSyncIso =
        (ref.watch(cloudBackupLastAtProvider).valueOrNull ?? '').trim();
    final lastSize =
        (ref.watch(cloudBackupLastSizeProvider).valueOrNull ?? '').trim();
    final lastError =
        (ref.watch(cloudBackupLastErrorProvider).valueOrNull ?? '').trim();

    final isConnected = email.isNotEmpty;
    final lastSyncDisplay = _formatSyncTimestamp(lastSyncIso, lastSize);

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                isConnected
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_upload_outlined,
                color: colors.primary,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Google Drive Cloud Backup',
                  style: AppTypography.bodyMd(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const LedgerBadge(label: 'AES-256'),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (!isConnected) ...[
            Text(
              'Back up an AES-256 encrypted copy of your ledger to your private Google Drive app folder. Only the latest backup is kept.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: coordinator == null || _busy ? null : _connectAccount,
              icon: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.login_outlined, size: 18),
              label: Text(_busyLabel ?? 'Connect Google Account'),
            ),
          ] else ...[
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Connected: $email',
                    style: AppTypography.bodySm(color: colors.onSurface),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton(
                  onPressed: coordinator == null || _busy
                      ? null
                      : () => _disconnectAccount(coordinator),
                  child: const Text('Disconnect'),
                ),
              ],
            ),
            Text(
              lastSyncDisplay,
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
            if (_remotePreview != null && lastSyncIso.isEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Existing backup found in Drive (${_formatRemoteSummary(_remotePreview!)}). Tap Restore to recover it.',
                style: AppTypography.bodySm(color: colors.primary),
              ),
            ],
            if (lastError.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: colors.lossContainer,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  lastError,
                  style: AppTypography.bodySm(color: colors.onLossContainer),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Text(
              'Auto-Backup Schedule',
              style: AppTypography.labelLg(color: colors.onSurfaceMuted),
            ),
            const SizedBox(height: AppSpacing.xs),
            LedgerSegmentedControl<CloudBackupFrequency>(
              options: const [
                LedgerSegmentOption(
                  value: CloudBackupFrequency.off,
                  label: 'Off',
                ),
                LedgerSegmentOption(
                  value: CloudBackupFrequency.daily,
                  label: 'Daily',
                ),
                LedgerSegmentOption(
                  value: CloudBackupFrequency.weekly,
                  label: 'Weekly',
                ),
              ],
              selected: frequency,
              onChanged: (next) => ref
                  .read(marketCacheRepositoryProvider)
                  .setSetting(
                    CloudBackupSettingsKeys.frequency,
                    next.storageValue,
                  ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                'Back up over Wi-Fi only',
                style: AppTypography.bodyMd(color: colors.onSurface),
              ),
              value: wifiOnly,
              onChanged: (val) => ref
                  .read(marketCacheRepositoryProvider)
                  .setSetting(
                    CloudBackupSettingsKeys.wifiOnly,
                    val ? 'true' : 'false',
                  ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: coordinator == null || _busy
                        ? null
                        : () => _syncNow(coordinator),
                    icon: _busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync, size: 18),
                    label: Text(_busyLabel ?? 'Sync Now'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: coordinator == null || _busy
                        ? null
                        : () => _startRestore(coordinator),
                    icon: const Icon(Icons.cloud_download_outlined, size: 18),
                    label: const Text('Restore'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: coordinator == null || _busy
                    ? null
                    : () => _openRecoveryKey(coordinator),
                icon: const Icon(Icons.key_outlined, size: 16),
                label: const Text('View AES-256 Recovery Key'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _connectAccount() async {
    final coordinator = ref.read(cloudBackupCoordinatorProvider);
    if (coordinator == null) return;

    setState(() {
      _busy = true;
      _busyLabel = 'Connecting...';
    });
    final res = await coordinator.connectAndEnsureKey();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _busyLabel = null;
    });

    switch (res) {
      case Err(:final failure):
        _showMessage(failure.message);
      case Success(:final value):
        var remote = value.existingRemoteBackup;
        if (remote == null) {
          final remoteRes = await coordinator.inspectLatestRemoteBackup(
            interactiveIfNeeded: false,
          );
          remote = remoteRes.valueOrNull;
        }
        if (mounted) {
          setState(() => _remotePreview = remote);
        }
        if (!mounted) return;

        if (value.requiresRestoreDecision && remote != null) {
          final choice = await showExistingCloudBackupPromptDialog(
            context,
            email: value.account.email,
            remoteSummary: _formatRemoteSummary(remote),
          );
          if (!mounted) return;
          if (choice == true) {
            final restored = await showCloudRestoreDialog(
              context,
              coordinator: coordinator,
              remoteMetadata: remote,
              savedLocalKey: null,
              onReloadDatabase: () => ref.read(databaseReloadHandlerProvider)(),
            );
            if (!mounted) return;
            if (restored) {
              await _finishCloudRestore(
                remote,
                previousEmail: value.account.email,
              );
            }
          } else if (choice == false) {
            final newKey = await coordinator.initializeFreshCloudKey();
            if (!mounted) return;
            await showCloudRecoveryKeyDialog(
              context,
              initialKey: newKey,
              isNewKey: true,
              onRotateKey: coordinator.regenerateRecoveryKey,
            );
          }
        } else if (value.isNewKey && value.recoveryKey != null) {
          await showCloudRecoveryKeyDialog(
            context,
            initialKey: value.recoveryKey!,
            isNewKey: true,
            onRotateKey: coordinator.regenerateRecoveryKey,
          );
        } else {
          _showMessage('Connected ${value.account.email}');
        }
    }
  }

  Future<void> _disconnectAccount(CloudBackupCoordinator coordinator) async {
    setState(() {
      _busy = true;
      _busyLabel = 'Disconnecting...';
    });
    final res = await coordinator.disconnect();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _busyLabel = null;
      _remotePreview = null;
    });
    res.fold(
      onSuccess: (_) => _showMessage('Google Drive backup disconnected.'),
      onFailure: (f) => _showMessage(f.message),
    );
  }

  Future<void> _syncNow(CloudBackupCoordinator coordinator) async {
    setState(() {
      _busy = true;
      _busyLabel = 'Syncing...';
    });
    final res = await coordinator.syncNow(isAutomatic: false);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _busyLabel = null;
    });
    res.fold(
      onSuccess: (syncResult) {
        setState(() => _remotePreview = syncResult.remoteBackup);
        _showMessage('Encrypted backup synced to Google Drive.');
      },
      onFailure: (f) => _showMessage(f.message),
    );
  }

  Future<void> _startRestore(CloudBackupCoordinator coordinator) async {
    final currentEmail =
        (ref.read(cloudBackupEmailProvider).valueOrNull ?? '').trim();
    setState(() {
      _busy = true;
      _busyLabel = 'Checking Drive...';
    });
    final remoteRes = await coordinator.inspectLatestRemoteBackup(
      interactiveIfNeeded: true,
    );
    final savedKey = await coordinator.readStoredRecoveryKey();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _busyLabel = null;
    });

    if (remoteRes case Err(:final failure)) {
      _showMessage(failure.message);
      return;
    }
    final remote = remoteRes.valueOrNull;
    if (remote == null) {
      _showMessage('No encrypted backup was found in this Google Drive account.');
      return;
    }

    final restored = await showCloudRestoreDialog(
      context,
      coordinator: coordinator,
      remoteMetadata: remote,
      savedLocalKey: savedKey,
      onReloadDatabase: () => ref.read(databaseReloadHandlerProvider)(),
    );
    if (!mounted || !restored) return;

    await _finishCloudRestore(remote, previousEmail: currentEmail);
  }

  Future<void> _finishCloudRestore(
    RemoteBackupMetadata remote, {
    required String previousEmail,
  }) async {
    final nextCoordinator = ref.read(cloudBackupCoordinatorProvider);
    await nextCoordinator?.completePostRestoreSetup(
      expectedEmail: previousEmail,
      restoredBackup: remote,
    );
    if (mounted) {
      setState(() => _remotePreview = remote);
      _showMessage('Database restored from Google Drive backup.');
    }
  }

  Future<void> _openRecoveryKey(CloudBackupCoordinator coordinator) async {
    final existing = await coordinator.readStoredRecoveryKey();
    final isNew = existing == null || existing.isEmpty;
    final key = isNew ? await coordinator.regenerateRecoveryKey() : existing;
    if (!mounted) return;
    await showCloudRecoveryKeyDialog(
      context,
      initialKey: key,
      isNewKey: isNew,
      onRotateKey: coordinator.regenerateRecoveryKey,
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _formatSyncTimestamp(String iso, String sizeRaw) {
    if (iso.isEmpty) return 'Last cloud sync: Never';
    final parsed = DateTime.tryParse(iso)?.toLocal();
    if (parsed == null) return 'Last cloud sync: $iso';
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp = '${parsed.year}-${two(parsed.month)}-${two(parsed.day)} '
        '${two(parsed.hour)}:${two(parsed.minute)}';
    final bytes = int.tryParse(sizeRaw);
    final sizeLabel = bytes != null && bytes > 0 ? ' (${(bytes / 1024).ceil()} KB)' : '';
    return 'Last cloud sync: $stamp$sizeLabel';
  }

  String _formatRemoteSummary(RemoteBackupMetadata meta) {
    final local = meta.modifiedTimeUtc.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    final stamp = '${local.year}-${two(local.month)}-${two(local.day)} '
        '${two(local.hour)}:${two(local.minute)}';
    final kb = meta.sizeBytes != null ? ', ${(meta.sizeBytes! / 1024).ceil()} KB' : '';
    return '$stamp$kb';
  }
}
