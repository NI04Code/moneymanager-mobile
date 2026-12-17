import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<void> showEncryptedExportDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final dir = await getApplicationDocumentsDirectory();
  final defaultPath = p.join(
    dir.path,
    'moneymanager_backup_${DateTime.now().millisecondsSinceEpoch}.db',
  );
  if (!context.mounted) return;

  final pathCtrl = TextEditingController(text: defaultPath);
  final passCtrl = TextEditingController();

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      title: const Text('Export Encrypted Backup (.db)'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: pathCtrl,
            decoration: const InputDecoration(labelText: 'Destination File Path'),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: passCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Encryption Passphrase (min 6 chars)',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogCtx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final res = await ref
                .read(exportEncryptedBackupUseCaseProvider)
                .execute(
                  destinationPath: pathCtrl.text,
                  passphrase: passCtrl.text,
                );
            if (!dialogCtx.mounted) return;
            res.fold(
              onSuccess: (savedPath) {
                Navigator.pop(dialogCtx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Encrypted backup saved: $savedPath')),
                );
              },
              onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(f.message)),
              ),
            );
          },
          child: const Text('Export'),
        ),
      ],
    ),
  );
}

Future<void> showEncryptedImportDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final pathCtrl = TextEditingController();
  final passCtrl = TextEditingController();

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      title: const Text('Restore Encrypted Backup (.db)'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: pathCtrl,
            decoration: const InputDecoration(labelText: 'Backup File Path'),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: passCtrl,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Passphrase'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogCtx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final res = await ref
                .read(importEncryptedBackupUseCaseProvider)
                .execute(
                  sourcePath: pathCtrl.text,
                  passphrase: passCtrl.text,
                );
            if (!dialogCtx.mounted) return;
            res.fold(
              onSuccess: (_) {
                Navigator.pop(dialogCtx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Backup restored. Restart app to reload database.',
                    ),
                  ),
                );
              },
              onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(f.message)),
              ),
            );
          },
          child: const Text('Restore'),
        ),
      ],
    ),
  );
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
