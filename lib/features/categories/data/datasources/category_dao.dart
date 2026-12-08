import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/tables/accounts_table.dart';
import 'package:moneymanager_mobile/core/database/tables/asset_positions_table.dart';
import 'package:moneymanager_mobile/core/database/tables/assets_table.dart';
import 'package:moneymanager_mobile/core/database/tables/categories_table.dart';
import 'package:moneymanager_mobile/core/database/tables/fx_rates_table.dart';
import 'package:moneymanager_mobile/core/database/tables/ledger_entries_table.dart';
import 'package:moneymanager_mobile/core/database/tables/split_templates_table.dart';
import 'package:moneymanager_mobile/core/database/tables/transactions_table.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';

part 'category_dao.g.dart';

class RawCategoryCashRow {
  const RawCategoryCashRow({
    required this.targetId,
    required this.currency,
    required this.cashMinor,
  });

  final String targetId;
  final String currency;
  final int cashMinor;
}

class RawCategoryPositionRow {
  const RawCategoryPositionRow({
    required this.targetId,
    required this.positionCurrency,
    required this.unitsHeld,
    required this.totalCostBasisMinor,
    required this.realizedPlMinor,
    required this.totalDividendsMinor,
    required this.assetCurrency,
    required this.lastPrice,
  });

  final String targetId;
  final String positionCurrency;
  final Decimal unitsHeld;
  final int totalCostBasisMinor;
  final int realizedPlMinor;
  final int totalDividendsMinor;
  final String assetCurrency;
  final Decimal lastPrice;
}

