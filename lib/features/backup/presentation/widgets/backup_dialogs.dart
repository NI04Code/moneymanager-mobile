import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/features/backup/domain/utils/backup_key_generator.dart';
import 'package:moneymanager_mobile/features/backup/presentation/services/backup_file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<void> showEncryptedExportDialog(
  BuildContext context,
  WidgetRef ref, {
  String? initialFileName,
  String Function()? keyGenerator,
  Future<Directory> Function()? tempDirectoryProvider,
  Future<Uint8List> Function(String path)? readTempFileBytes,
  Future<void> Function(String path)? deleteTempFile,
}) async {
  final defaultFileName = initialFileName ??
      'moneymanager_backup_${DateTime.now().millisecondsSinceEpoch}.db';

  final result = await showDialog<({String savedPath, String recoveryKey})>(
    context: context,
    builder: (_) => _EncryptedExportDialog(
      ref: ref,
      defaultFileName: defaultFileName,
      keyGenerator: keyGenerator ?? BackupKeyGenerator.generate,
      tempDirectoryProvider: tempDirectoryProvider ?? getTemporaryDirectory,
      readTempFileBytes:
          readTempFileBytes ?? (path) => File(path).readAsBytes(),
      deleteTempFile: deleteTempFile ?? _deleteIfExists,
    ),
  );

  if (result != null && context.mounted) {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RecoveryKeyDialog(
        savedPath: result.savedPath,
        recoveryKey: result.recoveryKey,
      ),
    );
  }
}

Future<void> _deleteIfExists(String path) async {
  final file = File(path);
  if (await file.exists()) {
    await file.delete();
  }
}

class _EncryptedExportDialog extends StatefulWidget {
  const _EncryptedExportDialog({
    required this.ref,
    required this.defaultFileName,
    required this.keyGenerator,
    required this.tempDirectoryProvider,
    required this.readTempFileBytes,
    required this.deleteTempFile,
  });

  final WidgetRef ref;
  final String defaultFileName;
  final String Function() keyGenerator;
  final Future<Directory> Function() tempDirectoryProvider;
  final Future<Uint8List> Function(String path) readTempFileBytes;
  final Future<void> Function(String path) deleteTempFile;

  @override
  State<_EncryptedExportDialog> createState() => _EncryptedExportDialogState();
}

class _EncryptedExportDialogState extends State<_EncryptedExportDialog> {
  late final TextEditingController _fileNameCtrl;
  bool _busy = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _fileNameCtrl = TextEditingController(text: widget.defaultFileName);
  }

  @override
  void dispose() {
    _fileNameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AlertDialog(
      title: const Text('Export Encrypted Backup (.db)'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _fileNameCtrl,
              enabled: !_busy,
              decoration: const InputDecoration(labelText: 'Backup File Name'),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Choose where to save the file using your file manager. A unique recovery key will be generated automatically—save it to restore later.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _errorMsg!,
                style: AppTypography.bodySm(color: colors.loss),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: _busy ? null : _export,
          icon: const Icon(Icons.folder_open_outlined, size: 18),
          label: Text(_busy ? 'Exporting...' : 'Choose Location'),
        ),
      ],
    );
  }

  String _normalizedFileName() {
    final raw = p.basename(_fileNameCtrl.text.trim());
    if (raw.isEmpty) {
      return 'moneymanager_backup_${DateTime.now().millisecondsSinceEpoch}.db';
    }
    return raw.toLowerCase().endsWith('.db') ? raw : '$raw.db';
  }

  Future<void> _export() async {
    setState(() {
      _busy = true;
      _errorMsg = null;
    });

    final fileName = _normalizedFileName();
    final recoveryKey = widget.keyGenerator();
    String? stagingPath;

    try {
      final tempDir = await widget.tempDirectoryProvider();
      stagingPath = p.join(
        tempDir.path,
        'staging_${DateTime.now().microsecondsSinceEpoch}_$fileName',
      );

      final res = await widget.ref
          .read(exportEncryptedBackupUseCaseProvider)
          .execute(
            destinationPath: stagingPath,
            passphrase: recoveryKey,
          );
      if (!mounted) return;

      final exportedTempPath = res.fold(
        onSuccess: (path) => path,
        onFailure: (f) {
          setState(() {
            _busy = false;
            _errorMsg = f.message;
          });
          return null;
        },
      );
      if (exportedTempPath == null) return;

      final bytes = await widget.readTempFileBytes(exportedTempPath);
      final savedLocation = await widget.ref
          .read(backupFilePickerProvider)
          .saveEncryptedBackup(fileName: fileName, bytes: bytes);
      if (!mounted) return;

      if (savedLocation == null) {
        setState(() => _busy = false);
        return;
      }

      Navigator.pop(
        context,
        (savedPath: savedLocation, recoveryKey: recoveryKey),
      );
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[BackupDialogs] Export error: $e\n$st');
      }
      if (mounted) {
        setState(() {
          _busy = false;
          _errorMsg = 'Could not save the backup file. Please try again.';
        });
      }
    } finally {
      if (stagingPath != null) {
        try {
          await widget.deleteTempFile(stagingPath);
        } catch (_) {}
      }
    }
  }
}

class _RecoveryKeyDialog extends StatefulWidget {
  const _RecoveryKeyDialog({
    required this.savedPath,
    required this.recoveryKey,
  });

