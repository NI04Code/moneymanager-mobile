import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_transaction_tile.dart';

class TransactionsHistoryScreen extends ConsumerWidget {
  const TransactionsHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txAsync = ref.watch(recentTransactionsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Ledger Activity')),
      body: txAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error loading activity: $err')),
        data: (transactions) {
          if (transactions.isEmpty) {
            return const Center(
              child: Text('No transactions recorded yet. Tap + to add one.'),
            );
          }
          return ListView.separated(
            itemCount: transactions.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) => LedgerTransactionTile(
              transaction: transactions[index],
            ),
          );
        },
      ),
    );
  }
}
