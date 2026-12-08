import 'package:decimal/decimal.dart';

class CategorySplitAllocation {
  const CategorySplitAllocation({
    required this.categoryId,
    required this.amountMinor,
    this.memo,
  });

  final String categoryId;
  final int amountMinor;
  final String? memo;
}

class RecordDepositCommand {
  const RecordDepositCommand({
    required this.accountId,
    this.amountMinor,
    this.splits = const [],
    required this.occurredAt,
    this.description = '',
    this.note,
    this.externalRef,
  });

  final String accountId;

  /// Direct account-level inflow (`category_id IS NULL`) used when [splits] is empty.
  final int? amountMinor;
  final List<CategorySplitAllocation> splits;
  final DateTime occurredAt;
  final String description;
  final String? note;
  final String? externalRef;
}

class RecordWithdrawalCommand {
  const RecordWithdrawalCommand({
    required this.accountId,
    required this.lines,
    required this.occurredAt,
    this.description = '',
    this.note,
    this.externalRef,
  });

  final String accountId;
  final List<CategorySplitAllocation> lines;
  final DateTime occurredAt;
  final String description;
  final String? note;
  final String? externalRef;
}

class RecordAccountTransferCommand {
  const RecordAccountTransferCommand({
    required this.fromAccountId,
    required this.toAccountId,
    this.categoryId,
    this.toCategoryId,
    required this.fromAmountMinor,
    required this.toAmountMinor,
    this.feeMinor = 0,
    required this.occurredAt,
    this.description = '',
    this.note,
  });

  final String fromAccountId;
  final String toAccountId;

  /// Optional source purpose category (null for account-to-account neutral moves).
  final String? categoryId;

  /// Optional destination purpose category when moving with explicit category buckets.
  final String? toCategoryId;

  /// Positive minor units debited from [fromAccountId] (excluding [feeMinor]).
  final int fromAmountMinor;

  /// Positive minor units credited to [toAccountId]. Must equal
  /// [fromAmountMinor] when both accounts share the same currency.
  final int toAmountMinor;

  /// Optional transfer/FX fee deducted from `(fromAccountId, categoryId)`.
  final int feeMinor;
  final DateTime occurredAt;
  final String description;
  final String? note;
}

class RecordCategoryReallocationCommand {
  const RecordCategoryReallocationCommand({
    required this.accountId,
    required this.fromCategoryId,
    required this.toCategoryId,
    required this.amountMinor,
    required this.occurredAt,
    this.description = '',
    this.note,
  });

  final String accountId;
  final String fromCategoryId;
  final String toCategoryId;
  final int amountMinor;
  final DateTime occurredAt;
  final String description;
  final String? note;
}

class RecordAssetBuyCommand {
  const RecordAssetBuyCommand({
    required this.accountId,
    required this.categoryId,
    required this.assetId,
    required this.units,
    required this.unitPrice,
    this.feeMinor = 0,
    required this.occurredAt,
    this.description = '',
    this.note,
  });

  final String accountId;
  final String categoryId;
  final String assetId;
  final Decimal units;
  final Decimal unitPrice;
  final int feeMinor;
  final DateTime occurredAt;
  final String description;
  final String? note;
}

class RecordAssetSellCommand {
  const RecordAssetSellCommand({
    required this.accountId,
    required this.categoryId,
    required this.assetId,
    required this.units,
    required this.unitPrice,
    this.feeMinor = 0,
    required this.occurredAt,
    this.description = '',
    this.note,
  });

  final String accountId;
  final String categoryId;
  final String assetId;
  final Decimal units;
  final Decimal unitPrice;
  final int feeMinor;
  final DateTime occurredAt;
  final String description;
  final String? note;
}

class RecordDividendCommand {
  const RecordDividendCommand({
    required this.accountId,
    required this.categoryId,
    required this.assetId,
    required this.grossAmountMinor,
    this.feeMinor = 0,
    required this.occurredAt,
    this.description = '',
    this.note,
  });

  final String accountId;
  final String categoryId;
  final String assetId;
  final int grossAmountMinor;
  final int feeMinor;
  final DateTime occurredAt;
  final String description;
  final String? note;
}

class RecordBalanceAdjustmentCommand {
  const RecordBalanceAdjustmentCommand({
    required this.accountId,
    this.categoryId,
    required this.actualBalanceMinor,
    required this.occurredAt,
    this.description = '',
    this.note,
  });

  final String accountId;
  final String? categoryId;
  final int actualBalanceMinor;
  final DateTime occurredAt;
  final String description;
  final String? note;
}

/// Atomic edit commands replacing an existing persisted transaction while
/// preserving double-entry balance and Option A holding invariants.
sealed class UpdateTransactionCommand {
  const UpdateTransactionCommand({
    required this.transactionId,
    required this.occurredAt,
    this.description = '',
    this.note,
  });

  final String transactionId;
  final DateTime occurredAt;
  final String description;
  final String? note;
}

final class UpdateDepositCommand extends UpdateTransactionCommand {
  const UpdateDepositCommand({
    required super.transactionId,
    required this.accountId,
    this.amountMinor,
    this.splits = const [],
    required super.occurredAt,
    super.description,
    super.note,
  });

  final String accountId;
  final int? amountMinor;
  final List<CategorySplitAllocation> splits;
}

final class UpdateWithdrawalCommand extends UpdateTransactionCommand {
  const UpdateWithdrawalCommand({
    required super.transactionId,
    required this.accountId,
    required this.lines,
    required super.occurredAt,
    super.description,
    super.note,
  });

  final String accountId;
  final List<CategorySplitAllocation> lines;
}

final class UpdateAccountTransferCommand extends UpdateTransactionCommand {
  const UpdateAccountTransferCommand({
    required super.transactionId,
    required this.fromAccountId,
    required this.toAccountId,
    this.categoryId,
    this.toCategoryId,
    required this.fromAmountMinor,
    required this.toAmountMinor,
    this.feeMinor = 0,
    required super.occurredAt,
    super.description,
    super.note,
  });

  final String fromAccountId;
  final String toAccountId;
  final String? categoryId;
  final String? toCategoryId;
  final int fromAmountMinor;
  final int toAmountMinor;
  final int feeMinor;
}

final class UpdateAssetBuyCommand extends UpdateTransactionCommand {
  const UpdateAssetBuyCommand({
    required super.transactionId,
    required this.accountId,
    required this.categoryId,
    required this.assetId,
    required this.units,
    required this.unitPrice,
    this.feeMinor = 0,
    required super.occurredAt,
    super.description,
    super.note,
  });

  final String accountId;
  final String categoryId;
  final String assetId;
  final Decimal units;
  final Decimal unitPrice;
  final int feeMinor;
}

final class UpdateAssetSellCommand extends UpdateTransactionCommand {
  const UpdateAssetSellCommand({
    required super.transactionId,
    required this.accountId,
    required this.categoryId,
    required this.assetId,
    required this.units,
    required this.unitPrice,
    this.feeMinor = 0,
    required super.occurredAt,
    super.description,
    super.note,
  });

  final String accountId;
  final String categoryId;
  final String assetId;
  final Decimal units;
  final Decimal unitPrice;
  final int feeMinor;
}

final class UpdateDividendCommand extends UpdateTransactionCommand {
  const UpdateDividendCommand({
    required super.transactionId,
    required this.accountId,
    required this.categoryId,
    required this.assetId,
    required this.grossAmountMinor,
    this.feeMinor = 0,
    required super.occurredAt,
    super.description,
    super.note,
  });

  final String accountId;
  final String categoryId;
  final String assetId;
  final int grossAmountMinor;
  final int feeMinor;
}
