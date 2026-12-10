import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/tables/accounts_table.dart';
import 'package:moneymanager_mobile/core/database/tables/asset_positions_table.dart';
import 'package:moneymanager_mobile/core/database/tables/assets_table.dart';
import 'package:moneymanager_mobile/core/database/tables/categories_table.dart';
import 'package:moneymanager_mobile/core/database/tables/fx_rates_table.dart';
import 'package:moneymanager_mobile/core/database/tables/ledger_entries_table.dart';
import 'package:moneymanager_mobile/core/database/tables/transactions_table.dart';

part 'segregated_analytics_dao.g.dart';

@DriftAccessor(
  tables: [
    Accounts,
    Categories,
    Transactions,
    LedgerEntries,
    AssetLotsOrPositions,
    Assets,
    FxRates,
  ],
)
class SegregatedAnalyticsDao extends DatabaseAccessor<AppDatabase>
    with _$SegregatedAnalyticsDaoMixin {
  SegregatedAnalyticsDao(super.attachedDatabase);

  Stream<void> watchDailyChanges() {
    return customSelect(
      'SELECT 1',
      readsFrom: {accounts, categories, transactions, ledgerEntries, fxRates},
    ).watch().map((_) {});
  }

  Stream<void> watchInvestmentChanges() {
    return customSelect(
      'SELECT 1',
      readsFrom: {
        accounts,
        categories,
        transactions,
        ledgerEntries,
        assetLotsOrPositions,
        assets,
        fxRates,
      },
    ).watch().map((_) {});
  }

  Future<List<FxRateRow>> fetchAllFxRates() => select(fxRates).get();

  Future<
      List<
          ({
            int occurredAtMillis,
            String txType,
            String entryRole,
            String currency,
            int amountMinor,
            bool touchesOtherWorkspace,
          })>> fetchEntriesByAccountType(String accountType) async {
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
            AND other_acc.account_type <> a.account_type
        ) AS touches_other_workspace
      FROM ledger_entries le
      INNER JOIN transactions tx ON tx.id = le.transaction_id
      INNER JOIN accounts a ON a.id = le.account_id
      WHERE a.account_type = ?
      ORDER BY tx.occurred_at ASC
      ''',
      variables: [Variable.withString(accountType)],
    ).get();

    return rows
        .map(
          (r) => (
            occurredAtMillis: r.read<int>('occurred_at'),
            txType: r.read<String>('tx_type'),
            entryRole: r.read<String>('entry_role'),
            currency: r.read<String>('currency'),
            amountMinor: r.read<int>('amount_minor'),
            touchesOtherWorkspace: r.read<int>('touches_other_workspace') != 0,
          ),
        )
        .toList(growable: false);
  }

  Future<
      List<
          ({
            String rootId,
            String rootName,
            int? budgetCap,
            String budgetCapCurrency,
            String currency,
            int spentMinor,
          })>> fetchRootExpenseSpendInDaily({
    required DateTime from,
    required DateTime to,
  }) async {
    final rows = await customSelect(
      '''
      WITH RECURSIVE tree(root_id, root_name, budget_cap, budget_cap_currency, descendant_id) AS (
        SELECT id, name, monthly_budget_cap, budget_cap_currency, id
        FROM categories
        WHERE parent_id IS NULL AND is_archived = 0 AND category_type = 'expense'
        UNION ALL
        SELECT t.root_id, t.root_name, t.budget_cap, t.budget_cap_currency, c.id
        FROM categories c
        INNER JOIN tree t ON c.parent_id = t.descendant_id
      ),
      daily_outflows AS (
        SELECT le.category_id, le.currency, ABS(le.amount_minor) AS abs_minor
        FROM ledger_entries le
        INNER JOIN transactions tx ON tx.id = le.transaction_id
        INNER JOIN accounts a ON a.id = le.account_id
        WHERE a.account_type = 'daily'
          AND tx.tx_type = 'withdrawal'
          AND le.entry_role = 'outflow'
          AND tx.occurred_at >= ?
          AND tx.occurred_at < ?
      )
      SELECT
        t.root_id AS root_id,
        t.root_name AS root_name,
        t.budget_cap AS budget_cap,
        t.budget_cap_currency AS budget_cap_currency,
        do.currency AS currency,
        COALESCE(SUM(do.abs_minor), 0) AS spent_minor
      FROM tree t
      LEFT JOIN daily_outflows do ON do.category_id = t.descendant_id
      GROUP BY t.root_id, do.currency
      ''',
      variables: [
        Variable.withInt(from.toUtc().millisecondsSinceEpoch),
        Variable.withInt(to.toUtc().millisecondsSinceEpoch),
      ],
    ).get();

    return rows
        .map(
          (r) => (
            rootId: r.read<String>('root_id'),
            rootName: r.read<String>('root_name'),
            budgetCap: r.read<int?>('budget_cap'),
            budgetCapCurrency: r.read<String?>('budget_cap_currency') ?? 'IDR',
            currency: r.read<String?>('currency') ?? 'IDR',
            spentMinor: r.read<int>('spent_minor'),
          ),
        )
        .toList(growable: false);
  }

  Future<
      List<
          ({
            String rootId,
            String rootName,
            String assetId,
            String ticker,
            String assetName,
            String assetCurrency,
            String positionCurrency,
            Decimal unitsHeld,
            int costBasisMinor,
            int realizedPlMinor,
            int dividendsMinor,
            Decimal lastPrice,
          })>> fetchInvestmentPositionsForAnalytics() async {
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
        ass.id AS asset_id,
        ass.ticker AS ticker,
        ass.name AS asset_name,
        ass.currency AS asset_currency,
        ass.last_price AS last_price,
        p.currency AS position_currency,
        p.units_held AS units_held,
        p.total_cost_basis_minor AS total_cost_basis_minor,
        p.realized_pl_minor AS realized_pl_minor,
        p.total_dividends_minor AS total_dividends_minor
      FROM tree t
      INNER JOIN asset_lots_or_positions p ON p.category_id = t.descendant_id
      INNER JOIN accounts acc ON acc.id = p.account_id
      INNER JOIN assets ass ON ass.id = p.asset_id
      WHERE acc.account_type = 'investment'
      ''',
    ).get();

    return rows
        .map(
          (r) => (
            rootId: r.read<String>('root_id'),
            rootName: r.read<String>('root_name'),
            assetId: r.read<String>('asset_id'),
            ticker: r.read<String>('ticker'),
            assetName: r.read<String>('asset_name'),
            assetCurrency: r.read<String>('asset_currency'),
            positionCurrency: r.read<String>('position_currency'),
            unitsHeld: Decimal.parse(r.read<String>('units_held')),
            costBasisMinor: r.read<int>('total_cost_basis_minor'),
            realizedPlMinor: r.read<int>('realized_pl_minor'),
            dividendsMinor: r.read<int>('total_dividends_minor'),
            lastPrice: Decimal.parse(r.read<String>('last_price')),
          ),
        )
        .toList(growable: false);
  }

  static List<DateTime> buildMonthWindow({
    required int? earliestOccurredAtMillis,
    required int? monthsBack,
    required DateTime endMonth,
  }) {
    final DateTime startMonth;
    if (monthsBack != null) {
      startMonth = DateTime.utc(
        endMonth.year,
        endMonth.month - (monthsBack - 1),
        1,
      );
    } else if (earliestOccurredAtMillis != null) {
      final first = DateTime.fromMillisecondsSinceEpoch(
        earliestOccurredAtMillis,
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
    return months;
  }
}
