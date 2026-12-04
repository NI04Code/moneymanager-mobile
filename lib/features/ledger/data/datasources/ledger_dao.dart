import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/tables/accounts_table.dart';
import 'package:moneymanager_mobile/core/database/tables/app_settings_table.dart';
import 'package:moneymanager_mobile/core/database/tables/asset_positions_table.dart';
import 'package:moneymanager_mobile/core/database/tables/assets_table.dart';
import 'package:moneymanager_mobile/core/database/tables/categories_table.dart';
import 'package:moneymanager_mobile/core/database/tables/fx_rates_table.dart';
import 'package:moneymanager_mobile/core/database/tables/ledger_entries_table.dart';
import 'package:moneymanager_mobile/core/database/tables/split_templates_table.dart';
import 'package:moneymanager_mobile/core/database/tables/transactions_table.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';

part 'ledger_dao.g.dart';

class LedgerFailureException implements Exception {
  const LedgerFailureException(this.failure);
  final Failure failure;
}

class PersistedTransactionBundle {
  const PersistedTransactionBundle({
    required this.transaction,
    required this.entries,
  });

  final TransactionRow transaction;
  final List<LedgerEntryRow> entries;
}

@DriftAccessor(
  tables: [
    Transactions,
    LedgerEntries,
    Accounts,
    Categories,
    Assets,
    AssetLotsOrPositions,
    AssetTradeRecords,
    FxRates,
    SplitTemplates,
    SplitTemplateItems,
    AppSettings,
  ],
)
class LedgerDao extends DatabaseAccessor<AppDatabase> with _$LedgerDaoMixin {
  LedgerDao(super.attachedDatabase);

  Future<int> getAccountCategoryCashBalanceMinor({
    required String accountId,
    required String categoryId,
  }) async {
    final row = await customSelect(
      '''
      SELECT COALESCE(SUM(amount_minor), 0) AS balance_minor
      FROM ledger_entries
      WHERE account_id = ? AND category_id = ?
      ''',
      variables: [
        Variable.withString(accountId),
        Variable.withString(categoryId),
      ],
    ).getSingle();
    return row.read<int>('balance_minor');
  }

  Stream<({int inflowMinor, int outflowMinor})> watchCashFlowTotals({
    required DateTime from,
    required DateTime to,
    required String baseCurrency,
  }) {
    final normalizedBase = baseCurrency.trim().toUpperCase();
    final fromMillis = from.toUtc().millisecondsSinceEpoch;
    final toMillis = to.toUtc().millisecondsSinceEpoch;

    return customSelect(
      'SELECT 1',
      readsFrom: {transactions, ledgerEntries, fxRates},
    ).watch().asyncMap((_) async {
      final rows = await customSelect(
        '''
        SELECT
          le.entry_role AS entry_role,
          le.currency AS currency,
          COALESCE(SUM(le.amount_minor), 0) AS total_minor
        FROM ledger_entries le
        INNER JOIN transactions t ON t.id = le.transaction_id
        WHERE t.occurred_at >= ? AND t.occurred_at < ?
          AND le.entry_role IN ('inflow', 'dividend_yield', 'outflow', 'dividend_fee')
        GROUP BY le.entry_role, le.currency
        ''',
        variables: [
          Variable.withInt(fromMillis),
          Variable.withInt(toMillis),
        ],
      ).get();

      final fxRows = await select(fxRates).get();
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

      var inflow = 0;
      var outflow = 0;
      for (final r in rows) {
        final role = r.read<String>('entry_role');
        final currency = r.read<String>('currency');
        final totalMinor = r.read<int>('total_minor');
        final conv = fxTable.convertMinor(
          amountMinor: totalMinor.abs(),
          fromCurrency: currency,
          toCurrency: normalizedBase,
        );
        if (role == 'inflow' || role == 'dividend_yield') {
          inflow += conv.amountMinor;
        } else {
          outflow += conv.amountMinor;
        }
      }
      return (inflowMinor: inflow, outflowMinor: outflow);
    });
  }