@DriftAccessor(
  tables: [
    Accounts,
    Categories,
    Transactions,
    LedgerEntries,
    AssetLotsOrPositions,
    AssetTradeRecords,
    Assets,
    FxRates,
    SplitTemplateItems,
  ],
)
class CategoryDao extends DatabaseAccessor<AppDatabase>
    with _$CategoryDaoMixin {
  CategoryDao(super.attachedDatabase);

  Stream<List<CategoryRow>> watchAllCategories({bool includeArchived = false}) {
    final query = select(categories)
      ..orderBy([
        (t) => OrderingTerm.asc(t.depth),
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.name),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.watch();
  }

  Future<CategoryRow?> getById(String id) {
    return (select(categories)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<void> insertCategory(CategoriesCompanion entry) {
    return into(categories).insert(entry);
  }

  Future<int> updateCategoryById(String id, CategoriesCompanion companion) {
    return (update(categories)..where((t) => t.id.equals(id))).write(companion);
  }

  /// Checks whether setting [newParentId] as the parent of [categoryId] would
  /// introduce a cycle using a `WITH RECURSIVE` ancestor traversal.
  Future<bool> wouldCreateCycle({
    required String categoryId,
    required String newParentId,
  }) async {
    if (categoryId == newParentId) return true;
    final rows = await customSelect(
      '''
      WITH RECURSIVE ancestors(id, parent_id) AS (
        SELECT id, parent_id FROM categories WHERE id = ?
        UNION ALL
        SELECT c.id, c.parent_id FROM categories c
        INNER JOIN ancestors a ON c.id = a.parent_id
      )
      SELECT 1 AS hit FROM ancestors WHERE id = ? LIMIT 1
      ''',
      variables: [
        Variable.withString(newParentId),
        Variable.withString(categoryId),
      ],
    ).get();
    return rows.isNotEmpty;
  }

  /// Updates [categoryId] and recursively adjusts `depth` for all descendants
  /// inside the caller's atomic transaction.
  Future<void> moveCategorySubtree({
    required String categoryId,
    required String? newParentId,
    required int newDepth,
    required DateTime updatedAt,
  }) async {
    final existing = await getById(categoryId);
    if (existing == null) return;
    final depthDelta = newDepth - existing.depth;

    await (update(categories)..where((t) => t.id.equals(categoryId))).write(
      CategoriesCompanion(
        parentId: Value(newParentId),
        depth: Value(newDepth),
        updatedAt: Value(updatedAt),
      ),
    );

    if (depthDelta != 0) {
      await customUpdate(
        '''
        WITH RECURSIVE descendants(id) AS (
          SELECT id FROM categories WHERE parent_id = ?
          UNION ALL
          SELECT c.id FROM categories c
          INNER JOIN descendants d ON c.parent_id = d.id
        )
        UPDATE categories
        SET depth = depth + ?, updated_at = ?
        WHERE id IN (SELECT id FROM descendants)
        ''',
        variables: [
          Variable.withString(categoryId),
          Variable.withInt(depthDelta),
          Variable.withInt(updatedAt.toUtc().millisecondsSinceEpoch),
        ],
        updates: {categories},
      );
    }
  }

  /// Reactive stream trigger emitting whenever any rollup-relevant table changes.
  Stream<void> watchRollupChanges() {
    return customSelect(
      'SELECT 1',
      readsFrom: {
        categories,
        ledgerEntries,
        assetLotsOrPositions,
        assets,
        fxRates,
      },
    ).watch().map((_) {});
  }

  Future<List<CategoryRow>> fetchTargets({
    String? categoryId,
    String? parentId,
    bool rootsOnly = false,
    bool includeArchived = false,
  }) {
    final query = select(categories)
      ..orderBy([
        (t) => OrderingTerm.asc(t.sortOrder),
        (t) => OrderingTerm.asc(t.name),
      ]);

    if (categoryId != null) {
      query.where((t) => t.id.equals(categoryId));
    } else if (rootsOnly) {
      query.where((t) => t.parentId.isNull());
    } else if (parentId != null) {
      query.where((t) => t.parentId.equals(parentId));
    }

    if (!includeArchived && categoryId == null) {
      query.where((t) => t.isArchived.equals(false));
    }
    return query.get();
  }

  /// `WITH RECURSIVE` cash balance rollup grouped by `(target_id, currency)`
  /// for either a single [categoryId], all root categories (`rootsOnly: true`),
  /// or all direct children of [parentId].
  Future<List<RawCategoryCashRow>> fetchRecursiveCashTotals({
    String? categoryId,
    String? parentId,
    String? accountId,
    bool rootsOnly = false,
    bool includeArchived = false,
  }) async {
    final (:seedSql, :vars) = _buildSeedClause(
      categoryId: categoryId,
      parentId: parentId,
      rootsOnly: rootsOnly,
      includeArchived: includeArchived,
    );
    final accountClause = accountId != null ? 'WHERE le.account_id = ?' : '';

    final rows = await customSelect(
      '''
      WITH RECURSIVE tree(target_id, descendant_id) AS (
        $seedSql
        UNION ALL
        SELECT t.target_id, c.id
        FROM categories c
        INNER JOIN tree t ON c.parent_id = t.descendant_id
      )
      SELECT
        t.target_id AS target_id,
        le.currency AS currency,
        COALESCE(SUM(le.amount_minor), 0) AS cash_minor
      FROM tree t
      INNER JOIN ledger_entries le ON le.category_id = t.descendant_id
      $accountClause
      GROUP BY t.target_id, le.currency
      ''',
      variables: [
        ...vars,
        if (accountId != null) Variable.withString(accountId),
      ],
    ).get();

    return rows
        .map(
          (r) => RawCategoryCashRow(
            targetId: r.read<String>('target_id'),
            currency: r.read<String>('currency'),
            cashMinor: r.read<int>('cash_minor'),
          ),
        )
        .toList(growable: false);
  }

  /// `WITH RECURSIVE` investment positions rollup returning exact `Decimal`
  /// TEXT fields and integer minor-unit cost basis/realized P/L/dividends.
  Future<List<RawCategoryPositionRow>> fetchRecursivePositions({
    String? categoryId,
    String? parentId,
    String? accountId,
    bool rootsOnly = false,
    bool includeArchived = false,
  }) async {
    final (:seedSql, :vars) = _buildSeedClause(
      categoryId: categoryId,
      parentId: parentId,
      rootsOnly: rootsOnly,
      includeArchived: includeArchived,
    );
    final accountClause = accountId != null ? 'WHERE p.account_id = ?' : '';

    final rows = await customSelect(
      '''
      WITH RECURSIVE tree(target_id, descendant_id) AS (
        $seedSql
        UNION ALL
        SELECT t.target_id, c.id
        FROM categories c
        INNER JOIN tree t ON c.parent_id = t.descendant_id
      )
      SELECT
        t.target_id AS target_id,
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
      $accountClause
      ''',
      variables: [
        ...vars,
        if (accountId != null) Variable.withString(accountId),
      ],
    ).get();

    return rows
        .map(
          (r) => RawCategoryPositionRow(
            targetId: r.read<String>('target_id'),
            positionCurrency: r.read<String>('position_currency'),
            unitsHeld: Decimal.parse(r.read<String>('units_held')),
            totalCostBasisMinor: r.read<int>('total_cost_basis_minor'),
            realizedPlMinor: r.read<int>('realized_pl_minor'),
            totalDividendsMinor: r.read<int>('total_dividends_minor'),
            assetCurrency: r.read<String>('asset_currency'),
            lastPrice: Decimal.parse(r.read<String>('last_price')),
          ),
        )
        .toList(growable: false);
  }

  Future<List<FxRateRow>> fetchAllFxRates() {
    return select(fxRates).get();
  }

  /// `WITH RECURSIVE` monthly outflow totals grouped by `(target_id, currency)`
  /// for the specified UTC `[from, to)` window.
  Future<List<RawCategoryCashRow>> fetchRecursiveMonthlyOutflows({
    required DateTime from,
    required DateTime to,
    String? categoryId,
    String? parentId,
    String? accountId,
    bool rootsOnly = false,
    bool includeArchived = false,
  }) async {
    final (:seedSql, :vars) = _buildSeedClause(
      categoryId: categoryId,
      parentId: parentId,
      rootsOnly: rootsOnly,
      includeArchived: includeArchived,
    );
    final fromMillis = from.toUtc().millisecondsSinceEpoch;
    final toMillis = to.toUtc().millisecondsSinceEpoch;
    final accountClause = accountId != null ? 'AND le.account_id = ?' : '';

    final rows = await customSelect(
      '''
      WITH RECURSIVE tree(target_id, descendant_id) AS (
        $seedSql
        UNION ALL
        SELECT t.target_id, c.id
        FROM categories c
        INNER JOIN tree t ON c.parent_id = t.descendant_id
      )
      SELECT
        t.target_id AS target_id,
        le.currency AS currency,
        COALESCE(SUM(ABS(le.amount_minor)), 0) AS spent_minor
      FROM tree t
      INNER JOIN ledger_entries le ON le.category_id = t.descendant_id
      INNER JOIN transactions tx ON tx.id = le.transaction_id
      WHERE le.entry_role = 'outflow'
        AND tx.occurred_at >= ?
        AND tx.occurred_at < ?
        $accountClause
      GROUP BY t.target_id, le.currency
      ''',
      variables: [
        ...vars,
        Variable.withInt(fromMillis),
        Variable.withInt(toMillis),
        if (accountId != null) Variable.withString(accountId),
      ],
    ).get();

    return rows
        .map(
          (r) => RawCategoryCashRow(
            targetId: r.read<String>('target_id'),
            currency: r.read<String>('currency'),
            cashMinor: r.read<int>('spent_minor'),
          ),
        )
        .toList(growable: false);
  }

  /// Sums descendant `monthly_budget_cap` values for target categories that do
  /// not specify their own cap directly.
  Future<Map<String, int>> fetchDescendantBudgetCapSums({
    String? categoryId,
    String? parentId,
    bool rootsOnly = false,
    bool includeArchived = false,
  }) async {
    final (:seedSql, :vars) = _buildSeedClause(
      categoryId: categoryId,
      parentId: parentId,
      rootsOnly: rootsOnly,
      includeArchived: includeArchived,
    );

    final rows = await customSelect(
      '''
      WITH RECURSIVE tree(target_id, descendant_id) AS (
        $seedSql
        UNION ALL
        SELECT t.target_id, c.id
        FROM categories c
        INNER JOIN tree t ON c.parent_id = t.descendant_id
      )
      SELECT
        t.target_id AS target_id,
        SUM(c.monthly_budget_cap) AS cap_sum
      FROM tree t
      INNER JOIN categories c ON c.id = t.descendant_id
      WHERE t.descendant_id <> t.target_id
        AND c.monthly_budget_cap IS NOT NULL
      GROUP BY t.target_id
      ''',
      variables: vars,
    ).get();

    final map = <String, int>{};
    for (final r in rows) {
      final sum = r.read<int?>('cap_sum');
      if (sum != null) map[r.read<String>('target_id')] = sum;
    }
    return map;
  }

  /// Resolves account-level cash (Buying Power) across distinct investment
  /// accounts referenced by positions under each target folder.
  Future<List<RawCategoryCashRow>> fetchLinkedAccountCashTotals({
    String? categoryId,
    String? parentId,
    String? accountId,
    bool rootsOnly = false,
    bool includeArchived = false,
  }) async {
    final (:seedSql, :vars) = _buildSeedClause(
      categoryId: categoryId,
      parentId: parentId,
      rootsOnly: rootsOnly,
      includeArchived: includeArchived,
    );
    final accountClause = accountId != null ? 'AND a.id = ?' : '';

    final rows = await customSelect(
      '''
      WITH RECURSIVE tree(target_id, descendant_id) AS (
        $seedSql
        UNION ALL
        SELECT t.target_id, c.id
        FROM categories c
        INNER JOIN tree t ON c.parent_id = t.descendant_id
      ),
      linked_accounts AS (
        SELECT DISTINCT t.target_id AS target_id, p.account_id AS account_id
        FROM tree t
        INNER JOIN asset_lots_or_positions p ON p.category_id = t.descendant_id
      ),
      account_balances AS (
        SELECT a.id AS account_id, a.currency AS currency, COALESCE(SUM(le.amount_minor), 0) AS cash_minor
        FROM accounts a
        LEFT JOIN ledger_entries le ON le.account_id = a.id
        WHERE a.account_type = 'investment' $accountClause
        GROUP BY a.id
      )
      SELECT
        la.target_id AS target_id,
        ab.currency AS currency,
        COALESCE(SUM(ab.cash_minor), 0) AS cash_minor
      FROM linked_accounts la
      INNER JOIN account_balances ab ON ab.account_id = la.account_id
      GROUP BY la.target_id, ab.currency
      ''',
      variables: [
        ...vars,
        if (accountId != null) Variable.withString(accountId),
      ],
    ).get();

    return rows
        .map(
          (r) => RawCategoryCashRow(
            targetId: r.read<String>('target_id'),
            currency: r.read<String>('currency'),
            cashMinor: r.read<int>('cash_minor'),
          ),
        )
        .toList(growable: false);
  }

  Future<
      ({
        int children,
        int ledgerEntries,
        int positions,
        int trades,
      })> getDeletionCounts(String categoryId) async {
    final childRow = await customSelect(
      'SELECT COUNT(*) AS cnt FROM categories WHERE parent_id = ?',
      variables: [Variable.withString(categoryId)],
    ).getSingle();
    final entryRow = await customSelect(
      'SELECT COUNT(*) AS cnt FROM ledger_entries WHERE category_id = ?',
      variables: [Variable.withString(categoryId)],
    ).getSingle();
    final posRow = await customSelect(
      'SELECT COUNT(*) AS cnt FROM asset_lots_or_positions WHERE category_id = ?',
      variables: [Variable.withString(categoryId)],
    ).getSingle();
    final tradeRow = await customSelect(
      'SELECT COUNT(*) AS cnt FROM asset_trade_records WHERE category_id = ?',
      variables: [Variable.withString(categoryId)],
    ).getSingle();

    return (
      children: childRow.read<int>('cnt'),
      ledgerEntries: entryRow.read<int>('cnt'),
      positions: posRow.read<int>('cnt'),
      trades: tradeRow.read<int>('cnt'),
    );
  }

  /// Atomically reassigns children, ledger entries, templates, and positions,
  /// then deletes [categoryId]. Must be called inside a transaction.
  Future<void> executeSafeDelete({
    required String categoryId,
    required String? targetParentId,
    required int targetChildDepth,
    required bool toUncategorized,
    required DateTime now,
  }) async {
    final directChildren = await (select(categories)
          ..where((t) => t.parentId.equals(categoryId)))
        .get();
    for (final child in directChildren) {
      await moveCategorySubtree(
        categoryId: child.id,
        newParentId: targetParentId,
        newDepth: targetChildDepth,
        updatedAt: now,
      );
    }

    if (toUncategorized) {
      await customUpdate(
        'UPDATE ledger_entries SET category_id = NULL WHERE category_id = ?',
        variables: [Variable.withString(categoryId)],
        updates: {ledgerEntries},
      );
      await (delete(splitTemplateItems)
            ..where((t) => t.categoryId.equals(categoryId)))
          .go();
    } else {
      final destId = targetParentId!;
      await customUpdate(
        'UPDATE ledger_entries SET category_id = ? WHERE category_id = ?',
        variables: [Variable.withString(destId), Variable.withString(categoryId)],
        updates: {ledgerEntries},
      );
      final templateItems = await (select(splitTemplateItems)
            ..where((t) => t.categoryId.equals(categoryId)))
          .get();
      for (final item in templateItems) {
        final existingDestItem = await (select(splitTemplateItems)
              ..where(
                (t) =>
                    t.templateId.equals(item.templateId) &
                    t.categoryId.equals(destId),
              ))
            .getSingleOrNull();
        if (existingDestItem == null) {
          await (update(splitTemplateItems)
                ..where((t) => t.id.equals(item.id)))
              .write(SplitTemplateItemsCompanion(categoryId: Value(destId)));
        } else {
          await (update(splitTemplateItems)
                ..where((t) => t.id.equals(existingDestItem.id)))
              .write(
            SplitTemplateItemsCompanion(
              allocationBps:
                  Value(existingDestItem.allocationBps + item.allocationBps),
            ),
          );
          await (delete(splitTemplateItems)
                ..where((t) => t.id.equals(item.id)))
              .go();
        }
      }

      final positions = await (select(assetLotsOrPositions)
            ..where((t) => t.categoryId.equals(categoryId)))
          .get();
      for (final pos in positions) {
        final conflict = await (select(assetLotsOrPositions)
              ..where(
                (t) =>
                    t.accountId.equals(pos.accountId) &
                    t.categoryId.equals(destId) &
                    t.assetId.equals(pos.assetId),
              ))
            .getSingleOrNull();

        if (conflict == null) {
          await (update(assetTradeRecords)
                ..where((t) => t.positionId.equals(pos.id)))
              .write(AssetTradeRecordsCompanion(categoryId: Value(destId)));
          await (update(assetLotsOrPositions)
                ..where((t) => t.id.equals(pos.id)))
              .write(
            AssetLotsOrPositionsCompanion(
              categoryId: Value(destId),
              updatedAt: Value(now),
            ),
          );
        } else {
          await (update(assetTradeRecords)
                ..where((t) => t.positionId.equals(pos.id)))
              .write(
            AssetTradeRecordsCompanion(
              positionId: Value(conflict.id),
              categoryId: Value(destId),
            ),
          );
          await (delete(assetLotsOrPositions)
                ..where((t) => t.id.equals(pos.id)))
              .go();

          final trades = await (select(assetTradeRecords)
                ..where((t) => t.positionId.equals(conflict.id))
                ..orderBy([
                  (t) => OrderingTerm.asc(t.executedAt),
                  (t) => OrderingTerm.asc(t.id),
                ]))
              .get();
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
            throw StateError(
              'Merged trade replay caused negative holdings on position ${conflict.id}.',
            );
          }
          for (final upd in replay.recordUpdates) {
            await (update(assetTradeRecords)
                  ..where((t) => t.id.equals(upd.id)))
                .write(
              AssetTradeRecordsCompanion(
                costBasisDeltaMinor: Value(upd.costBasisDeltaMinor),
                realizedPlMinor: Value(upd.realizedPlMinor),
              ),
            );
          }
          await (update(assetLotsOrPositions)
                ..where((t) => t.id.equals(conflict.id)))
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
      }
    }

    await (delete(categories)..where((t) => t.id.equals(categoryId))).go();
  }

  Stream<List<QueryRow>> watchAggregatedFolderLedgerRows(
    String categoryId, {
    int limit = 100,
  }) {
    return customSelect(
      '''
      WITH RECURSIVE tree(descendant_id) AS (
        SELECT id FROM categories WHERE id = ?
        UNION ALL
        SELECT c.id FROM categories c
        INNER JOIN tree t ON c.parent_id = t.descendant_id
      )
      SELECT
        le.id AS entry_id,
        le.transaction_id AS entry_transaction_id,
        le.account_id AS entry_account_id,
        le.category_id AS entry_category_id,
        le.entry_role AS entry_role,
        le.amount_minor AS entry_amount_minor,
        le.currency AS entry_currency,
        le.fx_rate_to_base AS entry_fx_rate_to_base,
        le.memo AS entry_memo,
        le.created_at AS entry_created_at,
        tx.tx_type AS tx_type,
        tx.occurred_at AS tx_occurred_at,
        tx.description AS tx_description,
        a.name AS account_name,
        c.name AS category_name
      FROM tree t
      INNER JOIN ledger_entries le ON le.category_id = t.descendant_id
      INNER JOIN transactions tx ON tx.id = le.transaction_id
      INNER JOIN accounts a ON a.id = le.account_id
      INNER JOIN categories c ON c.id = le.category_id
      ORDER BY tx.occurred_at DESC, tx.created_at DESC, le.created_at ASC
      LIMIT ?
      ''',
      variables: [
        Variable.withString(categoryId),
        Variable.withInt(limit),
      ],
      readsFrom: {categories, ledgerEntries, transactions, accounts},
    ).watch();
  }

  Stream<List<CategoryRow>> watchFrequentExpenseCategories({int limit = 6}) {
    return customSelect(
      '''
      SELECT c.*
      FROM categories c
      LEFT JOIN ledger_entries le
        ON le.category_id = c.id AND le.entry_role = 'outflow'
      LEFT JOIN transactions tx ON tx.id = le.transaction_id
      WHERE c.category_type = 'expense' AND c.is_archived = 0
      GROUP BY c.id
      ORDER BY
        COUNT(le.id) DESC,
        COALESCE(MAX(tx.occurred_at), 0) DESC,
        c.depth DESC,
        c.sort_order ASC,
        c.name ASC
      LIMIT ?
      ''',
      variables: [Variable.withInt(limit)],
      readsFrom: {categories, ledgerEntries, transactions},
    ).watch().map(
          (rows) => rows.map((r) => categories.map(r.data)).toList(growable: false),
        );
  }

  ({String seedSql, List<Variable<Object>> vars}) _buildSeedClause({
    String? categoryId,
    String? parentId,
    required bool rootsOnly,
    required bool includeArchived,
  }) {
    final archivedFilter = includeArchived ? '' : 'AND is_archived = 0';
    if (categoryId != null) {
      return (
        seedSql: 'SELECT id AS target_id, id AS descendant_id '
            'FROM categories WHERE id = ?',
        vars: [Variable.withString(categoryId)],
      );
    }
    if (rootsOnly) {
      return (
        seedSql: 'SELECT id AS target_id, id AS descendant_id '
            'FROM categories WHERE parent_id IS NULL $archivedFilter',
        vars: const [],
      );
    }
    if (parentId != null) {
      return (
        seedSql: 'SELECT id AS target_id, id AS descendant_id '
            'FROM categories WHERE parent_id = ? $archivedFilter',
        vars: [Variable.withString(parentId)],
      );
    }
    return (
      seedSql: 'SELECT id AS target_id, id AS descendant_id '
          'FROM categories WHERE 1 = 1 $archivedFilter',
      vars: const [],
    );
  }
}
