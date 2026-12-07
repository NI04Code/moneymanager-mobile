import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';

Future<void> showCreateAccountDialog(BuildContext context, WidgetRef ref) async {
  final nameCtrl = TextEditingController();
  final currencyCtrl = TextEditingController(text: 'IDR');
  var type = AccountType.bank;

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

Future<void> showCreateAssetDialog(BuildContext context, WidgetRef ref) async {
  final tickerCtrl = TextEditingController();
  final nameCtrl = TextEditingController();
  final currencyCtrl = TextEditingController(text: 'IDR');
  final priceCtrl = TextEditingController(text: '0');
  var assetClass = AssetClass.stock;
  var priceSource = PriceSource.yahoo;

  await showDialog<void>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Text('New Asset'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: tickerCtrl,
                decoration: const InputDecoration(
                  labelText: 'Ticker (e.g. BBCA.JK, NVDA, BTC)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Asset Name'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<AssetClass>(
                initialValue: assetClass,
                decoration: const InputDecoration(labelText: 'Asset Class'),
                items: AssetClass.values
                    .map(
                      (c) => DropdownMenuItem(value: c, child: Text(c.dbValue)),
                    )
                    .toList(growable: false),
                onChanged: (v) {
                  if (v != null) setState(() => assetClass = v);
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<PriceSource>(
                initialValue: priceSource,
                decoration: const InputDecoration(labelText: 'Price Source'),
                items: PriceSource.values
                    .map(
                      (s) => DropdownMenuItem(value: s, child: Text(s.dbValue)),
                    )
                    .toList(growable: false),
                onChanged: (v) {
                  if (v != null) setState(() => priceSource = v);
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: currencyCtrl,
                decoration: const InputDecoration(labelText: 'Quote Currency'),
                textCapitalization: TextCapitalization.characters,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: priceCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Initial Price'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final price = Decimal.tryParse(priceCtrl.text.trim());
              if (price == null) return;
              final res =
                  await ref.read(investmentRepositoryProvider).createAsset(
                        ticker: tickerCtrl.text,
                        name: nameCtrl.text,
                        assetClass: assetClass,
                        currency: currencyCtrl.text,
                        priceSource: priceSource,
                        initialPrice: price,
                        isManualOverride: priceSource == PriceSource.manual,
                      );
              if (!dialogCtx.mounted) return;
              res.fold(
                onSuccess: (_) => Navigator.pop(dialogCtx),
                onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(f.message)),
                ),
              );
            },
            child: const Text('Add Asset'),
          ),
        ],
      ),
    ),
  );
}
