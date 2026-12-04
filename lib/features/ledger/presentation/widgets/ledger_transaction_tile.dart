import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';

class LedgerTransactionTile extends StatelessWidget {
  const LedgerTransactionTile({
    super.key,
    required this.transaction,
  });

  final LedgerTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final primaryEntry =
        transaction.entries.isNotEmpty ? transaction.entries.first : null;
    final netMinor = transaction.entries.fold<int>(
      0,
      (acc, e) => acc + e.amountMinor,
    );

    final (icon, label) = _metaForType(transaction.txType);
    final displayMinor =
        transaction.txType == TransactionType.accountTransfer ||
                transaction.txType == TransactionType.categoryReallocation
            ? (primaryEntry?.amountMinor.abs() ?? 0)
            : netMinor;
    final color = netMinor > 0
        ? AppTheme.profitColor
        : (netMinor < 0 ? AppTheme.lossColor : null);

    return ListTile(
      leading: CircleAvatar(child: Icon(icon, size: 20)),
      title: Text(
        transaction.description.isNotEmpty ? transaction.description : label,
      ),
      subtitle: Text(
        '$label · ${transaction.occurredAt.toLocal().toString().substring(0, 16)} · ${transaction.entries.length} legs',
      ),
      trailing: Text(
        MoneyFormatter.formatMinorUnits(
          displayMinor,
          transaction.txCurrency,
          showPlusSign: transaction.txType != TransactionType.accountTransfer &&
              transaction.txType != TransactionType.categoryReallocation,
        ),
        style: TextStyle(fontWeight: FontWeight.w600, color: color),
      ),
    );
  }

  (IconData, String) _metaForType(TransactionType type) {
    return switch (type) {
      TransactionType.deposit => (Icons.south_west, 'Deposit'),
      TransactionType.withdrawal => (Icons.north_east, 'Withdrawal'),
      TransactionType.accountTransfer => (Icons.swap_horiz, 'Account Transfer'),
      TransactionType.categoryReallocation => (
          Icons.drive_file_move_outline,
          'Reallocation',
        ),
      TransactionType.assetBuy => (Icons.add_shopping_cart, 'Asset Buy'),
      TransactionType.assetSell => (Icons.sell_outlined, 'Asset Sell'),
      TransactionType.dividend => (Icons.payments_outlined, 'Dividend'),
      TransactionType.balanceAdjustment => (Icons.tune, 'Reconciliation'),
    };
  }
}