  final String savedPath;
  final String recoveryKey;

  @override
  State<_RecoveryKeyDialog> createState() => _RecoveryKeyDialogState();
}

class _RecoveryKeyDialogState extends State<_RecoveryKeyDialog> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AlertDialog(
      title: const Text('Save Backup Recovery Key'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Encrypted backup saved to:',
              style: AppTypography.labelSm(color: colors.onSurfaceMuted),
            ),
            const SizedBox(height: 2),
            SelectableText(
              widget.savedPath,
              style: AppTypography.bodySm(color: colors.onSurface),
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: colors.surfaceSunken,
                borderRadius: BorderRadius.circular(AppRadius.regular),
                border: Border.all(color: colors.outline, width: 1),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Recovery Key',
                    style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  SelectableText(
                    widget.recoveryKey,
                    style: AppTypography.monoSm(color: colors.onSurface)
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: widget.recoveryKey),
                      );
                      if (mounted) {
                        setState(() => _copied = true);
                      }
                    },
                    icon: Icon(
                      _copied ? Icons.check : Icons.copy_outlined,
                      size: 16,
                    ),
                    label: Text(_copied ? 'Copied!' : 'Copy Key'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Save this key somewhere safe. It is not stored anywhere else and is required to restore this backup.',
              style: AppTypography.bodySm(color: colors.warning),
            ),
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

Future<void> showEncryptedImportDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final restored = await showDialog<bool>(
    context: context,
    builder: (_) => _EncryptedImportDialog(ref: ref),
  );
  if (restored == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Backup restored and database reloaded.'),
      ),
    );
  }
}

class _EncryptedImportDialog extends StatefulWidget {
  const _EncryptedImportDialog({required this.ref});

  final WidgetRef ref;

  @override
  State<_EncryptedImportDialog> createState() => _EncryptedImportDialogState();
}

class _EncryptedImportDialogState extends State<_EncryptedImportDialog> {
  final _pathCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  String? _selectedSourcePath;
  bool _busy = false;
  String? _errorMsg;

  @override
  void dispose() {
    _pathCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AlertDialog(
      title: const Text('Restore Encrypted Backup (.db)'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _pathCtrl,
                    enabled: !_busy,
                    onChanged: (_) {
                      if (_selectedSourcePath != null) {
                        setState(() => _selectedSourcePath = null);
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Backup File (.db)',
                      hintText: 'Choose file from device...',
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  tooltip: 'Browse files',
                  onPressed: _busy ? null : _browseBackupFile,
                  icon: const Icon(Icons.folder_open_outlined),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _passCtrl,
              enabled: !_busy,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Recovery Key / Passphrase',
                hintText: 'Paste your saved recovery key',
              ),
            ),
            if (_errorMsg != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _errorMsg!,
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

  Future<void> _browseBackupFile() async {
    try {
      final picked = await widget.ref
          .read(backupFilePickerProvider)
          .pickBackupDatabaseFile();
      if (!mounted || picked == null) return;
      setState(() {
        _selectedSourcePath = picked.path;
        _pathCtrl.text = picked.displayName;
        _errorMsg = null;
      });
    } catch (e, st) {
      if (kDebugMode) {
        debugPrint('[BackupDialogs] File picker error: $e\n$st');
      }
      if (mounted) {
        setState(() {
          _errorMsg = 'Could not open the file manager. Please try again.';
        });
      }
    }
  }

  Future<void> _restore() async {
    setState(() {
      _busy = true;
      _errorMsg = null;
    });
    final sourcePath = _selectedSourcePath ?? _pathCtrl.text;
    final res = await widget.ref
        .read(importEncryptedBackupUseCaseProvider)
        .execute(
          sourcePath: sourcePath,
          passphrase: _passCtrl.text.trim(),
        );
    if (!mounted) return;
    res.fold(
      onSuccess: (_) {
        widget.ref.read(databaseReloadHandlerProvider)();
        Navigator.pop(context, true);
      },
      onFailure: (f) => setState(() {
        _busy = false;
        _errorMsg = f.message;
      }),
    );
  }
}

Future<void> exportLedgerCsvAction(
  BuildContext context,
  WidgetRef ref,
) async {
  final dir = await getApplicationDocumentsDirectory();
  final csvPath = p.join(
    dir.path,
    'moneymanager_ledger_${DateTime.now().millisecondsSinceEpoch}.csv',
  );
  final res = await ref
      .read(exportLedgerCsvUseCaseProvider)
      .execute(destinationPath: csvPath);
  if (!context.mounted) return;
  res.fold(
    onSuccess: (path) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('CSV exported to: $path')),
    ),
    onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(f.message)),
    ),
  );
}

Future<void> exportLedgerJsonAction(
  BuildContext context,
  WidgetRef ref,
) async {
  final dir = await getApplicationDocumentsDirectory();
  final jsonPath = p.join(
    dir.path,
    'moneymanager_ledger_${DateTime.now().millisecondsSinceEpoch}.json',
  );
  final res = await ref
      .read(exportLedgerJsonUseCaseProvider)
      .execute(destinationPath: jsonPath);
  if (!context.mounted) return;
  res.fold(
    onSuccess: (path) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('JSON exported to: $path')),
    ),
    onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(f.message)),
    ),
  );
}
