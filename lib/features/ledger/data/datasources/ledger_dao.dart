import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/reactive_watch.dart';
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
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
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

  Future<
      ({
        String accountId,
        String categoryId,
        String assetId,
        Decimal units,
        Decimal unitPrice,
        int grossAmountMinor,
        int feeMinor,
      })?> getTradeDetailByTransactionId(String transactionId) async {
    final row = await (select(assetTradeRecords)
          ..where((t) => t.transactionId.equals(transactionId)))
        .getSingleOrNull();
    if (row == null) return null;
    return (
      accountId: row.accountId,
      categoryId: row.categoryId,
      assetId: row.assetId,
      units: row.units,
      unitPrice: row.unitPrice,
      grossAmountMinor: row.grossAmountMinor,
      feeMinor: row.feeMinor,
    );
  }

  Future<int> getAccountCashBalanceMinor(String accountId) async {
    final row = await customSelect(
      '''
      SELECT COALESCE(SUM(amount_minor), 0) AS balance_minor
      FROM ledger_entries
      WHERE account_id = ?
      ''',
      variables: [Variable.withString(accountId)],
    ).getSingle();
    return row.read<int>('balance_minor');
  }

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
    String? accountId,
    bool nonInvestmentOnly = false,
  }) {
    final normalizedBase = baseCurrency.trim().toUpperCase();
    final fromMillis = from.toUtc().millisecondsSinceEpoch;
    final toMillis = to.toUtc().millisecondsSinceEpoch;

    return watchTablesTrigger(this, {
      transactions,
      ledgerEntries,
      categories,
      accounts,
      fxRates,
    }).asyncMap((_) async {
      final conditions = <String>[
        't.occurred_at >= ?',
        't.occurred_at < ?',
        "t.tx_type NOT IN ('account_transfer', 'category_reallocation', 'balance_adjustment')",
      ];
      final vars = <Variable<Object>>[
        Variable.withInt(fromMillis),
        Variable.withInt(toMillis),
      ];
      if (accountId != null) {
        conditions.add('le.account_id = ?');
        vars.add(Variable.withString(accountId));
      }
      if (nonInvestmentOnly) {
        conditions.add("(c.category_type IS NULL OR c.category_type <> 'investment')");
      }

      final rows = await customSelect(
        '''
        SELECT
          le.transaction_id AS transaction_id,
          le.entry_role AS entry_role,
          le.currency AS currency,
          le.amount_minor AS amount_minor
        FROM ledger_entries le
        INNER JOIN transactions t ON t.id = le.transaction_id
        LEFT JOIN categories c ON c.id = le.category_id
        WHERE ${conditions.join(' AND ')}
        ''',
        variables: vars,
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
        final rawMinor = r.read<int>('amount_minor');
        final convAbs = fxTable
            .convertMinor(
              amountMinor: rawMinor.abs(),
              fromCurrency: currency,
              toCurrency: normalizedBase,
            )
            .amountMinor;

        if (role == 'inflow' || role == 'dividend_yield') {
          inflow += convAbs;
        } else if (role == 'outflow' || role == 'dividend_fee') {
          outflow += convAbs;
        }
      }
      return (inflowMinor: inflow, outflowMinor: outflow);
    });
  }

  /// Watches monthly Daily-workspace inflow/outflow (transfers excluded) along
  /// with cumulative cash carry-over prior to [monthStart] and cumulative
  /// available daily cash at the end of the selected month.
  Stream<
      ({
        int carriedOverMinor,
        int monthlyInflowMinor,
        int monthlyOutflowMinor,
        int availableDailyCashMinor,
      })> watchDailyCashFlowPeriod({
    required DateTime monthStart,
    required String baseCurrency,
    String? accountId,
  }) {
    final normalizedBase = baseCurrency.trim().toUpperCase();
    final startUtc = DateTime(monthStart.year, monthStart.month, 1).toUtc();
    final nextMonthUtc =
        DateTime(monthStart.year, monthStart.month + 1, 1).toUtc();
    final startMillis = startUtc.millisecondsSinceEpoch;
    final nextMillis = nextMonthUtc.millisecondsSinceEpoch;

    return watchTablesTrigger(this, {
      transactions,
      ledgerEntries,
      accounts,
      categories,
      fxRates,
    }).asyncMap((_) async {
      final accountFilter = accountId != null ? 'AND a.id = ?' : '';
      final rows = await customSelect(
        '''
        SELECT
          tx.occurred_at AS occurred_at,
          tx.tx_type AS tx_type,
          le.entry_role AS entry_role,
          le.currency AS currency,
          le.amount_minor AS amount_minor,
          EXISTS (
            SELECT 1
            FROM ledger_entries other_le
            INNER JOIN accounts other_acc ON other_acc.id = other_le.account_id
            WHERE other_le.transaction_id = tx.id
              AND other_acc.account_type = 'investment'
          ) AS touches_investment
        FROM ledger_entries le
        INNER JOIN transactions tx ON tx.id = le.transaction_id
        INNER JOIN accounts a ON a.id = le.account_id
        WHERE a.account_type = 'daily'
          AND tx.occurred_at < ?
          $accountFilter
        ''',
        variables: [
          Variable.withInt(nextMillis),
          if (accountId != null) Variable.withString(accountId),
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

      var carriedOver = 0;
      var monthlyInflow = 0;
      var monthlyOutflow = 0;
      var availableDaily = 0;

      for (final r in rows) {
        final occurredAt = r.read<int>('occurred_at');
        final txType = r.read<String>('tx_type');
        final role = r.read<String>('entry_role');
        final currency = r.read<String>('currency');
        final rawMinor = r.read<int>('amount_minor');
        final touchesInvestment = r.read<int>('touches_investment') != 0;

        final convAbs = fxTable
            .convertMinor(
              amountMinor: rawMinor.abs(),
              fromCurrency: currency,
              toCurrency: normalizedBase,
            )
            .amountMinor;
        final signedConv = rawMinor < 0 ? -convAbs : convAbs;

        availableDaily += signedConv;
        if (occurredAt < startMillis) {
          carriedOver += signedConv;
        } else {
          if ((txType == 'deposit' && role == 'inflow') ||
              (txType == 'account_transfer' &&
                  touchesInvestment &&
                  role == 'transfer_in')) {
            monthlyInflow += convAbs;
          } else if ((txType == 'withdrawal' && role == 'outflow') ||
              (txType == 'account_transfer' &&
                  touchesInvestment &&
                  (role == 'transfer_out' || role == 'outflow'))) {
            monthlyOutflow += convAbs;
          }
        }
      }

      return (
        carriedOverMinor: carriedOver,
        monthlyInflowMinor: monthlyInflow,
        monthlyOutflowMinor: monthlyOutflow,
        availableDailyCashMinor: availableDaily,
      );
    });
  }

  Stream<List<PersistedTransactionBundle>> watchRecentTransactions({
    int limit = 50,
  }) {
    return watchTransactions(limit: limit);
  }

  Stream<List<PersistedTransactionBundle>> watchTransactions({
    DateTime? from,
    DateTime? to,
    String? accountId,
    String? categoryId,
    Set<String>? txTypes,
    int? limit,
  }) {
    return watchTablesTrigger(this, {
      transactions,
      ledgerEntries,
      categories,
      accounts,
      assetTradeRecords,
    }).asyncMap((_) async {
      final conditions = <String>[];
      final vars = <Variable<Object>>[];
      final ctePrefix = categoryId != null
          ? '''
            WITH RECURSIVE category_tree(id) AS (
              SELECT id FROM categories WHERE id = ?
              UNION ALL
              SELECT c.id FROM categories c
              INNER JOIN category_tree ct ON c.parent_id = ct.id
            )
            '''
          : '';

      if (categoryId != null) {
        vars.add(Variable.withString(categoryId));
      }
      if (from != null) {
        conditions.add('t.occurred_at >= ?');
        vars.add(Variable.withInt(from.toUtc().millisecondsSinceEpoch));
      }
      if (to != null) {
        conditions.add('t.occurred_at < ?');
        vars.add(Variable.withInt(to.toUtc().millisecondsSinceEpoch));
      }
      if (accountId != null) {
        conditions.add(
          'EXISTS (SELECT 1 FROM ledger_entries le WHERE le.transaction_id = t.id AND le.account_id = ?)',
        );
        vars.add(Variable.withString(accountId));
      }
      if (categoryId != null) {
        conditions.add(
          'EXISTS (SELECT 1 FROM ledger_entries le WHERE le.transaction_id = t.id AND le.category_id IN (SELECT id FROM category_tree))',
        );
      }
      if (txTypes != null && txTypes.isNotEmpty) {
        final placeholders = List.filled(txTypes.length, '?').join(', ');
        conditions.add('t.tx_type IN ($placeholders)');
        for (final type in txTypes) {
          vars.add(Variable.withString(type));
        }
      }

      final whereClause =
          conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
      final limitClause = limit == null ? '' : 'LIMIT ?';
      if (limit != null) {
        vars.add(Variable.withInt(limit));
      }

      final rows = await customSelect(
        '''
        $ctePrefix
        SELECT t.*
        FROM transactions t
        $whereClause
        ORDER BY t.occurred_at DESC, t.created_at DESC
        $limitClause
        ''',
        variables: vars,
      ).get();

      if (rows.isEmpty) return const [];

      final txRows = rows
          .map(
            (r) => TransactionRow(
              id: r.read<String>('id'),
              txType: r.read<String>('tx_type'),
              occurredAt: DateTime.fromMillisecondsSinceEpoch(
                r.read<int>('occurred_at'),
                isUtc: true,
              ),
              description: r.read<String>('description'),
              note: r.read<String?>('note'),
              baseCurrency: r.read<String>('base_currency'),
              txCurrency: r.read<String>('tx_currency'),
              fxRateToBase: Decimal.parse(r.read<String>('fx_rate_to_base')),
              externalRef: r.read<String?>('external_ref'),
              createdAt: DateTime.fromMillisecondsSinceEpoch(
                r.read<int>('created_at'),
                isUtc: true,
              ),
            ),
          )
          .toList(growable: false);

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

  Stream<void> watchAnalyticsChanges() {
    return watchTablesTrigger(this, {
      transactions,
      ledgerEntries,
      categories,
      accounts,
      assetLotsOrPositions,
      assets,
      assetTradeRecords,
      fxRates,
    });
  }

  Future<List<FxRateRow>> fetchAllFxRates() => select(fxRates).get();

  Future<List<CategoryRow>> fetchRootCategories() {
    return (select(categories)
          ..where((t) => t.parentId.isNull() & t.isArchived.equals(false))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder), (t) => OrderingTerm.asc(t.name)]))
        .get();
  }

  Future<
      List<
          ({
            String rootId,
            String rootName,
            String rootType,
            int? budgetCap,
            String budgetCapCurrency,
            String currency,
            int spentMinor,
          })>>
      fetchRootExpenseSpend({DateTime? from, required DateTime to}) async {
    final fromMillis = from?.toUtc().millisecondsSinceEpoch ?? 0;
    final toMillis = to.toUtc().millisecondsSinceEpoch;
    final rows = await customSelect(
      '''
      WITH RECURSIVE tree(root_id, root_name, root_type, budget_cap, budget_cap_currency, descendant_id) AS (
        SELECT id, name, category_type, monthly_budget_cap, budget_cap_currency, id
        FROM categories
        WHERE parent_id IS NULL AND is_archived = 0 AND category_type = 'expense'
        UNION ALL
        SELECT t.root_id, t.root_name, t.root_type, t.budget_cap, t.budget_cap_currency, c.id
        FROM categories c
        INNER JOIN tree t ON c.parent_id = t.descendant_id
      ),
      period_outflows AS (
        SELECT le.category_id, le.currency, ABS(le.amount_minor) AS abs_minor
        FROM ledger_entries le
        INNER JOIN transactions tx ON tx.id = le.transaction_id
        WHERE le.entry_role = 'outflow'
          AND tx.occurred_at >= ?
          AND tx.occurred_at < ?
      )
      SELECT
        t.root_id AS root_id,
        t.root_name AS root_name,
        t.root_type AS root_type,
        t.budget_cap AS budget_cap,
        t.budget_cap_currency AS budget_cap_currency,
        po.currency AS currency,
        COALESCE(SUM(po.abs_minor), 0) AS spent_minor
      FROM tree t
      LEFT JOIN period_outflows po ON po.category_id = t.descendant_id
      GROUP BY t.root_id, po.currency
      ''',
      variables: [
        Variable.withInt(fromMillis),
        Variable.withInt(toMillis),
      ],
    ).get();

    return rows
        .map(
          (r) => (
            rootId: r.read<String>('root_id'),
            rootName: r.read<String>('root_name'),
            rootType: r.read<String>('root_type'),
            budgetCap: r.read<int?>('budget_cap'),
            budgetCapCurrency: r.read<String?>('budget_cap_currency') ?? 'IDR',
            currency: r.read<String?>('currency') ?? 'IDR',
            spentMinor: r.read<int>('spent_minor'),
          ),
        )
        .toList(growable: false);
  }

  Future<List<({int occurredAtMillis, String entryRole, String currency, int amountMinor})>>
      fetchLedgerCashMovementsUpTo(DateTime to) async {
    final toMillis = to.toUtc().millisecondsSinceEpoch;
    final rows = await customSelect(
      '''
      SELECT
        tx.occurred_at AS occurred_at,
        le.entry_role AS entry_role,
        le.currency AS currency,
        le.amount_minor AS amount_minor
      FROM ledger_entries le
      INNER JOIN transactions tx ON tx.id = le.transaction_id
      WHERE tx.occurred_at < ?
      ORDER BY tx.occurred_at ASC
      ''',
      variables: [Variable.withInt(toMillis)],
    ).get();

    return rows
        .map(
          (r) => (
            occurredAtMillis: r.read<int>('occurred_at'),
            entryRole: r.read<String>('entry_role'),
            currency: r.read<String>('currency'),
            amountMinor: r.read<int>('amount_minor'),
          ),
        )
        .toList(growable: false);
  }

  Future<List<({String rootId, String rootName, String positionCurrency, Decimal unitsHeld, int costBasisMinor, int realizedPlMinor, int dividendsMinor, String assetCurrency, Decimal lastPrice})>>
      fetchInvestmentPositionsByRoot() async {
    final rows = await customSelect(
      '''
      WITH RECURSIVE tree(root_id, root_name, descendant_id) AS (
        SELECT id, name, id
        FROM categories
        WHERE parent_id IS NULL AND is_archived = 0 AND category_type = 'investment'
        UNION ALL
        SELECT t.root_id, t.root_name, c.id
        FROM categories c
        INNER JOIN tree t ON c.parent_id = t.descendant_id
      )
      SELECT
        t.root_id AS root_id,
        t.root_name AS root_name,
        p.currency AS position_currency,
        p.units_held AS units_held,
        p.total_cost_basis_minor AS total_cost_basis_minor,
        p.realized_pl_minor AS realized_pl_minor,
        p.total_dividends_minor AS total_dividends_minor,
        a.currency AS asset_currency,
        a.last_price AS last_price
      FROM tree t
      INNER JOIN asset_lots_or_positions p ON p.category_id = t.descendant_id
      INNER JOIN assets a ON a.id = p.asset_id
      ''',
    ).get();

    return rows
        .map(
          (r) => (
            rootId: r.read<String>('root_id'),
            rootName: r.read<String>('root_name'),
            positionCurrency: r.read<String>('position_currency'),
            unitsHeld: Decimal.parse(r.read<String>('units_held')),
            costBasisMinor: r.read<int>('total_cost_basis_minor'),
            realizedPlMinor: r.read<int>('realized_pl_minor'),
            dividendsMinor: r.read<int>('total_dividends_minor'),
            assetCurrency: r.read<String>('asset_currency'),
            lastPrice: Decimal.parse(r.read<String>('last_price')),
          ),
        )
        .toList(growable: false);
  }

  Future<List<({String currency, int cashMinor})>> fetchTotalCashByCurrency() async {
    final rows = await customSelect(
      '''
      SELECT currency, COALESCE(SUM(amount_minor), 0) AS cash_minor
      FROM ledger_entries
      GROUP BY currency
      ''',
    ).get();

    return rows
        .map(
          (r) => (
            currency: r.read<String>('currency'),
            cashMinor: r.read<int>('cash_minor'),
          ),
        )
        .toList(growable: false);
  }

  Future<PersistedTransactionBundle> insertDeposit(
    RecordDepositCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      final txId = ids.nextId();
      await _executeDeposit(
        txId: txId,
        isUpdate: false,
        accountId: command.accountId,
        amountMinor: command.amountMinor,
        splits: command.splits,
        occurredAt: command.occurredAt,
        description: command.description,
        note: command.note,
        externalRef: command.externalRef,
        ids: ids,
      );
      return _loadBundle(txId);
    });
  }

  Future<PersistedTransactionBundle> insertWithdrawal(
    RecordWithdrawalCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      final txId = ids.nextId();
      await _executeWithdrawal(
        txId: txId,
        isUpdate: false,
        accountId: command.accountId,
        lines: command.lines,
        occurredAt: command.occurredAt,
        description: command.description,
        note: command.note,
        externalRef: command.externalRef,
        ids: ids,
      );
      return _loadBundle(txId);
    });
  }

  Future<PersistedTransactionBundle> insertAccountTransfer(
    RecordAccountTransferCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      final txId = ids.nextId();
      await _executeAccountTransfer(
        txId: txId,
        isUpdate: false,
        fromAccountId: command.fromAccountId,
        toAccountId: command.toAccountId,
        categoryId: command.categoryId,
        toCategoryId: command.toCategoryId,
        fromAmountMinor: command.fromAmountMinor,
        toAmountMinor: command.toAmountMinor,
        feeMinor: command.feeMinor,
        occurredAt: command.occurredAt,
        description: command.description,
        note: command.note,
        ids: ids,
      );
      return _loadBundle(txId);
    });
  }

  Future<PersistedTransactionBundle> insertCategoryReallocation(
    RecordCategoryReallocationCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      final txId = ids.nextId();
      await _executeCategoryReallocation(
        txId: txId,
        isUpdate: false,
        command: command,
        ids: ids,
      );
      return _loadBundle(txId);
    });
  }

  Future<void> _executeCategoryReallocation({
    required String txId,
    required bool isUpdate,
    required RecordCategoryReallocationCommand command,
    required IdGenerator ids,
  }) async {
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

    await _upsertTransactionRow(
      txId: txId,
      isUpdate: isUpdate,
      txType: 'category_reallocation',
      occurredAt: command.occurredAt,
      description: command.description,
      note: command.note,
      baseCurrency: baseCurrency,
      txCurrency: account.currency,
      fxRateToBase: fxRateToBase,
      now: now,
    );

    await into(ledgerEntries).insert(
      LedgerEntriesCompanion.insert(
        id: ids.nextId(),
        transactionId: txId,
        accountId: account.id,
        categoryId: Value(command.fromCategoryId),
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
        categoryId: Value(command.toCategoryId),
        entryRole: 'reallocation_in',
        amountMinor: command.amountMinor,
        currency: account.currency,
        fxRateToBase: fxRateToBase,
        createdAt: now,
      ),
    );
  }

  /// Executes any single [LedgerDao] step inside an already-open SQLite
  /// transaction (e.g., atomic recurring workflow batches).
  Future<PersistedTransactionBundle> executeDepositInOpenTx(
    RecordDepositCommand command,
    IdGenerator ids,
  ) async {
    final txId = ids.nextId();
    await _executeDeposit(
      txId: txId,
      isUpdate: false,
      accountId: command.accountId,
      amountMinor: command.amountMinor,
      splits: command.splits,
      occurredAt: command.occurredAt,
      description: command.description,
      note: command.note,
      externalRef: command.externalRef,
      ids: ids,
    );
    return _loadBundle(txId);
  }

  Future<PersistedTransactionBundle> executeWithdrawalInOpenTx(
    RecordWithdrawalCommand command,
    IdGenerator ids,
  ) async {
    final txId = ids.nextId();
    await _executeWithdrawal(
      txId: txId,
      isUpdate: false,
      accountId: command.accountId,
      lines: command.lines,
      occurredAt: command.occurredAt,
      description: command.description,
      note: command.note,
      externalRef: command.externalRef,
      ids: ids,
    );
    return _loadBundle(txId);
  }

  Future<PersistedTransactionBundle> executeAccountTransferInOpenTx(
    RecordAccountTransferCommand command,
    IdGenerator ids,
  ) async {
    final txId = ids.nextId();
    await _executeAccountTransfer(
      txId: txId,
      isUpdate: false,
      fromAccountId: command.fromAccountId,
      toAccountId: command.toAccountId,
      categoryId: command.categoryId,
      toCategoryId: command.toCategoryId,
      fromAmountMinor: command.fromAmountMinor,
      toAmountMinor: command.toAmountMinor,
      feeMinor: command.feeMinor,
      occurredAt: command.occurredAt,
      description: command.description,
      note: command.note,
      ids: ids,
    );
    return _loadBundle(txId);
  }

  Future<PersistedTransactionBundle> executeCategoryReallocationInOpenTx(
    RecordCategoryReallocationCommand command,
    IdGenerator ids,
  ) async {
    final txId = ids.nextId();
    await _executeCategoryReallocation(
      txId: txId,
      isUpdate: false,
      command: command,
      ids: ids,
    );
    return _loadBundle(txId);
  }

  Future<PersistedTransactionBundle> executeAssetBuyInOpenTx(
    RecordAssetBuyCommand command,
    IdGenerator ids,
  ) async {
    final txId = ids.nextId();
    await _executeAssetBuy(
      txId: txId,
      isUpdate: false,
      accountId: command.accountId,
      categoryId: command.categoryId,
      assetId: command.assetId,
      units: command.units,
      unitPrice: command.unitPrice,
      feeMinor: command.feeMinor,
      occurredAt: command.occurredAt,
      description: command.description,
      note: command.note,
      ids: ids,
    );
    return _loadBundle(txId);
  }

  Future<Decimal> resolveFxRateOrOne({
    required String fromCurrency,
    required String toCurrency,
  }) =>
      _resolveRateOrOne(fromCurrency: fromCurrency, toCurrency: toCurrency);

  Future<PersistedTransactionBundle> insertAssetBuy(
    RecordAssetBuyCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      final txId = ids.nextId();
      await _executeAssetBuy(
        txId: txId,
        isUpdate: false,
        accountId: command.accountId,
        categoryId: command.categoryId,
        assetId: command.assetId,
        units: command.units,
        unitPrice: command.unitPrice,
        feeMinor: command.feeMinor,
        occurredAt: command.occurredAt,
        description: command.description,
        note: command.note,
        ids: ids,
      );
      return _loadBundle(txId);
    });
  }

  Future<PersistedTransactionBundle> insertAssetSell(
    RecordAssetSellCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      final txId = ids.nextId();
      await _executeAssetSell(
        txId: txId,
        isUpdate: false,
        accountId: command.accountId,
        categoryId: command.categoryId,
        assetId: command.assetId,
        units: command.units,
        unitPrice: command.unitPrice,
        feeMinor: command.feeMinor,
        occurredAt: command.occurredAt,
        description: command.description,
        note: command.note,
        ids: ids,
      );
      return _loadBundle(txId);
    });
  }

  Future<PersistedTransactionBundle> insertDividend(
    RecordDividendCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      final txId = ids.nextId();
      await _executeDividend(
        txId: txId,
        isUpdate: false,
        accountId: command.accountId,
        categoryId: command.categoryId,
        assetId: command.assetId,
        grossAmountMinor: command.grossAmountMinor,
        feeMinor: command.feeMinor,
        occurredAt: command.occurredAt,
        description: command.description,
        note: command.note,
        ids: ids,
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
      if (command.categoryId != null) {
        await _requireCategory(command.categoryId!);
      }

      final currentBalance = command.categoryId == null
          ? await getAccountCashBalanceMinor(account.id)
          : await getAccountCategoryCashBalanceMinor(
              accountId: account.id,
              categoryId: command.categoryId!,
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
          categoryId: Value(command.categoryId),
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

  /// Atomically deletes [txId], reversing ledger entries and recalculating any
  /// affected Option A positions' weighted-average cost basis.
  Future<void> deleteTransaction(String txId) {
    return transaction(() async {
      await _requireTransaction(txId);
      final trades = await (select(assetTradeRecords)
            ..where((t) => t.transactionId.equals(txId)))
          .get();
      final affectedPositions = trades.map((t) => t.positionId).toSet();
      final deletedPricesByAsset = <String, Set<Decimal>>{};
      for (final tr in trades) {
        if (tr.tradeType == 'buy' || tr.tradeType == 'sell') {
          deletedPricesByAsset.putIfAbsent(tr.assetId, () => {}).add(tr.unitPrice);
        }
      }

      await (delete(assetTradeRecords)
            ..where((t) => t.transactionId.equals(txId)))
          .go();
      await (delete(ledgerEntries)..where((t) => t.transactionId.equals(txId)))
          .go();
      await (delete(transactions)..where((t) => t.id.equals(txId))).go();

      final now = DateTime.now().toUtc();
      for (final posId in affectedPositions) {
        await _recomputePositionFromTrades(posId, now);
      }
      for (final entry in deletedPricesByAsset.entries) {
        await _restoreLatestTradePriceForAsset(entry.key, entry.value, now);
      }
    });
  }

  /// Atomically edits an existing transaction by reverting prior entries and
  /// re-applying updated values inside one SQLite transaction.
  Future<PersistedTransactionBundle> updateTransaction(
    UpdateTransactionCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      await _requireTransaction(command.transactionId);
      final oldTrades = await (select(assetTradeRecords)
            ..where((t) => t.transactionId.equals(command.transactionId)))
          .get();
      final affectedPositions = oldTrades.map((t) => t.positionId).toSet();

      await (delete(assetTradeRecords)
            ..where((t) => t.transactionId.equals(command.transactionId)))
          .go();
      await (delete(ledgerEntries)
            ..where((t) => t.transactionId.equals(command.transactionId)))
          .go();

      final now = DateTime.now().toUtc();
      final String? newPositionId;
      switch (command) {
        case UpdateDepositCommand():
          await _executeDeposit(
            txId: command.transactionId,
            isUpdate: true,
            accountId: command.accountId,
            amountMinor: command.amountMinor,
            splits: command.splits,
            occurredAt: command.occurredAt,
            description: command.description,
            note: command.note,
            ids: ids,
          );
          newPositionId = null;
        case UpdateWithdrawalCommand():
          await _executeWithdrawal(
            txId: command.transactionId,
            isUpdate: true,
            accountId: command.accountId,
            lines: command.lines,
            occurredAt: command.occurredAt,
            description: command.description,
            note: command.note,
            ids: ids,
          );
          newPositionId = null;
        case UpdateAccountTransferCommand():
          await _executeAccountTransfer(
            txId: command.transactionId,
            isUpdate: true,
            fromAccountId: command.fromAccountId,
            toAccountId: command.toAccountId,
            categoryId: command.categoryId,
            toCategoryId: command.toCategoryId,
            fromAmountMinor: command.fromAmountMinor,
            toAmountMinor: command.toAmountMinor,
            feeMinor: command.feeMinor,
            occurredAt: command.occurredAt,
            description: command.description,
            note: command.note,
            ids: ids,
          );
          newPositionId = null;
        case UpdateAssetBuyCommand():
          newPositionId = await _executeAssetBuy(
            txId: command.transactionId,
            isUpdate: true,
            accountId: command.accountId,
            categoryId: command.categoryId,
            assetId: command.assetId,
            units: command.units,
            unitPrice: command.unitPrice,
            feeMinor: command.feeMinor,
            occurredAt: command.occurredAt,
            description: command.description,
            note: command.note,
            ids: ids,
          );
        case UpdateAssetSellCommand():
          newPositionId = await _executeAssetSell(
            txId: command.transactionId,
            isUpdate: true,
            accountId: command.accountId,
            categoryId: command.categoryId,
            assetId: command.assetId,
            units: command.units,
            unitPrice: command.unitPrice,
            feeMinor: command.feeMinor,
            occurredAt: command.occurredAt,
            description: command.description,
            note: command.note,
            ids: ids,
          );
        case UpdateDividendCommand():
          newPositionId = await _executeDividend(
            txId: command.transactionId,
            isUpdate: true,
            accountId: command.accountId,
            categoryId: command.categoryId,
            assetId: command.assetId,
            grossAmountMinor: command.grossAmountMinor,
            feeMinor: command.feeMinor,
            occurredAt: command.occurredAt,
            description: command.description,
            note: command.note,
            ids: ids,
          );
      }

      final allAffected = {
        ...affectedPositions,
        if (newPositionId != null) newPositionId,
      };
      for (final posId in allAffected) {
        await _recomputePositionFromTrades(posId, now);
      }

      return _loadBundle(command.transactionId);
    });
  }

  // ---- Split Templates ----

  Stream<List<({SplitTemplateRow template, List<SplitTemplateItemRow> items})>>
      watchSplitTemplates({bool activeOnly = true}) {
    return watchTablesTrigger(this, {
      splitTemplates,
      splitTemplateItems,
      categories,
      accounts,
    }).asyncMap((_) async {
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

  Future<TransactionRow> _requireTransaction(String txId) async {
    final row = await (select(transactions)..where((t) => t.id.equals(txId)))
        .getSingleOrNull();
    if (row == null) {
      throw LedgerFailureException(
        NotFoundFailure('Transaction "$txId" not found.'),
      );
    }
    return row;
  }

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

  Future<void> _requireSufficientAccountCash({
    required AccountRow account,
    required int requiredMinor,
  }) async {
    if (requiredMinor <= 0) return;
    final availableMinor = await getAccountCashBalanceMinor(account.id);
    if (availableMinor < requiredMinor) {
      final kind =
          account.accountType == 'investment' ? 'buying power' : 'cash balance';
      final availText = MoneyFormatter.formatMinorUnits(
        availableMinor,
        account.currency,
      );
      final reqText = MoneyFormatter.formatMinorUnits(
        requiredMinor,
        account.currency,
      );
      throw LedgerFailureException(
        InsufficientFundsFailure(
          'Insufficient $kind in ${account.name}: '
          'available $availText, required $reqText.',
        ),
      );
    }
  }

  Future<void> _upsertTransactionRow({
    required String txId,
    required bool isUpdate,
    required String txType,
    required DateTime occurredAt,
    required String description,
    required String? note,
    required String baseCurrency,
    required String txCurrency,
    required Decimal fxRateToBase,
    String? externalRef,
    required DateTime now,
  }) async {
    if (isUpdate) {
      await (update(transactions)..where((t) => t.id.equals(txId))).write(
        TransactionsCompanion(
          txType: Value(txType),
          occurredAt: Value(occurredAt.toUtc()),
          description: Value(description),
          note: Value(note),
          baseCurrency: Value(baseCurrency),
          txCurrency: Value(txCurrency),
          fxRateToBase: Value(fxRateToBase),
          externalRef:
              externalRef == null ? const Value.absent() : Value(externalRef),
        ),
      );
    } else {
      await into(transactions).insert(
        TransactionsCompanion.insert(
          id: txId,
          txType: txType,
          occurredAt: occurredAt.toUtc(),
          description: Value(description),
          note: Value(note),
          baseCurrency: baseCurrency,
          txCurrency: txCurrency,
          fxRateToBase: fxRateToBase,
          externalRef: Value(externalRef),
          createdAt: now,
        ),
      );
    }
  }

  Future<void> _executeDeposit({
    required String txId,
    required bool isUpdate,
    required String accountId,
    required int? amountMinor,
    required List<CategorySplitAllocation> splits,
    required DateTime occurredAt,
    required String description,
    required String? note,
    String? externalRef,
    required IdGenerator ids,
  }) async {
    if (splits.isEmpty && (amountMinor == null || amountMinor <= 0)) {
      throw const LedgerFailureException(
        ValidationFailure(
          'Deposit requires either a positive amount or category splits.',
        ),
      );
    }

    final account = await _requireAccount(accountId);
    for (final split in splits) {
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

    await _upsertTransactionRow(
      txId: txId,
      isUpdate: isUpdate,
      txType: 'deposit',
      occurredAt: occurredAt,
      description: description,
      note: note,
      baseCurrency: baseCurrency,
      txCurrency: account.currency,
      fxRateToBase: fxRateToBase,
      externalRef: externalRef,
      now: now,
    );

    if (splits.isEmpty) {
      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: account.id,
          categoryId: const Value(null),
          entryRole: 'inflow',
          amountMinor: amountMinor!,
          currency: account.currency,
          fxRateToBase: fxRateToBase,
          createdAt: now,
        ),
      );
      return;
    }

    final expectedTotal = splits.fold<int>(0, (acc, s) => acc + s.amountMinor);
    var writtenTotal = 0;
    for (final split in splits) {
      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: account.id,
          categoryId: Value(split.categoryId),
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
  }

  Future<void> _executeWithdrawal({
    required String txId,
    required bool isUpdate,
    required String accountId,
    required List<CategorySplitAllocation> lines,
    required DateTime occurredAt,
    required String description,
    required String? note,
    String? externalRef,
    required IdGenerator ids,
  }) async {
    if (lines.isEmpty) {
      throw const LedgerFailureException(
        ValidationFailure('Withdrawal requires at least one category line.'),
      );
    }

    final account = await _requireAccount(accountId);
    if (account.accountType != 'daily') {
      throw const LedgerFailureException(
        ValidationFailure(
          'Daily Expense Outflows must draw from a Daily account.',
        ),
      );
    }
    for (final line in lines) {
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

    await _upsertTransactionRow(
      txId: txId,
      isUpdate: isUpdate,
      txType: 'withdrawal',
      occurredAt: occurredAt,
      description: description,
      note: note,
      baseCurrency: baseCurrency,
      txCurrency: account.currency,
      fxRateToBase: fxRateToBase,
      externalRef: externalRef,
      now: now,
    );

    for (final line in lines) {
      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: account.id,
          categoryId: Value(line.categoryId),
          entryRole: 'outflow',
          amountMinor: -line.amountMinor,
          currency: account.currency,
          fxRateToBase: fxRateToBase,
          memo: Value(line.memo),
          createdAt: now,
        ),
      );
    }
  }

  Future<void> _executeAccountTransfer({
    required String txId,
    required bool isUpdate,
    required String fromAccountId,
    required String toAccountId,
    required String? categoryId,
    required String? toCategoryId,
    required int fromAmountMinor,
    required int toAmountMinor,
    required int feeMinor,
    required DateTime occurredAt,
    required String description,
    required String? note,
    required IdGenerator ids,
  }) async {
    if (fromAccountId == toAccountId) {
      throw const LedgerFailureException(
        ValidationFailure('Source and destination accounts must differ.'),
      );
    }
    if (fromAmountMinor <= 0 || toAmountMinor <= 0) {
      throw const LedgerFailureException(
        ValidationFailure('Transfer amounts must be > 0.'),
      );
    }
    if (feeMinor < 0) {
      throw const LedgerFailureException(
        ValidationFailure('Transfer fee cannot be negative.'),
      );
    }

    final fromAccount = await _requireAccount(fromAccountId);
    final toAccount = await _requireAccount(toAccountId);
    if (categoryId != null) {
      await _requireCategory(categoryId);
    }
    final destCategoryId = toCategoryId ?? categoryId;
    if (destCategoryId != null && destCategoryId != categoryId) {
      await _requireCategory(destCategoryId);
    }

    final sameCurrency =
        fromAccount.currency.toUpperCase() == toAccount.currency.toUpperCase();
    if (sameCurrency && fromAmountMinor != toAmountMinor) {
      throw const LedgerFailureException(
        LedgerImbalanceFailure(
          'Same-currency account transfer must be strictly zero-sum.',
        ),
      );
    }

    await _requireSufficientAccountCash(
      account: fromAccount,
      requiredMinor: fromAmountMinor + feeMinor,
    );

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

    await _upsertTransactionRow(
      txId: txId,
      isUpdate: isUpdate,
      txType: 'account_transfer',
      occurredAt: occurredAt,
      description: description,
      note: note,
      baseCurrency: baseCurrency,
      txCurrency: fromAccount.currency,
      fxRateToBase: fromRateToBase,
      now: now,
    );

    await into(ledgerEntries).insert(
      LedgerEntriesCompanion.insert(
        id: ids.nextId(),
        transactionId: txId,
        accountId: fromAccount.id,
        categoryId: Value(categoryId),
        entryRole: 'transfer_out',
        amountMinor: -fromAmountMinor,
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
        categoryId: Value(destCategoryId),
        entryRole: 'transfer_in',
        amountMinor: toAmountMinor,
        currency: toAccount.currency,
        fxRateToBase: toRateToBase,
        createdAt: now,
      ),
    );

    if (feeMinor > 0) {
      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: fromAccount.id,
          categoryId: Value(categoryId),
          entryRole: 'outflow',
          amountMinor: -feeMinor,
          currency: fromAccount.currency,
          fxRateToBase: fromRateToBase,
          memo: const Value('Transfer fee'),
          createdAt: now,
        ),
      );
    }
  }

  Future<String> _executeAssetBuy({
    required String txId,
    required bool isUpdate,
    required String accountId,
    required String categoryId,
    required String assetId,
    required Decimal units,
    required Decimal unitPrice,
    required int feeMinor,
    required DateTime occurredAt,
    required String description,
    required String? note,
    required IdGenerator ids,
  }) async {
    if (units <= Decimal.zero || unitPrice <= Decimal.zero) {
      throw const LedgerFailureException(
        ValidationFailure('Buy units and unit price must be > 0.'),
      );
    }
    if (feeMinor < 0) {
      throw const LedgerFailureException(
        ValidationFailure('Trading fee cannot be negative.'),
      );
    }

    final account = await _requireAccount(accountId);
    if (account.accountType != 'investment') {
      throw const LedgerFailureException(
        ValidationFailure('Asset purchases require an Investment account.'),
      );
    }
    await _requireCategory(categoryId);
    final asset = await _requireAsset(assetId);

    final grossMinor = await _computeTradeGrossInAccountCurrency(
      units: units,
      unitPrice: unitPrice,
      assetCurrency: asset.currency,
      accountCurrency: account.currency,
    );
    if (grossMinor <= 0) {
      throw const LedgerFailureException(
        ValidationFailure('Computed gross buy amount must be > 0 minor units.'),
      );
    }

    final totalCostMinor = grossMinor + feeMinor;
    await _requireSufficientAccountCash(
      account: account,
      requiredMinor: totalCostMinor,
    );

    final now = DateTime.now().toUtc();
    final baseCurrency = await _getBaseCurrency();
    final fxRateToBase = await _resolveRateOrOne(
      fromCurrency: account.currency,
      toCurrency: baseCurrency,
    );

    await _upsertTransactionRow(
      txId: txId,
      isUpdate: isUpdate,
      txType: 'asset_buy',
      occurredAt: occurredAt,
      description: description,
      note: note,
      baseCurrency: baseCurrency,
      txCurrency: account.currency,
      fxRateToBase: fxRateToBase,
      now: now,
    );

    await into(ledgerEntries).insert(
      LedgerEntriesCompanion.insert(
        id: ids.nextId(),
        transactionId: txId,
        accountId: account.id,
        categoryId: Value(categoryId),
        entryRole: 'asset_buy_cash',
        amountMinor: -grossMinor,
        currency: account.currency,
        fxRateToBase: fxRateToBase,
        createdAt: now,
      ),
    );

    if (feeMinor > 0) {
      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: account.id,
          categoryId: Value(categoryId),
          entryRole: 'asset_buy_fee',
          amountMinor: -feeMinor,
          currency: account.currency,
          fxRateToBase: fxRateToBase,
          memo: const Value('Buy trading fee'),
          createdAt: now,
        ),
      );
    }

    final existingPos = await _getPosition(
      accountId: account.id,
      categoryId: categoryId,
      assetId: asset.id,
    );

    final String positionId;
    if (existingPos == null) {
      positionId = ids.nextId();
      await into(assetLotsOrPositions).insert(
        AssetLotsOrPositionsCompanion.insert(
          id: positionId,
          accountId: account.id,
          categoryId: categoryId,
          assetId: asset.id,
          unitsHeld: Value(units),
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
          unitsHeld: Value(existingPos.unitsHeld + units),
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
        categoryId: categoryId,
        assetId: asset.id,
        tradeType: 'buy',
        units: units,
        unitPrice: unitPrice,
        grossAmountMinor: grossMinor,
        feeMinor: Value(feeMinor),
        netCashImpactMinor: -totalCostMinor,
        costBasisDeltaMinor: totalCostMinor,
        realizedPlMinor: const Value(0),
        executedAt: occurredAt.toUtc(),
      ),
    );

    await _syncAssetLastPriceFromTrade(
      asset: asset,
      unitPrice: unitPrice,
      executedAt: occurredAt.toUtc(),
      now: now,
    );

    return positionId;
  }

  Future<String> _executeAssetSell({
    required String txId,
    required bool isUpdate,
    required String accountId,
    required String categoryId,
    required String assetId,
    required Decimal units,
    required Decimal unitPrice,
    required int feeMinor,
    required DateTime occurredAt,
    required String description,
    required String? note,
    required IdGenerator ids,
  }) async {
    if (units <= Decimal.zero || unitPrice < Decimal.zero) {
      throw const LedgerFailureException(
        ValidationFailure('Sell units must be > 0 and price >= 0.'),
      );
    }
    if (feeMinor < 0) {
      throw const LedgerFailureException(
        ValidationFailure('Trading fee cannot be negative.'),
      );
    }

    final account = await _requireAccount(accountId);
    if (account.accountType != 'investment') {
      throw const LedgerFailureException(
        ValidationFailure('Asset sales require an Investment account.'),
      );
    }
    await _requireCategory(categoryId);
    final asset = await _requireAsset(assetId);

    final position = await _getPosition(
      accountId: account.id,
      categoryId: categoryId,
      assetId: asset.id,
    );
    if (!isUpdate && (position == null || position.unitsHeld < units)) {
      final held = position?.unitsHeld ?? Decimal.zero;
      throw LedgerFailureException(
        InsufficientHoldingsFailure(
          'Cannot sell $units units of ${asset.ticker}; held $held.',
        ),
      );
    }
    if (position == null) {
      throw LedgerFailureException(
        InsufficientHoldingsFailure(
          'Cannot sell $units units of ${asset.ticker}; held 0.',
        ),
      );
    }

    final grossMinor = await _computeTradeGrossInAccountCurrency(
      units: units,
      unitPrice: unitPrice,
      assetCurrency: asset.currency,
      accountCurrency: account.currency,
    );
    if (grossMinor == 0 && feeMinor == 0) {
      throw const LedgerFailureException(
        ValidationFailure(
          'Sell transaction must have non-zero gross proceeds or fee.',
        ),
      );
    }

    final netProceedsMinor = grossMinor - feeMinor;
    final int soldCostBasisMinor;
    final int realizedPlMinor;
    if (!isUpdate) {
      soldCostBasisMinor =
          DecimalMath.computeWeightedAverageSoldCostBasisMinor(
        totalCostBasisMinor: position.totalCostBasisMinor,
        unitsHeld: position.unitsHeld,
        unitsSold: units,
      );
      realizedPlMinor = netProceedsMinor - soldCostBasisMinor;
      final remainingUnits = position.unitsHeld - units;
      final remainingCostBasis =
          position.totalCostBasisMinor - soldCostBasisMinor;

      if (remainingUnits < Decimal.zero || remainingCostBasis < 0) {
        throw const LedgerFailureException(
          LedgerImbalanceFailure('Sell caused negative units or cost basis.'),
        );
      }
    } else {
      soldCostBasisMinor = 0;
      realizedPlMinor = 0;
    }

    final now = DateTime.now().toUtc();
    final baseCurrency = await _getBaseCurrency();
    final fxRateToBase = await _resolveRateOrOne(
      fromCurrency: account.currency,
      toCurrency: baseCurrency,
    );

    await _upsertTransactionRow(
      txId: txId,
      isUpdate: isUpdate,
      txType: 'asset_sell',
      occurredAt: occurredAt,
      description: description,
      note: note,
      baseCurrency: baseCurrency,
      txCurrency: account.currency,
      fxRateToBase: fxRateToBase,
      now: now,
    );

    if (grossMinor > 0) {
      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: account.id,
          categoryId: Value(categoryId),
          entryRole: 'asset_sell_proceeds',
          amountMinor: grossMinor,
          currency: account.currency,
          fxRateToBase: fxRateToBase,
          createdAt: now,
        ),
      );
    }

    if (feeMinor > 0) {
      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: account.id,
          categoryId: Value(categoryId),
          entryRole: 'asset_sell_fee',
          amountMinor: -feeMinor,
          currency: account.currency,
          fxRateToBase: fxRateToBase,
          memo: const Value('Sell trading fee'),
          createdAt: now,
        ),
      );
    }

    if (!isUpdate) {
      await (update(assetLotsOrPositions)
            ..where((t) => t.id.equals(position.id)))
          .write(
        AssetLotsOrPositionsCompanion(
          unitsHeld: Value(position.unitsHeld - units),
          totalCostBasisMinor:
              Value(position.totalCostBasisMinor - soldCostBasisMinor),
          realizedPlMinor: Value(position.realizedPlMinor + realizedPlMinor),
          updatedAt: Value(now),
        ),
      );
    }

    await into(assetTradeRecords).insert(
      AssetTradeRecordsCompanion.insert(
        id: ids.nextId(),
        transactionId: txId,
        positionId: position.id,
        accountId: account.id,
        categoryId: categoryId,
        assetId: asset.id,
        tradeType: 'sell',
        units: units,
        unitPrice: unitPrice,
        grossAmountMinor: grossMinor,
        feeMinor: Value(feeMinor),
        netCashImpactMinor: netProceedsMinor,
        costBasisDeltaMinor: -soldCostBasisMinor,
        realizedPlMinor: Value(realizedPlMinor),
        executedAt: occurredAt.toUtc(),
      ),
    );

    if (unitPrice > Decimal.zero) {
      await _syncAssetLastPriceFromTrade(
        asset: asset,
        unitPrice: unitPrice,
        executedAt: occurredAt.toUtc(),
        now: now,
      );
    }

    return position.id;
  }

  Future<String> _executeDividend({
    required String txId,
    required bool isUpdate,
    required String accountId,
    required String categoryId,
    required String assetId,
    required int grossAmountMinor,
    required int feeMinor,
    required DateTime occurredAt,
    required String description,
    required String? note,
    required IdGenerator ids,
  }) async {
    if (grossAmountMinor <= 0) {
      throw const LedgerFailureException(
        ValidationFailure('Dividend gross amount must be > 0.'),
      );
    }
    if (feeMinor < 0 || feeMinor >= grossAmountMinor) {
      throw const LedgerFailureException(
        ValidationFailure('Dividend fee must be in [0, grossAmountMinor).'),
      );
    }

    final account = await _requireAccount(accountId);
    if (account.accountType != 'investment') {
      throw const LedgerFailureException(
        ValidationFailure('Dividends require an Investment account.'),
      );
    }
    await _requireCategory(categoryId);
    final asset = await _requireAsset(assetId);

    final netDividendMinor = grossAmountMinor - feeMinor;
    final now = DateTime.now().toUtc();
    final baseCurrency = await _getBaseCurrency();
    final fxRateToBase = await _resolveRateOrOne(
      fromCurrency: account.currency,
      toCurrency: baseCurrency,
    );

    await _upsertTransactionRow(
      txId: txId,
      isUpdate: isUpdate,
      txType: 'dividend',
      occurredAt: occurredAt,
      description: description,
      note: note,
      baseCurrency: baseCurrency,
      txCurrency: account.currency,
      fxRateToBase: fxRateToBase,
      now: now,
    );

    await into(ledgerEntries).insert(
      LedgerEntriesCompanion.insert(
        id: ids.nextId(),
        transactionId: txId,
        accountId: account.id,
        categoryId: Value(categoryId),
        entryRole: 'dividend_yield',
        amountMinor: grossAmountMinor,
        currency: account.currency,
        fxRateToBase: fxRateToBase,
        createdAt: now,
      ),
    );

    if (feeMinor > 0) {
      await into(ledgerEntries).insert(
        LedgerEntriesCompanion.insert(
          id: ids.nextId(),
          transactionId: txId,
          accountId: account.id,
          categoryId: Value(categoryId),
          entryRole: 'dividend_fee',
          amountMinor: -feeMinor,
          currency: account.currency,
          fxRateToBase: fxRateToBase,
          memo: const Value('Dividend tax/fee'),
          createdAt: now,
        ),
      );
    }

    final existingPos = await _getPosition(
      accountId: account.id,
      categoryId: categoryId,
      assetId: asset.id,
    );

    final String positionId;
    if (existingPos == null) {
      positionId = ids.nextId();
      await into(assetLotsOrPositions).insert(
        AssetLotsOrPositionsCompanion.insert(
          id: positionId,
          accountId: account.id,
          categoryId: categoryId,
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
        categoryId: categoryId,
        assetId: asset.id,
        tradeType: 'dividend',
        units: Decimal.zero,
        unitPrice: Decimal.zero,
        grossAmountMinor: grossAmountMinor,
        feeMinor: Value(feeMinor),
        netCashImpactMinor: netDividendMinor,
        costBasisDeltaMinor: 0,
        realizedPlMinor: const Value(0),
        executedAt: occurredAt.toUtc(),
      ),
    );

    return positionId;
  }

  Future<void> _recomputePositionFromTrades(
    String positionId,
    DateTime now,
  ) async {
    final rows = await customSelect(
      '''
      SELECT *
      FROM asset_trade_records
      WHERE position_id = ?
      ORDER BY executed_at ASC, rowid ASC
      ''',
      variables: [Variable.withString(positionId)],
    ).get();

    if (rows.isEmpty) {
      await (delete(assetLotsOrPositions)
            ..where((t) => t.id.equals(positionId)))
          .go();
      return;
    }

    final trades = rows.map((r) => assetTradeRecords.map(r.data)).toList();
    final replay = DecimalMath.replayTradeHistory(
      trades
          .map(
            (tr) => TradeReplayEntry(
              id: tr.id,
              tradeType: tr.tradeType,
              units: tr.units,
              grossAmountMinor: tr.grossAmountMinor,
              feeMinor: tr.feeMinor,
              netCashImpactMinor: tr.netCashImpactMinor,
            ),
          )
          .toList(growable: false),
    );

    if (replay == null) {
      throw const LedgerFailureException(
        InsufficientHoldingsFailure(
          'Recomputing remaining trades would leave a negative unit holding.',
        ),
      );
    }

    for (final upd in replay.recordUpdates) {
      await (update(assetTradeRecords)..where((t) => t.id.equals(upd.id)))
          .write(
        AssetTradeRecordsCompanion(
          costBasisDeltaMinor: Value(upd.costBasisDeltaMinor),
          realizedPlMinor: Value(upd.realizedPlMinor),
        ),
      );
    }

    await (update(assetLotsOrPositions)
          ..where((t) => t.id.equals(positionId)))
        .write(
      AssetLotsOrPositionsCompanion(
        unitsHeld: Value(replay.unitsHeld),
        totalCostBasisMinor: Value(replay.totalCostBasisMinor),
        realizedPlMinor: Value(replay.realizedPlMinor),
        totalDividendsMinor: Value(replay.totalDividendsMinor),
        updatedAt: Value(now),
      ),
    );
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

  Future<void> _restoreLatestTradePriceForAsset(
    String assetId,
    Set<Decimal> deletedUnitPrices,
    DateTime now,
  ) async {
    final asset = await _getAssetOrNull(assetId);
    if (asset == null ||
        asset.isManualOverride ||
        !deletedUnitPrices.contains(asset.lastPrice)) {
      return;
    }

    final latestRows = await customSelect(
      '''
      SELECT unit_price
      FROM asset_trade_records
      WHERE asset_id = ? AND trade_type IN ('buy', 'sell')
      ORDER BY executed_at DESC, rowid DESC
      LIMIT 1
      ''',
      variables: [Variable.withString(assetId)],
    ).get();
    if (latestRows.isEmpty) return;

    final latestUnitPrice = Decimal.parse(latestRows.first.read<String>('unit_price'));
    if (latestUnitPrice <= Decimal.zero) return;

    await (update(assets)..where((t) => t.id.equals(assetId))).write(
      AssetsCompanion(
        lastPrice: Value(latestUnitPrice),
        lastPriceAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<AssetRow?> _getAssetOrNull(String assetId) {
    return (select(assets)..where((t) => t.id.equals(assetId)))
        .getSingleOrNull();
  }

  Future<void> _syncAssetLastPriceFromTrade({
    required AssetRow asset,
    required Decimal unitPrice,
    required DateTime executedAt,
    required DateTime now,
  }) async {
    if (unitPrice <= Decimal.zero || asset.isManualOverride) return;

    final latestRows = await customSelect(
      '''
      SELECT executed_at
      FROM asset_trade_records
      WHERE asset_id = ? AND trade_type IN ('buy', 'sell')
      ORDER BY executed_at DESC, rowid DESC
      LIMIT 1
      ''',
      variables: [Variable.withString(asset.id)],
    ).get();
    if (latestRows.isNotEmpty) {
      final latestMillis = latestRows.first.read<int>('executed_at');
      if (executedAt.millisecondsSinceEpoch < latestMillis) {
        return;
      }
    }

    final lastPriceAt = asset.lastPriceAt;
    final shouldUpdate = asset.lastPrice <= Decimal.zero ||
        lastPriceAt == null ||
        !lastPriceAt.isAfter(executedAt.add(const Duration(seconds: 5)));
    if (!shouldUpdate) return;

    await (update(assets)..where((t) => t.id.equals(asset.id))).write(
      AssetsCompanion(
        lastPrice: Value(unitPrice),
        lastPriceAt: Value(now),
        updatedAt: Value(now),
      ),
    );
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