  Stream<List<PersistedTransactionBundle>> watchRecentTransactions({
    int limit = 50,
  }) {
    return customSelect(
      'SELECT 1',
      readsFrom: {transactions, ledgerEntries},
    ).watch().asyncMap((_) async {
      final txRows = await (select(transactions)
            ..orderBy([
              (t) => OrderingTerm.desc(t.occurredAt),
              (t) => OrderingTerm.desc(t.createdAt),
            ])
            ..limit(limit))
          .get();

      if (txRows.isEmpty) return const [];

      final txIds = txRows.map((t) => t.id).toList(growable: false);
      final entryRows = await (select(ledgerEntries)
            ..where((e) => e.transactionId.isIn(txIds))
            ..orderBy([(e) => OrderingTerm.asc(e.createdAt)]))
          .get();

      final entriesByTx = <String, List<LedgerEntryRow>>{};
      for (final e in entryRows) {
        (entriesByTx[e.transactionId] ??= []).add(e);
      }

      return txRows
          .map(
            (tx) => PersistedTransactionBundle(
              transaction: tx,
              entries: entriesByTx[tx.id] ?? const [],
            ),
          )
          .toList(growable: false);
    });
  }

  Future<PersistedTransactionBundle> insertDeposit(
    RecordDepositCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      if (command.splits.isEmpty) {
        throw const LedgerFailureException(
          ValidationFailure('Deposit requires at least one category split.'),
        );
      }

      final account = await _requireAccount(command.accountId);
      for (final split in command.splits) {
        if (split.amountMinor <= 0) {
          throw const LedgerFailureException(
            ValidationFailure('Deposit split amounts must be > 0.'),
          );
        }
        await _requireCategory(split.categoryId);
      }

      final now = DateTime.now().toUtc();
      final baseCurrency = await _getBaseCurrency();
      final fxRateToBase = await _resolveRateOrOne(
        fromCurrency: account.currency,
        toCurrency: baseCurrency,
      );

      final txId = ids.nextId();
      final txRow = TransactionsCompanion.insert(
        id: txId,
        txType: 'deposit',
        occurredAt: command.occurredAt.toUtc(),
        description: Value(command.description),
        note: Value(command.note),
        baseCurrency: baseCurrency,
        txCurrency: account.currency,
        fxRateToBase: fxRateToBase,
        externalRef: Value(command.externalRef),
        createdAt: now,
      );
      await into(transactions).insert(txRow);

      final expectedTotal =
          command.splits.fold<int>(0, (acc, s) => acc + s.amountMinor);
      var writtenTotal = 0;

      for (final split in command.splits) {
        await into(ledgerEntries).insert(
          LedgerEntriesCompanion.insert(
            id: ids.nextId(),
            transactionId: txId,
            accountId: account.id,
            categoryId: split.categoryId,
            entryRole: 'inflow',
            amountMinor: split.amountMinor,
            currency: account.currency,
            fxRateToBase: fxRateToBase,
            memo: Value(split.memo),
            createdAt: now,
          ),
        );
        writtenTotal += split.amountMinor;
      }

      if (writtenTotal != expectedTotal || writtenTotal <= 0) {
        throw const LedgerFailureException(
          LedgerImbalanceFailure('Deposit splits failed balance verification.'),
        );
      }

      return _loadBundle(txId);
    });
  }

  Future<PersistedTransactionBundle> insertWithdrawal(
    RecordWithdrawalCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      if (command.lines.isEmpty) {
        throw const LedgerFailureException(
          ValidationFailure('Withdrawal requires at least one category line.'),
        );
      }

      final account = await _requireAccount(command.accountId);
      for (final line in command.lines) {
        if (line.amountMinor <= 0) {
          throw const LedgerFailureException(
            ValidationFailure('Withdrawal line amounts must be > 0.'),
          );
        }
        await _requireCategory(line.categoryId);
      }

      final now = DateTime.now().toUtc();
      final baseCurrency = await _getBaseCurrency();
      final fxRateToBase = await _resolveRateOrOne(
        fromCurrency: account.currency,
        toCurrency: baseCurrency,
      );

      final txId = ids.nextId();
      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: txId,
          txType: 'withdrawal',
          occurredAt: command.occurredAt.toUtc(),
          description: Value(command.description),
          note: Value(command.note),
          baseCurrency: baseCurrency,
          txCurrency: account.currency,
          fxRateToBase: fxRateToBase,
          externalRef: Value(command.externalRef),
          createdAt: now,
        ),
      );

      for (final line in command.lines) {
        await into(ledgerEntries).insert(
          LedgerEntriesCompanion.insert(
            id: ids.nextId(),
            transactionId: txId,
            accountId: account.id,
            categoryId: line.categoryId,
            entryRole: 'outflow',
            amountMinor: -line.amountMinor,
            currency: account.currency,
            fxRateToBase: fxRateToBase,
            memo: Value(line.memo),
            createdAt: now,
          ),
        );
      }

      return _loadBundle(txId);
    });
  }

  Future<PersistedTransactionBundle> insertAccountTransfer(
    RecordAccountTransferCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      if (command.fromAccountId == command.toAccountId) {
        throw const LedgerFailureException(
          ValidationFailure('Source and destination accounts must differ.'),
        );
      }
      if (command.fromAmountMinor <= 0 || command.toAmountMinor <= 0) {
        throw const LedgerFailureException(
          ValidationFailure('Transfer amounts must be > 0.'),
        );
      }
      if (command.feeMinor < 0) {
        throw const LedgerFailureException(
          ValidationFailure('Transfer fee cannot be negative.'),
        );
      }

      final fromAccount = await _requireAccount(command.fromAccountId);
      final toAccount = await _requireAccount(command.toAccountId);
      await _requireCategory(command.categoryId);

      final sameCurrency =
          fromAccount.currency.toUpperCase() == toAccount.currency.toUpperCase();
      if (sameCurrency && command.fromAmountMinor != command.toAmountMinor) {
        throw const LedgerFailureException(
          LedgerImbalanceFailure(
            'Same-currency account transfer must be strictly zero-sum.',
          ),
        );
      }

      final now = DateTime.now().toUtc();
      final baseCurrency = await _getBaseCurrency();
      final fromRateToBase = await _resolveRateOrOne(
        fromCurrency: fromAccount.currency,
        toCurrency: baseCurrency,
      );
      final toRateToBase = await _resolveRateOrOne(
        fromCurrency: toAccount.currency,
        toCurrency: baseCurrency,
      );

      final txId = ids.nextId();
      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: txId,
          txType: 'account_transfer',
          occurredAt: command.occurredAt.toUtc(),
          description: Value(command.description),
          note: Value(command.note),
          baseCurrency: baseCurrency,
          txCurrency: fromAccount.currency,
          fxRateToBase: fromRateToBase,
          createdAt: now,
        ),
      );

      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: fromAccount.id,
          categoryId: command.categoryId,
          entryRole: 'transfer_out',
          amountMinor: -command.fromAmountMinor,
          currency: fromAccount.currency,
          fxRateToBase: fromRateToBase,
          createdAt: now,
        ),
      );

      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: toAccount.id,
          categoryId: command.categoryId,
          entryRole: 'transfer_in',
          amountMinor: command.toAmountMinor,
          currency: toAccount.currency,
          fxRateToBase: toRateToBase,
          createdAt: now,
        ),
      );

      if (command.feeMinor > 0) {
        await into(ledgerEntries).insert(
          LedgerEntriesCompanion.insert(
            id: ids.nextId(),
            transactionId: txId,
            accountId: fromAccount.id,
            categoryId: command.categoryId,
            entryRole: 'outflow',
            amountMinor: -command.feeMinor,
            currency: fromAccount.currency,
            fxRateToBase: fromRateToBase,
            memo: const Value('Transfer fee'),
            createdAt: now,
          ),
        );
      }

      return _loadBundle(txId);
    });
  }

  Future<PersistedTransactionBundle> insertCategoryReallocation(
    RecordCategoryReallocationCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      if (command.fromCategoryId == command.toCategoryId) {
        throw const LedgerFailureException(
          ValidationFailure('Source and destination categories must differ.'),
        );
      }
      if (command.amountMinor <= 0) {
        throw const LedgerFailureException(
          ValidationFailure('Reallocation amount must be > 0.'),
        );
      }

      final account = await _requireAccount(command.accountId);
      await _requireCategory(command.fromCategoryId);
      await _requireCategory(command.toCategoryId);

      final now = DateTime.now().toUtc();
      final baseCurrency = await _getBaseCurrency();
      final fxRateToBase = await _resolveRateOrOne(
        fromCurrency: account.currency,
        toCurrency: baseCurrency,
      );

      final txId = ids.nextId();
      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: txId,
          txType: 'category_reallocation',
          occurredAt: command.occurredAt.toUtc(),
          description: Value(command.description),
          note: Value(command.note),
          baseCurrency: baseCurrency,
          txCurrency: account.currency,
          fxRateToBase: fxRateToBase,
          createdAt: now,
        ),
      );

      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: account.id,
          categoryId: command.fromCategoryId,
          entryRole: 'reallocation_out',
          amountMinor: -command.amountMinor,
          currency: account.currency,
          fxRateToBase: fxRateToBase,
          createdAt: now,
        ),
      );

      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: account.id,
          categoryId: command.toCategoryId,
          entryRole: 'reallocation_in',
          amountMinor: command.amountMinor,
          currency: account.currency,
          fxRateToBase: fxRateToBase,
          createdAt: now,
        ),
      );

      return _loadBundle(txId);
    });
  }

  Future<PersistedTransactionBundle> insertAssetBuy(
    RecordAssetBuyCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      if (command.units <= Decimal.zero || command.unitPrice <= Decimal.zero) {
        throw const LedgerFailureException(
          ValidationFailure('Buy units and unit price must be > 0.'),
        );
      }
      if (command.feeMinor < 0) {
        throw const LedgerFailureException(
          ValidationFailure('Trading fee cannot be negative.'),
        );
      }

      final account = await _requireAccount(command.accountId);
      await _requireCategory(command.categoryId);
      final asset = await _requireAsset(command.assetId);

      final grossMinor = await _computeTradeGrossInAccountCurrency(
        units: command.units,
        unitPrice: command.unitPrice,
        assetCurrency: asset.currency,
        accountCurrency: account.currency,
      );
      if (grossMinor <= 0) {
        throw const LedgerFailureException(
          ValidationFailure('Computed gross buy amount must be > 0 minor units.'),
        );
      }

      final totalCostMinor = grossMinor + command.feeMinor;
      final now = DateTime.now().toUtc();
      final baseCurrency = await _getBaseCurrency();
      final fxRateToBase = await _resolveRateOrOne(
        fromCurrency: account.currency,
        toCurrency: baseCurrency,
      );

      final txId = ids.nextId();
      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: txId,
          txType: 'asset_buy',
          occurredAt: command.occurredAt.toUtc(),
          description: Value(command.description),
          note: Value(command.note),
          baseCurrency: baseCurrency,
          txCurrency: account.currency,
          fxRateToBase: fxRateToBase,
          createdAt: now,
        ),
      );

      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: account.id,
          categoryId: command.categoryId,
          entryRole: 'asset_buy_cash',
          amountMinor: -grossMinor,
          currency: account.currency,
          fxRateToBase: fxRateToBase,
          createdAt: now,
        ),
      );

      if (command.feeMinor > 0) {
        await into(ledgerEntries).insert(
          LedgerEntriesCompanion.insert(
            id: ids.nextId(),
            transactionId: txId,
            accountId: account.id,
            categoryId: command.categoryId,
            entryRole: 'asset_buy_fee',
            amountMinor: -command.feeMinor,
            currency: account.currency,
            fxRateToBase: fxRateToBase,
            memo: const Value('Buy trading fee'),
            createdAt: now,
          ),
        );
      }

      final existingPos = await _getPosition(
        accountId: account.id,
        categoryId: command.categoryId,
        assetId: asset.id,
      );

      final String positionId;
      if (existingPos == null) {
        positionId = ids.nextId();
        await into(assetLotsOrPositions).insert(
          AssetLotsOrPositionsCompanion.insert(
            id: positionId,
            accountId: account.id,
            categoryId: command.categoryId,
            assetId: asset.id,
            unitsHeld: Value(command.units),
            totalCostBasisMinor: Value(totalCostMinor),
            currency: account.currency,
            updatedAt: now,
          ),
        );
      } else {
        positionId = existingPos.id;
        await (update(assetLotsOrPositions)
              ..where((t) => t.id.equals(positionId)))
            .write(
          AssetLotsOrPositionsCompanion(
            unitsHeld: Value(existingPos.unitsHeld + command.units),
            totalCostBasisMinor:
                Value(existingPos.totalCostBasisMinor + totalCostMinor),
            updatedAt: Value(now),
          ),
        );
      }

      await into(assetTradeRecords).insert(
        AssetTradeRecordsCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          positionId: positionId,
          accountId: account.id,
          categoryId: command.categoryId,
          assetId: asset.id,
          tradeType: 'buy',
          units: command.units,
          unitPrice: command.unitPrice,
          grossAmountMinor: grossMinor,
          feeMinor: Value(command.feeMinor),
          netCashImpactMinor: -totalCostMinor,
          costBasisDeltaMinor: totalCostMinor,
          realizedPlMinor: const Value(0),
          executedAt: command.occurredAt.toUtc(),
        ),
      );

      return _loadBundle(txId);
    });
  }

  Future<PersistedTransactionBundle> insertAssetSell(
    RecordAssetSellCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      if (command.units <= Decimal.zero || command.unitPrice < Decimal.zero) {
        throw const LedgerFailureException(
          ValidationFailure('Sell units must be > 0 and price >= 0.'),
        );
      }
      if (command.feeMinor < 0) {
        throw const LedgerFailureException(
          ValidationFailure('Trading fee cannot be negative.'),
        );
      }

      final account = await _requireAccount(command.accountId);
      await _requireCategory(command.categoryId);
      final asset = await _requireAsset(command.assetId);

      final position = await _getPosition(
        accountId: account.id,
        categoryId: command.categoryId,
        assetId: asset.id,
      );
      if (position == null || position.unitsHeld < command.units) {
        final held = position?.unitsHeld ?? Decimal.zero;
        throw LedgerFailureException(
          InsufficientHoldingsFailure(
            'Cannot sell ${command.units} units of ${asset.ticker}; held $held.',
          ),
        );
      }

      final grossMinor = await _computeTradeGrossInAccountCurrency(
        units: command.units,
        unitPrice: command.unitPrice,
        assetCurrency: asset.currency,
        accountCurrency: account.currency,
      );
      if (grossMinor == 0 && command.feeMinor == 0) {
        throw const LedgerFailureException(
          ValidationFailure(
            'Sell transaction must have non-zero gross proceeds or fee.',
          ),
        );
      }

      final soldCostBasisMinor =
          DecimalMath.computeWeightedAverageSoldCostBasisMinor(
        totalCostBasisMinor: position.totalCostBasisMinor,
        unitsHeld: position.unitsHeld,
        unitsSold: command.units,
      );

      final netProceedsMinor = grossMinor - command.feeMinor;
      final realizedPlMinor = netProceedsMinor - soldCostBasisMinor;
      final remainingUnits = position.unitsHeld - command.units;
      final remainingCostBasis =
          position.totalCostBasisMinor - soldCostBasisMinor;

      if (remainingUnits < Decimal.zero || remainingCostBasis < 0) {
        throw const LedgerFailureException(
          LedgerImbalanceFailure('Sell caused negative units or cost basis.'),
        );
      }

      final now = DateTime.now().toUtc();
      final baseCurrency = await _getBaseCurrency();
      final fxRateToBase = await _resolveRateOrOne(
        fromCurrency: account.currency,
        toCurrency: baseCurrency,
      );

      final txId = ids.nextId();
      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: txId,
          txType: 'asset_sell',
          occurredAt: command.occurredAt.toUtc(),
          description: Value(command.description),
          note: Value(command.note),
          baseCurrency: baseCurrency,
          txCurrency: account.currency,
          fxRateToBase: fxRateToBase,
          createdAt: now,
        ),
      );

      if (grossMinor > 0) {
        await into(ledgerEntries).insert(
          LedgerEntriesCompanion.insert(
            id: ids.nextId(),
            transactionId: txId,
            accountId: account.id,
            categoryId: command.categoryId,
            entryRole: 'asset_sell_proceeds',
            amountMinor: grossMinor,
            currency: account.currency,
            fxRateToBase: fxRateToBase,
            createdAt: now,
          ),
        );
      }

      if (command.feeMinor > 0) {
        await into(ledgerEntries).insert(
          LedgerEntriesCompanion.insert(
            id: ids.nextId(),
            transactionId: txId,
            accountId: account.id,
            categoryId: command.categoryId,
            entryRole: 'asset_sell_fee',
            amountMinor: -command.feeMinor,
            currency: account.currency,
            fxRateToBase: fxRateToBase,
            memo: const Value('Sell trading fee'),
            createdAt: now,
          ),
        );
      }

      await (update(assetLotsOrPositions)
            ..where((t) => t.id.equals(position.id)))
          .write(
        AssetLotsOrPositionsCompanion(
          unitsHeld: Value(remainingUnits),
          totalCostBasisMinor: Value(remainingCostBasis),
          realizedPlMinor: Value(position.realizedPlMinor + realizedPlMinor),
          updatedAt: Value(now),
        ),
      );

      await into(assetTradeRecords).insert(
        AssetTradeRecordsCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          positionId: position.id,
          accountId: account.id,
          categoryId: command.categoryId,
          assetId: asset.id,
          tradeType: 'sell',
          units: command.units,
          unitPrice: command.unitPrice,
          grossAmountMinor: grossMinor,
          feeMinor: Value(command.feeMinor),
          netCashImpactMinor: netProceedsMinor,
          costBasisDeltaMinor: -soldCostBasisMinor,
          realizedPlMinor: Value(realizedPlMinor),
          executedAt: command.occurredAt.toUtc(),
        ),
      );

      return _loadBundle(txId);
    });
  }

  Future<PersistedTransactionBundle> insertDividend(
    RecordDividendCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      if (command.grossAmountMinor <= 0) {
        throw const LedgerFailureException(
          ValidationFailure('Dividend gross amount must be > 0.'),
        );
      }
      if (command.feeMinor < 0 ||
          command.feeMinor >= command.grossAmountMinor) {
        throw const LedgerFailureException(
          ValidationFailure('Dividend fee must be in [0, grossAmountMinor).'),
        );
      }

      final account = await _requireAccount(command.accountId);
      await _requireCategory(command.categoryId);
      final asset = await _requireAsset(command.assetId);

      final netDividendMinor = command.grossAmountMinor - command.feeMinor;
      final now = DateTime.now().toUtc();
      final baseCurrency = await _getBaseCurrency();
      final fxRateToBase = await _resolveRateOrOne(
        fromCurrency: account.currency,
        toCurrency: baseCurrency,
      );

      final txId = ids.nextId();
      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: txId,
          txType: 'dividend',
          occurredAt: command.occurredAt.toUtc(),
          description: Value(command.description),
          note: Value(command.note),
          baseCurrency: baseCurrency,
          txCurrency: account.currency,
          fxRateToBase: fxRateToBase,
          createdAt: now,
        ),
      );

      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: account.id,
          categoryId: command.categoryId,
          entryRole: 'dividend_yield',
          amountMinor: command.grossAmountMinor,
          currency: account.currency,
          fxRateToBase: fxRateToBase,
          createdAt: now,
        ),
      );

      if (command.feeMinor > 0) {
        await into(ledgerEntries).insert(
          LedgerEntriesCompanion.insert(
            id: ids.nextId(),
            transactionId: txId,
            accountId: account.id,
            categoryId: command.categoryId,
            entryRole: 'dividend_fee',
            amountMinor: -command.feeMinor,
            currency: account.currency,
            fxRateToBase: fxRateToBase,
            memo: const Value('Dividend tax/fee'),
            createdAt: now,
          ),
        );
      }

      final existingPos = await _getPosition(
        accountId: account.id,
        categoryId: command.categoryId,
        assetId: asset.id,
      );

      final String positionId;
      if (existingPos == null) {
        positionId = ids.nextId();
        await into(assetLotsOrPositions).insert(
          AssetLotsOrPositionsCompanion.insert(
            id: positionId,
            accountId: account.id,
            categoryId: command.categoryId,
            assetId: asset.id,
            totalDividendsMinor: Value(netDividendMinor),
            currency: account.currency,
            updatedAt: now,
          ),
        );
      } else {
        positionId = existingPos.id;
        await (update(assetLotsOrPositions)
              ..where((t) => t.id.equals(positionId)))
            .write(
          AssetLotsOrPositionsCompanion(
            totalDividendsMinor:
                Value(existingPos.totalDividendsMinor + netDividendMinor),
            updatedAt: Value(now),
          ),
        );
      }

      await into(assetTradeRecords).insert(
        AssetTradeRecordsCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          positionId: positionId,
          accountId: account.id,
          categoryId: command.categoryId,
          assetId: asset.id,
          tradeType: 'dividend',
          units: Decimal.zero,
          unitPrice: Decimal.zero,
          grossAmountMinor: command.grossAmountMinor,
          feeMinor: Value(command.feeMinor),
          netCashImpactMinor: netDividendMinor,
          costBasisDeltaMinor: 0,
          realizedPlMinor: const Value(0),
          executedAt: command.occurredAt.toUtc(),
        ),
      );

      return _loadBundle(txId);
    });
  }

  Future<PersistedTransactionBundle?> insertBalanceAdjustment(
    RecordBalanceAdjustmentCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      final account = await _requireAccount(command.accountId);
      await _requireCategory(command.categoryId);

      final currentBalance = await getAccountCategoryCashBalanceMinor(
        accountId: account.id,
        categoryId: command.categoryId,
      );
      final delta = command.actualBalanceMinor - currentBalance;
      if (delta == 0) {
        return null;
      }

      final now = DateTime.now().toUtc();
      final baseCurrency = await _getBaseCurrency();
      final fxRateToBase = await _resolveRateOrOne(
        fromCurrency: account.currency,
        toCurrency: baseCurrency,
      );

      final txId = ids.nextId();
      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: txId,
          txType: 'balance_adjustment',
          occurredAt: command.occurredAt.toUtc(),
          description: Value(command.description),
          note: Value(command.note),
          baseCurrency: baseCurrency,
          txCurrency: account.currency,
          fxRateToBase: fxRateToBase,
          createdAt: now,
        ),
      );

      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: account.id,
          categoryId: command.categoryId,
          entryRole: 'adjustment',
          amountMinor: delta,
          currency: account.currency,
          fxRateToBase: fxRateToBase,
          createdAt: now,
        ),
      );

      return _loadBundle(txId);
    });
  }

  // ---- Split Templates ----

  Stream<List<({SplitTemplateRow template, List<SplitTemplateItemRow> items})>>
      watchSplitTemplates({bool activeOnly = true}) {
    return customSelect(
      'SELECT 1',
      readsFrom: {splitTemplates, splitTemplateItems},
    ).watch().asyncMap((_) async {
      final query = select(splitTemplates)
        ..orderBy([(t) => OrderingTerm.asc(t.name)]);
      if (activeOnly) {
        query.where((t) => t.isActive.equals(true));
      }
      final templates = await query.get();
      if (templates.isEmpty) return const [];

      final idsList = templates.map((t) => t.id).toList(growable: false);
      final itemRows = await (select(splitTemplateItems)
            ..where((t) => t.templateId.isIn(idsList))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();

      final itemsByTemplate = <String, List<SplitTemplateItemRow>>{};
      for (final item in itemRows) {
        (itemsByTemplate[item.templateId] ??= []).add(item);
      }

      return templates
          .map(
            (t) => (
              template: t,
              items: itemsByTemplate[t.id] ?? const <SplitTemplateItemRow>[],
            ),
          )
          .toList(growable: false);
    });
  }

  Future<({SplitTemplateRow template, List<SplitTemplateItemRow> items})?>
      getSplitTemplateById(String id) async {
    final template = await (select(splitTemplates)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    if (template == null) return null;

    final items = await (select(splitTemplateItems)
          ..where((t) => t.templateId.equals(id))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
    return (template: template, items: items);
  }

  Future<({SplitTemplateRow template, List<SplitTemplateItemRow> items})>
      upsertSplitTemplate({
    String? id,
    required String name,
    String? defaultAccountId,
    required List<({String categoryId, int allocationBps, int sortOrder})> items,
    required IdGenerator ids,
  }) {
    return transaction(() async {
      if (items.isEmpty) {
        throw const LedgerFailureException(
          ValidationFailure('Split template must contain at least one item.'),
        );
      }
      final sumBps = items.fold<int>(0, (acc, i) => acc + i.allocationBps);
      if (sumBps != 10000) {
        throw LedgerFailureException(
          ValidationFailure(
            'Split template allocations must sum to 10000 bps (got $sumBps).',
          ),
        );
      }
      if (defaultAccountId != null) {
        await _requireAccount(defaultAccountId);
      }
      for (final item in items) {
        await _requireCategory(item.categoryId);
      }

      final now = DateTime.now().toUtc();
      final templateId = id ?? ids.nextId();
      final existing = await (select(splitTemplates)
            ..where((t) => t.id.equals(templateId)))
          .getSingleOrNull();

      if (existing == null) {
        await into(splitTemplates).insert(
          SplitTemplatesCompanion.insert(
            id: templateId,
            name: name,
            defaultAccountId: Value(defaultAccountId),
            createdAt: now,
            updatedAt: now,
          ),
        );
      } else {
        await (update(splitTemplates)..where((t) => t.id.equals(templateId)))
            .write(
          SplitTemplatesCompanion(
            name: Value(name),
            defaultAccountId: Value(defaultAccountId),
            updatedAt: Value(now),
          ),
        );
        await (delete(splitTemplateItems)
              ..where((t) => t.templateId.equals(templateId)))
            .go();
      }

      for (final item in items) {
        await into(splitTemplateItems).insert(
          SplitTemplateItemsCompanion.insert(
            id: ids.nextId(),
            templateId: templateId,
            categoryId: item.categoryId,
            allocationBps: item.allocationBps,
            sortOrder: Value(item.sortOrder),
          ),
        );
      }

      final saved = await getSplitTemplateById(templateId);
      return saved!;
    });
  }

  // ---- Internal Helpers ----

  Future<AccountRow> _requireAccount(String accountId) async {
    final row = await (select(accounts)..where((t) => t.id.equals(accountId)))
        .getSingleOrNull();
    if (row == null) {
      throw LedgerFailureException(
        NotFoundFailure('Account "$accountId" not found.'),
      );
    }
    return row;
  }

  Future<CategoryRow> _requireCategory(String categoryId) async {
    final row = await (select(categories)
          ..where((t) => t.id.equals(categoryId)))
        .getSingleOrNull();
    if (row == null) {
      throw LedgerFailureException(
        NotFoundFailure('Category "$categoryId" not found.'),
      );
    }
    return row;
  }

  Future<AssetRow> _requireAsset(String assetId) async {
    final row = await (select(assets)..where((t) => t.id.equals(assetId)))
        .getSingleOrNull();
    if (row == null) {
      throw LedgerFailureException(
        NotFoundFailure('Asset "$assetId" not found.'),
      );
    }
    return row;
  }

  Future<AssetPositionRow?> _getPosition({
    required String accountId,
    required String categoryId,
    required String assetId,
  }) {
    return (select(assetLotsOrPositions)
          ..where(
            (t) =>
                t.accountId.equals(accountId) &
                t.categoryId.equals(categoryId) &
                t.assetId.equals(assetId),
          ))
        .getSingleOrNull();
  }

  Future<String> _getBaseCurrency() async {
    final setting = await (select(appSettings)
          ..where((t) => t.key.equals('base_currency')))
        .getSingleOrNull();
    return setting?.value ?? 'IDR';
  }

  Future<Decimal> _resolveRateOrOne({
    required String fromCurrency,
    required String toCurrency,
  }) async {
    if (fromCurrency.toUpperCase() == toCurrency.toUpperCase()) {
      return Decimal.one;
    }
    final rows = await select(fxRates).get();
    final table = FxRateTable(
      rows
          .map(
            (r) => (
              base: r.baseCurrency,
              quote: r.quoteCurrency,
              rate: r.rate,
            ),
          )
          .toList(growable: false),
    );
    return table.resolveRate(
          fromCurrency: fromCurrency,
          toCurrency: toCurrency,
        ) ??
        Decimal.one;
  }

  Future<int> _computeTradeGrossInAccountCurrency({
    required Decimal units,
    required Decimal unitPrice,
    required String assetCurrency,
    required String accountCurrency,
  }) async {
    final majorInAssetCurrency = units * unitPrice;
    if (assetCurrency.toUpperCase() == accountCurrency.toUpperCase()) {
      return DecimalMath.decimalToMinorUnits(
        majorInAssetCurrency,
        accountCurrency,
      );
    }

    final rows = await select(fxRates).get();
    final table = FxRateTable(
      rows
          .map(
            (r) => (
              base: r.baseCurrency,
              quote: r.quoteCurrency,
              rate: r.rate,
            ),
          )
          .toList(growable: false),
    );
    final rate = table.resolveRate(
      fromCurrency: assetCurrency,
      toCurrency: accountCurrency,
    );
    if (rate == null) {
      throw LedgerFailureException(
        CurrencyMismatchFailure(
          'No cached FX rate from $assetCurrency to $accountCurrency.',
        ),
      );
    }
    return DecimalMath.decimalToMinorUnits(
      majorInAssetCurrency * rate,
      accountCurrency,
    );
  }

  Future<PersistedTransactionBundle> _loadBundle(String txId) async {
    final tx = await (select(transactions)..where((t) => t.id.equals(txId)))
        .getSingle();
    final entries = await (select(ledgerEntries)
          ..where((e) => e.transactionId.equals(txId))
          ..orderBy([(e) => OrderingTerm.asc(e.createdAt)]))
        .get();
    return PersistedTransactionBundle(transaction: tx, entries: entries);
  }
}
