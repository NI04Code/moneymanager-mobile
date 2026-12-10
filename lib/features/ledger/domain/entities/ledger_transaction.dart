import 'package:decimal/decimal.dart';

enum TransactionType {
  deposit('deposit'),
  withdrawal('withdrawal'),
  accountTransfer('account_transfer'),
  categoryReallocation('category_reallocation'),
  assetBuy('asset_buy'),
  assetSell('asset_sell'),
  dividend('dividend'),
  balanceAdjustment('balance_adjustment');

  const TransactionType(this.dbValue);
  final String dbValue;

  static TransactionType fromDb(String value) {
    return TransactionType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => throw ArgumentError('Unknown TransactionType: $value'),
    );
  }
}

enum LedgerEntryRole {
  inflow('inflow'),
  outflow('outflow'),
  transferOut('transfer_out'),
  transferIn('transfer_in'),
  reallocationOut('reallocation_out'),
  reallocationIn('reallocation_in'),
  assetBuyCash('asset_buy_cash'),
  assetBuyFee('asset_buy_fee'),
  assetSellProceeds('asset_sell_proceeds'),
  assetSellFee('asset_sell_fee'),
  dividendYield('dividend_yield'),
  dividendFee('dividend_fee'),
  adjustment('adjustment');

  const LedgerEntryRole(this.dbValue);
  final String dbValue;

  static LedgerEntryRole fromDb(String value) {
    return LedgerEntryRole.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => throw ArgumentError('Unknown LedgerEntryRole: $value'),
    );
  }
}

class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.transactionId,
    required this.accountId,
    this.categoryId,
    required this.entryRole,
    required this.amountMinor,
    required this.currency,
    required this.fxRateToBase,
    this.memo,
    required this.createdAt,
  });

  final String id;
  final String transactionId;
  final String accountId;
  final String? categoryId;
  final LedgerEntryRole entryRole;
  final int amountMinor;
  final String currency;
  final Decimal fxRateToBase;
  final String? memo;
  final DateTime createdAt;
}

class LedgerTransaction {
  const LedgerTransaction({
    required this.id,
    required this.txType,
    required this.occurredAt,
    required this.description,
    this.note,
    required this.baseCurrency,
    required this.txCurrency,
    required this.fxRateToBase,
    this.externalRef,
    required this.createdAt,
    required this.entries,
  });

  final String id;
  final TransactionType txType;
  final DateTime occurredAt;
  final String description;
  final String? note;
  final String baseCurrency;
  final String txCurrency;
  final Decimal fxRateToBase;
  final String? externalRef;
  final DateTime createdAt;
  final List<LedgerEntry> entries;

  /// Fee or tax minor units deducted inside this transaction (transfers & trades).
  int get feeMinor {
    switch (txType) {
      case TransactionType.accountTransfer:
        return entries
            .where(
              (e) =>
                  e.entryRole == LedgerEntryRole.outflow && e.amountMinor < 0,
            )
            .fold<int>(0, (sum, e) => sum + e.amountMinor.abs());
      case TransactionType.assetBuy:
      case TransactionType.assetSell:
      case TransactionType.dividend:
        return entries
            .where(
              (e) =>
                  e.entryRole == LedgerEntryRole.assetBuyFee ||
                  e.entryRole == LedgerEntryRole.assetSellFee ||
                  e.entryRole == LedgerEntryRole.dividendFee,
            )
            .fold<int>(0, (sum, e) => sum + e.amountMinor.abs());
      case TransactionType.deposit:
      case TransactionType.withdrawal:
      case TransactionType.categoryReallocation:
      case TransactionType.balanceAdjustment:
        return 0;
    }
  }

  /// Primary display amount in [txCurrency] minor units.
  ///
  /// For transfers, reflects total source cash debited (`transferAmount + fee`).
  int get displayAmountMinor {
    if (txType == TransactionType.accountTransfer) {
      if (entries.isEmpty) return 0;
      final outEntry = entries.firstWhere(
        (e) => e.entryRole == LedgerEntryRole.transferOut,
        orElse: () => entries.first,
      );
      return outEntry.amountMinor.abs() + feeMinor;
    }
    if (txType == TransactionType.categoryReallocation) {
      return entries.isEmpty ? 0 : entries.first.amountMinor.abs();
    }
    return entries.fold<int>(0, (sum, e) => sum + e.amountMinor);
  }
}
