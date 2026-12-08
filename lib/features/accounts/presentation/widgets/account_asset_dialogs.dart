import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';

Future<void> showCreateAccountDialog(BuildContext context, WidgetRef ref) async {
  final nameCtrl = TextEditingController();
  final currencyCtrl = TextEditingController(text: 'IDR');
  var type = AccountType.daily;

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('New Account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Account Name'),
              autofocus: true,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<AccountType>(
              initialValue: type,
              decoration: const InputDecoration(labelText: 'Type'),
              items: AccountType.values
                  .map(
                    (t) => DropdownMenuItem(value: t, child: Text(t.dbValue)),
                  )
                  .toList(growable: false),
              onChanged: (v) {
                if (v != null) setState(() => type = v);
              },
            ),
            const SizedBox(height: 10),
            TextField(
              controller: currencyCtrl,
              decoration: const InputDecoration(labelText: 'Currency (e.g. IDR, USD)'),
              textCapitalization: TextCapitalization.characters,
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
                  .read(accountRepositoryProvider)
                  .createAccount(
                    name: nameCtrl.text,
                    accountType: type,
                    currency: currencyCtrl.text,
                  );
              if (!dialogCtx.mounted) return;
              res.fold(
                onSuccess: (_) => Navigator.pop(dialogCtx),
                onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(f.message)),
                ),
              );
            },
            child: const Text('Create'),
          ),
        ],
      ),
    ),
  );
}
