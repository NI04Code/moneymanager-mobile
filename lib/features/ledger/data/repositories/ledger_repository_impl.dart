import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/ledger/data/datasources/ledger_dao.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/analytics_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/split_template.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';

class LedgerRepositoryImpl implements LedgerRepository {
  LedgerRepositoryImpl(this._dao, this._ids);

  final LedgerDao _dao;
  final IdGenerator _ids;

  @override
  Future<Result<LedgerTransaction, Failure>> recordDeposit(
    RecordDepositCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertDeposit(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> recordWithdrawal(
    RecordWithdrawalCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertWithdrawal(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> recordAccountTransfer(
    RecordAccountTransferCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertAccountTransfer(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> recordCategoryReallocation(
    RecordCategoryReallocationCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertCategoryReallocation(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> recordAssetBuy(
    RecordAssetBuyCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertAssetBuy(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> recordAssetSell(
    RecordAssetSellCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertAssetSell(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> recordDividend(
    RecordDividendCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertDividend(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction?, Failure>> recordBalanceAdjustment(
    RecordBalanceAdjustmentCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertBalanceAdjustment(command, _ids);
      return bundle == null ? null : _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> updateTransaction(
    UpdateTransactionCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.updateTransaction(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<void, Failure>> deleteTransaction(String transactionId) {
    return _guard(() => _dao.deleteTransaction(transactionId));
  }

  @override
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
          Failure>> getTradeDetailByTransactionId(String transactionId) {
    return _guard(() => _dao.getTradeDetailByTransactionId(transactionId));
  }

  @override
  Future<Result<int, Failure>> getAccountCashBalanceMinor(String accountId) {
    return _guard(() => _dao.getAccountCashBalanceMinor(accountId));
  }

  @override
  Future<Result<int, Failure>> getAccountCategoryCashBalanceMinor({
    required String accountId,
    required String categoryId,
  }) {
    return _guard(
      () => _dao.getAccountCategoryCashBalanceMinor(
        accountId: accountId,
        categoryId: categoryId,
      ),
    );
  }

  @override
  Stream<List<LedgerTransaction>> watchRecentTransactions({int limit = 50}) {
    return watchTransactions(limit: limit);
  }

  @override
  Stream<List<LedgerTransaction>> watchTransactions({
    DateTime? from,
    DateTime? to,
    String? accountId,
    String? categoryId,
    Set<TransactionType>? types,
    int? limit,
  }) {
    return _dao
        .watchTransactions(
          from: from,
          to: to,
          accountId: accountId,
          categoryId: categoryId,
          txTypes: types?.map((t) => t.dbValue).toSet(),
          limit: limit,
        )
        .map((bundles) => bundles.map(_mapBundle).toList(growable: false));
  }

  @override
  Stream<AnalyticsSummary> watchAnalyticsSummary({
    DateTime? from,
    required DateTime to,
    required String baseCurrency,
  }) {
    final normalizedBase = baseCurrency.trim().toUpperCase();
    return _dao.watchAnalyticsChanges().asyncMap((_) async {
      final fxRows = await _dao.fetchAllFxRates();
      final fxTable = FxRateTable(
        fxRows
            .map(
              (r) => (
                base: r.baseCurrency,
                quote: r.quoteCurrency,
                rate: r.rate,
              ),
            )
            .toList(growable: false),
      );

      final effectiveFrom = from ?? DateTime.utc(1970, 1, 1);
      final cashTotals = await _dao
          .watchCashFlowTotals(
            from: effectiveFrom,
            to: to,
            baseCurrency: normalizedBase,
          )
          .first;

      final expenseRows = await _dao.fetchRootExpenseSpend(
        from: effectiveFrom,
        to: to,
      );
      final expenseMap = <String, ({String name, int? cap, int spent})>{};
      for (final row in expenseRows) {
        final conv = row.spentMinor == 0
            ? 0
            : fxTable
                .convertMinor(
                  amountMinor: row.spentMinor,
                  fromCurrency: row.currency,
                  toCurrency: normalizedBase,
                )
                .amountMinor;
        int? convertedCap;
        if (row.budgetCap != null) {
          final capConv = fxTable.convertMinor(
            amountMinor: row.budgetCap!,
            fromCurrency: row.budgetCapCurrency,
            toCurrency: normalizedBase,
          );
          if (!capConv.missingRate) {
            convertedCap = capConv.amountMinor;
          }
        }
        final prev = expenseMap[row.rootId];
        expenseMap[row.rootId] = (
          name: row.rootName,
          cap: convertedCap,
          spent: (prev?.spent ?? 0) + conv,
        );
      }

      var totalBudgetCap = 0;
      var totalExpenseSpend = 0;
      for (final entry in expenseMap.values) {
        if (entry.cap != null) totalBudgetCap += entry.cap!;
        totalExpenseSpend += entry.spent;
      }

      final expenseBreakdown = expenseMap.entries
          .map(
            (e) => AllocationBreakdownItem(
              id: e.key,
              name: e.value.name,
              amountMinor: e.value.spent,
              budgetCapMinor: e.value.cap,
              sharePercent: DecimalMath.computeReturnPercent(
                profitLossMinor: e.value.spent,
                costBasisMinor: totalExpenseSpend,
              ),
            ),
          )
          .toList(growable: false)
        ..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

      // Investment positions & allocation
      final positions = await _dao.fetchInvestmentPositionsByRoot();
      final allocByRoot = <String, ({String name, int marketBase})>{};
      var totalMarketBase = 0;
      var totalCostBase = 0;
      var realizedPlBase = 0;
      var dividendsBase = 0;

      for (final pos in positions) {
        totalCostBase += fxTable
            .convertMinor(
              amountMinor: pos.costBasisMinor,
              fromCurrency: pos.positionCurrency,
              toCurrency: normalizedBase,
            )
            .amountMinor;
        realizedPlBase += fxTable
            .convertMinor(
              amountMinor: pos.realizedPlMinor,
              fromCurrency: pos.positionCurrency,
              toCurrency: normalizedBase,
            )
            .amountMinor;
        dividendsBase += fxTable
            .convertMinor(
              amountMinor: pos.dividendsMinor,
              fromCurrency: pos.positionCurrency,
              toCurrency: normalizedBase,
            )
            .amountMinor;

        var posMarketBase = 0;
        if (pos.unitsHeld > Decimal.zero && pos.lastPrice > Decimal.zero) {
          final rate = fxTable.resolveRate(
            fromCurrency: pos.assetCurrency,
            toCurrency: normalizedBase,
          );
          if (rate != null) {
            posMarketBase = DecimalMath.decimalToMinorUnits(
              pos.unitsHeld * pos.lastPrice * rate,
              normalizedBase,
            );
          }
        }
        totalMarketBase += posMarketBase;
        final prev = allocByRoot[pos.rootId];
        allocByRoot[pos.rootId] = (
          name: pos.rootName,
          marketBase: (prev?.marketBase ?? 0) + posMarketBase,
        );
      }

      final cashRows = await _dao.fetchTotalCashByCurrency();
      var totalCashBase = 0;
      for (final row in cashRows) {
        totalCashBase += fxTable
            .convertMinor(
              amountMinor: row.cashMinor,
              fromCurrency: row.currency,
              toCurrency: normalizedBase,
            )
            .amountMinor;
      }

      final totalWealthBase =
          (totalMarketBase + totalCashBase).clamp(0, 1 << 62);
      final assetAllocation = <AllocationBreakdownItem>[
        ...allocByRoot.entries.map(
          (e) => AllocationBreakdownItem(
            id: e.key,
            name: e.value.name,
            amountMinor: e.value.marketBase,
            sharePercent: DecimalMath.computeReturnPercent(
              profitLossMinor: e.value.marketBase,
              costBasisMinor: totalWealthBase,
            ),
          ),
        ),
        if (totalCashBase > 0)
          AllocationBreakdownItem(
            id: '_cash',
            name: 'Buying Power & Cash',
            amountMinor: totalCashBase,
            sharePercent: DecimalMath.computeReturnPercent(
              profitLossMinor: totalCashBase,
              costBasisMinor: totalWealthBase,
            ),
          ),
      ]..sort((a, b) => b.amountMinor.compareTo(a.amountMinor));

      // Monthly Net Worth vs. Deposited Capital series
      final movements = await _dao.fetchLedgerCashMovementsUpTo(to);
      final unrealizedPlBase = totalMarketBase - totalCostBase;
      final series = _buildMonthlySeries(
        movements: movements,
        fxTable: fxTable,
        baseCurrency: normalizedBase,
        from: from,
        to: to,
        currentUnrealizedPlBase: unrealizedPlBase,
      );

      return AnalyticsSummary(
        baseCurrency: normalizedBase,
        totalInflowMinor: cashTotals.inflowMinor,
        totalOutflowMinor: cashTotals.outflowMinor,
        totalBudgetCapMinor: totalBudgetCap,
        expenseBreakdown: expenseBreakdown,
        netWorthSeries: series,
        assetAllocation: assetAllocation,
        unrealizedPlMinor: unrealizedPlBase,
        realizedPlMinor: realizedPlBase,
        totalDividendsMinor: dividendsBase,
      );
    });
  }

  List<NetWorthSeriesPoint> _buildMonthlySeries({
    required List<({int occurredAtMillis, String entryRole, String currency, int amountMinor})>
        movements,
    required FxRateTable fxTable,
    required String baseCurrency,
    required DateTime? from,
    required DateTime to,
    required int currentUnrealizedPlBase,
  }) {
    final endUtc = to.toUtc();
    final endMonth = DateTime.utc(endUtc.year, endUtc.month, 1);
    final DateTime startMonth;
    if (from != null) {
      final f = from.toUtc();
      startMonth = DateTime.utc(f.year, f.month, 1);
    } else if (movements.isNotEmpty) {
      final first = DateTime.fromMillisecondsSinceEpoch(
        movements.first.occurredAtMillis,
        isUtc: true,
      );
      startMonth = DateTime.utc(first.year, first.month, 1);
    } else {
      startMonth = DateTime.utc(endMonth.year, endMonth.month - 5, 1);
    }

    final months = <DateTime>[];
    var cursor = startMonth;
    while (!cursor.isAfter(endMonth)) {
      months.add(cursor);
      cursor = cursor.month == 12
          ? DateTime.utc(cursor.year + 1, 1, 1)
          : DateTime.utc(cursor.year, cursor.month + 1, 1);
    }
    if (months.isEmpty) months.add(endMonth);

    var idx = 0;
    var cumulativeCashBase = 0;
    var cumulativeDepositedBase = 0;
    var cumulativeInvestedCostBase = 0;
    final points = <NetWorthSeriesPoint>[];

    for (var i = 0; i < months.length; i++) {
      final m = months[i];
      final nextMonth = m.month == 12
          ? DateTime.utc(m.year + 1, 1, 1)
          : DateTime.utc(m.year, m.month + 1, 1);
      final cutoffMillis = nextMonth.millisecondsSinceEpoch;

      while (idx < movements.length &&
          movements[idx].occurredAtMillis < cutoffMillis) {
        final mv = movements[idx++];
        final conv = fxTable
            .convertMinor(
              amountMinor: mv.amountMinor.abs(),
              fromCurrency: mv.currency,
              toCurrency: baseCurrency,
            )
            .amountMinor;
        final signedConv = mv.amountMinor < 0 ? -conv : conv;
        cumulativeCashBase += signedConv;

        if (mv.entryRole == 'inflow' || mv.entryRole == 'dividend_yield') {
          cumulativeDepositedBase += conv;
        } else if (mv.entryRole == 'outflow' || mv.entryRole == 'dividend_fee') {
          cumulativeDepositedBase -= conv;
        } else if (mv.entryRole == 'asset_buy_cash' ||
            mv.entryRole == 'asset_buy_fee') {
          cumulativeInvestedCostBase += conv;
        } else if (mv.entryRole == 'asset_sell_proceeds') {
          cumulativeInvestedCostBase -= conv;
        }
      }

      final isLast = i == months.length - 1;
      final netWorthAtMonth = cumulativeCashBase +
          cumulativeInvestedCostBase +
          (isLast ? currentUnrealizedPlBase : 0);

      points.add(
        NetWorthSeriesPoint(
          monthStart: m,
          netWorthMinor: netWorthAtMonth,
          depositedMinor: cumulativeDepositedBase,
        ),
      );
    }

    return points;
  }

  @override
  Stream<CashFlowSummary> watchCashFlowSummary({
    required DateTime from,
    required DateTime to,
    required String baseCurrency,
    String? accountId,
    bool nonInvestmentOnly = false,
  }) {
    final normalizedBase = baseCurrency.trim().toUpperCase();
    return _dao
        .watchCashFlowTotals(
          from: from,
          to: to,
          baseCurrency: normalizedBase,
          accountId: accountId,
          nonInvestmentOnly: nonInvestmentOnly,
        )
        .map(
          (totals) => CashFlowSummary(
            baseCurrency: normalizedBase,
            totalInflowMinor: totals.inflowMinor,
            totalOutflowMinor: totals.outflowMinor,
          ),
        );
  }

  @override
  Stream<DailyCashFlowSummary> watchDailyCashFlowSummary({
    required DateTime monthStart,
    required String baseCurrency,
    String? accountId,
  }) {
    final normalizedBase = baseCurrency.trim().toUpperCase();
    final normalizedMonth = DateTime.utc(monthStart.year, monthStart.month, 1);
    return _dao
        .watchDailyCashFlowPeriod(
          monthStart: normalizedMonth,
          baseCurrency: normalizedBase,
          accountId: accountId,
        )
        .map(
          (totals) => DailyCashFlowSummary(
            baseCurrency: normalizedBase,
            monthStart: normalizedMonth,
            carriedOverMinor: totals.carriedOverMinor,
            monthlyInflowMinor: totals.monthlyInflowMinor,
            monthlyOutflowMinor: totals.monthlyOutflowMinor,
            availableDailyCashMinor: totals.availableDailyCashMinor,
          ),
        );
  }

  @override
  Stream<List<SplitTemplate>> watchSplitTemplates({bool activeOnly = true}) {
    return _dao.watchSplitTemplates(activeOnly: activeOnly).map(
          (list) => list
              .map(
                (pair) => SplitTemplate(
                  id: pair.template.id,
                  name: pair.template.name,
                  defaultAccountId: pair.template.defaultAccountId,
                  isActive: pair.template.isActive,
                  items: pair.items
                      .map(
                        (i) => SplitTemplateItem(
                          id: i.id,
                          templateId: i.templateId,
                          categoryId: i.categoryId,
                          allocationBps: i.allocationBps,
                          sortOrder: i.sortOrder,
                        ),
                      )
                      .toList(growable: false),
                  createdAt: pair.template.createdAt,
                  updatedAt: pair.template.updatedAt,
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<Result<SplitTemplate?, Failure>> getSplitTemplateById(String id) {
    return _guard(() async {
      final pair = await _dao.getSplitTemplateById(id);
      if (pair == null) return null;
      return SplitTemplate(
        id: pair.template.id,
        name: pair.template.name,
        defaultAccountId: pair.template.defaultAccountId,
        isActive: pair.template.isActive,
        items: pair.items
            .map(
              (i) => SplitTemplateItem(
                id: i.id,
                templateId: i.templateId,
                categoryId: i.categoryId,
                allocationBps: i.allocationBps,
                sortOrder: i.sortOrder,
              ),
            )
            .toList(growable: false),
        createdAt: pair.template.createdAt,
        updatedAt: pair.template.updatedAt,
      );
    });
  }

  @override
  Future<Result<SplitTemplate, Failure>> saveSplitTemplate({
    String? id,
    required String name,
    String? defaultAccountId,
    required List<SplitTemplateItemInput> items,
  }) {
    return _guard(() async {
      final trimmedName = name.trim();
      if (trimmedName.isEmpty) {
        throw const LedgerFailureException(
          ValidationFailure('Split template name cannot be empty.'),
        );
      }
      final pair = await _dao.upsertSplitTemplate(
        id: id,
        name: trimmedName,
        defaultAccountId: defaultAccountId,
        items: items
            .map(
              (i) => (
                categoryId: i.categoryId,
                allocationBps: i.allocationBps,
                sortOrder: i.sortOrder,
              ),
            )
            .toList(growable: false),
        ids: _ids,
      );
      return SplitTemplate(
        id: pair.template.id,
        name: pair.template.name,
        defaultAccountId: pair.template.defaultAccountId,
        isActive: pair.template.isActive,
        items: pair.items
            .map(
              (i) => SplitTemplateItem(
                id: i.id,
                templateId: i.templateId,
                categoryId: i.categoryId,
                allocationBps: i.allocationBps,
                sortOrder: i.sortOrder,
              ),
            )
            .toList(growable: false),
        createdAt: pair.template.createdAt,
        updatedAt: pair.template.updatedAt,
      );
    });
  }

  Future<Result<T, Failure>> _guard<T>(Future<T> Function() action) async {
    try {
      final value = await action();
      return Success(value);
    } on LedgerFailureException catch (e) {
      return Err(e.failure);
    } catch (e) {
      return Err(DatabaseFailure('Ledger write failed: $e', cause: e));
    }
  }

  LedgerTransaction _mapBundle(PersistedTransactionBundle bundle) =>
      mapPersistedTransactionBundle(bundle);
}

LedgerTransaction mapPersistedTransactionBundle(
  PersistedTransactionBundle bundle,
) {
  final tx = bundle.transaction;
  return LedgerTransaction(
    id: tx.id,
    txType: TransactionType.fromDb(tx.txType),
    occurredAt: tx.occurredAt,
    description: tx.description,
    note: tx.note,
    baseCurrency: tx.baseCurrency,
    txCurrency: tx.txCurrency,
    fxRateToBase: tx.fxRateToBase,
    externalRef: tx.externalRef,
    createdAt: tx.createdAt,
    entries: bundle.entries
        .map(
          (e) => LedgerEntry(
            id: e.id,
            transactionId: e.transactionId,
            accountId: e.accountId,
            categoryId: e.categoryId,
            entryRole: LedgerEntryRole.fromDb(e.entryRole),
            amountMinor: e.amountMinor,
            currency: e.currency,
            fxRateToBase: e.fxRateToBase,
            memo: e.memo,
            createdAt: e.createdAt,
          ),
        )
        .toList(growable: false),
  );
}
