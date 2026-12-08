import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';

/// Ledger row inside a category folder explorer, explicitly identifying entries
/// that roll up from descendant subcategories.
class CategoryLedgerItem {
  const CategoryLedgerItem({
    required this.transactionId,
    required this.txType,
    required this.occurredAt,
    required this.description,
    required this.accountId,
    required this.accountName,
    required this.entry,
    required this.categoryName,
    required this.isDescendant,
  });

  final String transactionId;
  final TransactionType txType;
  final DateTime occurredAt;
  final String description;
  final String accountId;
  final String accountName;
  final LedgerEntry entry;
  final String categoryName;
  final bool isDescendant;
}
