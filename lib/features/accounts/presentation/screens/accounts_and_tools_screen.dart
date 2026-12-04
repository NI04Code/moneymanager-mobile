import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/presentation/widgets/account_asset_dialogs.dart';
import 'package:moneymanager_mobile/features/backup/presentation/widgets/backup_dialogs.dart';
import 'package:moneymanager_mobile/features/market_sync/presentation/screens/batch_price_update_screen.dart';

class AccountsAndToolsScreen extends ConsumerWidget {
  const AccountsAndToolsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(accountsWithBalancesProvider);
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts & Tools'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_card),
            tooltip: 'Add Account',
            onPressed: () => showCreateAccountDialog(context, ref),
          ),
          IconButton(
            icon: const Icon(Icons.add_chart),
            tooltip: 'Add Asset',
            onPressed: () => showCreateAssetDialog(context, ref),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Accounts', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          accountsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error loading accounts: $e'),
            data: (items) {
              if (items.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No accounts yet. Tap + above to add one.'),
                  ),
                );
              }
              return Column(
                children: items.map((item) {
                  final acc = item.account;
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.account_balance_wallet_outlined),
                      ),
                      title: Text(acc.name),
                      subtitle: Text('${acc.accountType.dbValue} · ${acc.currency}'),
                      trailing: Text(
                        MoneyFormatter.formatMinorUnits(
                          item.cashBalanceMinor,
                          acc.currency,
                        ),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  );
                }).toList(growable: false),
              );
            },
          ),
          const SizedBox(height: 16),
          Text(
            'Market Prices & FX',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.price_change_outlined),
                  title: const Text('Batch Price / NAV Update'),
                  subtitle: const Text('Manual updates for Reksadana & overrides'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const BatchPriceUpdateScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.currency_exchange),
                  title: const Text('Base Reporting Currency'),
                  subtitle: Text('Current: $baseCurrency'),
                  trailing: DropdownButton<String>(
                    value: {'IDR', 'USD', 'SGD', 'EUR'}.contains(baseCurrency)
                        ? baseCurrency
                        : 'IDR',
                    items: const [
                      DropdownMenuItem(value: 'IDR', child: Text('IDR')),
                      DropdownMenuItem(value: 'USD', child: Text('USD')),
                      DropdownMenuItem(value: 'SGD', child: Text('SGD')),
                      DropdownMenuItem(value: 'EUR', child: Text('EUR')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        ref
                            .read(marketCacheRepositoryProvider)
                            .setBaseCurrency(v);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Backup & Export',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_outline),
                  title: const Text('Export Encrypted SQLite (.db)'),
                  onTap: () => showEncryptedExportDialog(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restore),
                  title: const Text('Import Encrypted SQLite (.db)'),
                  onTap: () => showEncryptedImportDialog(context, ref),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.table_view_outlined),
                  title: const Text('Export Double-Entry Ledger (.csv)'),
                  onTap: () => exportLedgerCsvAction(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
