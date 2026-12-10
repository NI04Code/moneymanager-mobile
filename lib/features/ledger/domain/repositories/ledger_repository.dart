import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/analytics_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/split_template.dart';

class SplitTemplateItemInput {
  const SplitTemplateItemInput({
    required this.categoryId,
    required this.allocationBps,
    this.sortOrder = 0,
  });

  final String categoryId;
  final int allocationBps;
  final int sortOrder;
}

/// Domain contract for atomic double-entry ledger mutations and split templates.
abstract interface class LedgerRepository {
  Future<Result<LedgerTransaction, Failure>> recordDeposit(
    RecordDepositCommand command,
  );

  Future<Result<LedgerTransaction, Failure>> recordWithdrawal(
    RecordWithdrawalCommand command,
  );

  Future<Result<LedgerTransaction, Failure>> recordAccountTransfer(
    RecordAccountTransferCommand command,
  );

  Future<Result<LedgerTransaction, Failure>> recordCategoryReallocation(
    RecordCategoryReallocationCommand command,
  );

  Future<Result<LedgerTransaction, Failure>> recordAssetBuy(
    RecordAssetBuyCommand command,
  );

  Future<Result<LedgerTransaction, Failure>> recordAssetSell(
    RecordAssetSellCommand command,
  );

  Future<Result<LedgerTransaction, Failure>> recordDividend(
    RecordDividendCommand command,
  );

  Future<Result<LedgerTransaction?, Failure>> recordBalanceAdjustment(
    RecordBalanceAdjustmentCommand command,
  );

  Future<Result<LedgerTransaction, Failure>> updateTransaction(
    UpdateTransactionCommand command,
  );

  Future<Result<void, Failure>> deleteTransaction(String transactionId);

  Future<
      Result<
          ({
            String accountId,
            String categoryId,
            String assetId,
            Decimal units,
            Decimal unitPrice,
            int grossAmountMinor,
            int feeMinor,
          })?,
          Failure>> getTradeDetailByTransactionId(String transactionId);

  Future<Result<int, Failure>> getAccountCashBalanceMinor(String accountId);

  Future<Result<int, Failure>> getAccountCategoryCashBalanceMinor({
    required String accountId,
    required String categoryId,
  });

  Stream<List<LedgerTransaction>> watchRecentTransactions({int limit = 50});

  Stream<List<LedgerTransaction>> watchTransactions({
    DateTime? from,
    DateTime? to,
    String? accountId,
    String? categoryId,
    Set<TransactionType>? types,
    int? limit,
  });

  Stream<CashFlowSummary> watchCashFlowSummary({
    required DateTime from,
    required DateTime to,
    required String baseCurrency,
    String? accountId,
    bool nonInvestmentOnly = false,
  });

  Stream<DailyCashFlowSummary> watchDailyCashFlowSummary({
    required DateTime monthStart,
    required String baseCurrency,
    String? accountId,
  });

  Stream<AnalyticsSummary> watchAnalyticsSummary({
    DateTime? from,
    required DateTime to,
    required String baseCurrency,
  });

  Stream<List<SplitTemplate>> watchSplitTemplates({bool activeOnly = true});

  Future<Result<SplitTemplate?, Failure>> getSplitTemplateById(String id);

  Future<Result<SplitTemplate, Failure>> saveSplitTemplate({
    String? id,
    required String name,
    String? defaultAccountId,
    required List<SplitTemplateItemInput> items,
  });
}
