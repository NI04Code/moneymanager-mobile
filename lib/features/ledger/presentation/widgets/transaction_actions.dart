import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/fast_transaction_sheet.dart';

Future<bool> confirmDeleteTransaction(
  BuildContext context,
  WidgetRef ref,
  LedgerTransaction tx,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      title: const Text('Delete Transaction?'),
      content: const Text(
        'Deleting will atomically reverse its cash and portfolio effects.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogCtx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogCtx, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return false;

  final res = await ref.read(deleteTransactionUseCaseProvider).execute(tx.id);
  if (!context.mounted) return res.isSuccess;
  res.fold(
    onSuccess: (_) => ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaction deleted.')),
    ),
    onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(f.message)),
    ),
  );
  return res.isSuccess;
}

Future<LedgerTransaction?> showEditTransactionDialog(
  BuildContext context,
  WidgetRef ref,
  LedgerTransaction tx,
) async {
  if (tx.txType == TransactionType.balanceAdjustment ||
      tx.txType == TransactionType.categoryReallocation) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Delete and re-create to change this system entry.'),
      ),
    );
    return null;
  }

  final isTrade = tx.txType == TransactionType.assetBuy ||
      tx.txType == TransactionType.assetSell ||
      tx.txType == TransactionType.dividend;
  final tradeDetail = isTrade
      ? (await ref
              .read(ledgerRepositoryProvider)
              .getTradeDetailByTransactionId(tx.id))
          .valueOrNull
      : null;
  if (!context.mounted) return null;

  return FastTransactionSheet.showEdit(
    context,
    transaction: tx,
    tradeDetail: tradeDetail,
  );
}
