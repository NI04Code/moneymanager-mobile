import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/features/backup/domain/entities/cloud_backup_state.dart';
import 'package:moneymanager_mobile/features/backup/domain/usecases/cloud_backup_usecases.dart';

/// Shows the locally stored AES-256 recovery key used for Google Drive backups,
/// with Copy, Reveal/Mask, and optional key rotation.
Future<void> showCloudRecoveryKeyDialog(
  BuildContext context, {
  required String initialKey,
  required bool isNewKey,
  required Future<String> Function() onRotateKey,
}) async {
  await showDialog<void>(
    context: context,
    barrierDismissible: !isNewKey,
    builder: (_) => _CloudRecoveryKeyDialog(
      initialKey: initialKey,
      isNewKey: isNewKey,
      onRotateKey: onRotateKey,
    ),
  );
}

/// Prompts the user to confirm and decrypt the latest Google Drive backup
/// using the saved or manually entered recovery key.
Future<bool> showCloudRestoreDialog(
  BuildContext context, {
  required CloudBackupCoordinator coordinator,
  required RemoteBackupMetadata? remoteMetadata,
  required String? savedLocalKey,
  required VoidCallback onReloadDatabase,
}) async {
  final restored = await showDialog<bool>(
    context: context,
    builder: (_) => _CloudRestoreDialog(
      coordinator: coordinator,
      remoteMetadata: remoteMetadata,
      savedLocalKey: savedLocalKey,
      onReloadDatabase: onReloadDatabase,
    ),
  );
  return restored ?? false;
}

/// Asks whether to restore an existing Google Drive backup or start fresh with
/// a new local AES-256 key. Returns `true` to restore, `false` to start fresh,
/// or `null` if dismissed.
Future<bool?> showExistingCloudBackupPromptDialog(
  BuildContext context, {
  required String email,
  required String remoteSummary,
}) {
  return showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      final colors = dialogContext.appColors;
      return AlertDialog(
        title: const Text('Existing Cloud Backup Found'),
        content: Text(
          'An encrypted backup ($remoteSummary) already exists on $email.\n\n'
          'Restore it with your 24-character recovery key, or start fresh with a new key?',
          style: AppTypography.bodySm(color: colors.onSurfaceMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Start Fresh (New Key)'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Restore Backup'),
          ),
        ],
      );
    },
  );
}

class _CloudRecoveryKeyDialog extends StatefulWidget {
  const _CloudRecoveryKeyDialog({
    required this.initialKey,
    required this.isNewKey,
    required this.onRotateKey,
  });

  final String initialKey;
  final bool isNewKey;
  final Future<String> Function() onRotateKey;

  @override
  State<_CloudRecoveryKeyDialog> createState() =>
      _CloudRecoveryKeyDialogState();
}

class _CloudRecoveryKeyDialogState extends State<_CloudRecoveryKeyDialog> {
  late String _key = widget.initialKey;
  late bool _obscured = !widget.isNewKey;
  bool _copied = false;
  bool _rotating = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final display = _obscured ? '••••-••••-••••-••••-••••-••••' : _key;

    return AlertDialog(
      title: Text(
        widget.isNewKey ? 'Save Your Cloud Recovery Key' : 'AES-256 Recovery Key',
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Backups uploaded to Google Drive are encrypted with this AES-256 key on your device. Google Drive never sees your key, so save it somewhere safe to restore on a new phone.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.surfaceSunken,
                borderRadius: BorderRadius.circular(AppRadius.regular),
                border: Border.all(color: colors.outline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SelectableText(
                      display,
                      style: AppTypography.monoSm(color: colors.onSurface),
                    ),
                  ),
                  IconButton(
                    tooltip: _obscured ? 'Show key' : 'Hide key',
                    onPressed: () => setState(() => _obscured = !_obscured),
                    icon: Icon(
                      _obscured
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                    ),
                  ),
                ],
              ),
            ),
            if (_copied) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Recovery key copied to clipboard.',
                style: AppTypography.bodySm(color: colors.gain),
              ),
            ],
          ],
        ),
      ),
      actions: [
        if (!widget.isNewKey)
          TextButton(
            onPressed: _rotating ? null : _rotate,
            child: Text(_rotating ? 'Generating...' : 'New Key'),
          ),
        TextButton.icon(
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: _key));
            if (mounted) setState(() => _copied = true);
          },
          icon: const Icon(Icons.copy_outlined, size: 16),
          label: const Text('Copy'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.isNewKey ? 'I Saved It' : 'Done'),
        ),
      ],
    );
  }

  Future<void> _rotate() async {
    setState(() => _rotating = true);
    final next = await widget.onRotateKey();
    if (!mounted) return;
    setState(() {
      _key = next;
      _obscured = false;
      _copied = false;
      _rotating = false;
    });
  }
}

class _CloudRestoreDialog extends StatefulWidget {
  const _CloudRestoreDialog({
    required this.coordinator,
    required this.remoteMetadata,
    required this.savedLocalKey,
    required this.onReloadDatabase,
  });

  final CloudBackupCoordinator coordinator;
  final RemoteBackupMetadata? remoteMetadata;
  final String? savedLocalKey;
  final VoidCallback onReloadDatabase;

  @override
  State<_CloudRestoreDialog> createState() => _CloudRestoreDialogState();
}

class _CloudRestoreDialogState extends State<_CloudRestoreDialog> {
  late final TextEditingController _keyCtrl;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _keyCtrl = TextEditingController(text: widget.savedLocalKey ?? '');
  }

  @override
  void dispose() {
    _keyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final meta = widget.remoteMetadata;
    final hasSavedKey = (widget.savedLocalKey ?? '').trim().isNotEmpty;

    return AlertDialog(
      title: const Text('Restore from Google Drive'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (meta != null) ...[
              Text(
                'Latest cloud snapshot: ${_formatUtcDateTime(meta.modifiedTimeUtc)}${meta.sizeBytes != null ? ' (${(meta.sizeBytes! / 1024).ceil()} KB)' : ''}',
                style: AppTypography.bodySm(color: colors.onSurface),
              ),
              const SizedBox(height: AppSpacing.xs),
            ],
            Text(
              'Restoring replaces all current accounts, categories, and ledger records on this device.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _keyCtrl,
              enabled: !_busy,
              decoration: InputDecoration(
                labelText: 'Recovery Key',
                hintText: 'XXXX-XXXX-XXXX-XXXX-XXXX-XXXX',
                helperText: hasSavedKey
                    ? 'Pre-filled with this device\'s saved key.'
                    : 'Enter the 24-character key from your previous device.',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _error!,
                style: AppTypography.bodySm(color: colors.loss),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _restore,
          child: Text(_busy ? 'Restoring...' : 'Restore'),
        ),
      ],
    );
  }

  Future<void> _restore() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await widget.coordinator.restoreLatestFromCloud(
      recoveryKey: _keyCtrl.text.trim(),
      onDatabaseImported: () async {
        widget.onReloadDatabase();
      },
    );
    if (!mounted) return;
    res.fold(
      onSuccess: (_) => Navigator.pop(context, true),
      onFailure: (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
    );
  }
}

String _formatUtcDateTime(DateTime utc) {
  final local = utc.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${local.year}-${two(local.month)}-${two(local.day)} '
      '${two(local.hour)}:${two(local.minute)}';
}
