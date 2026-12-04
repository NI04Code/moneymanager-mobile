import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/tables/asset_positions_table.dart';
import 'package:moneymanager_mobile/core/database/tables/assets_table.dart';
import 'package:moneymanager_mobile/core/database/tables/categories_table.dart';
import 'package:moneymanager_mobile/core/database/tables/fx_rates_table.dart';
import 'package:moneymanager_mobile/core/database/tables/ledger_entries_table.dart';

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
    Categories,
    LedgerEntries,
    AssetLotsOrPositions,
    Assets,
    FxRates,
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
        le.currency AS currency,
        COALESCE(SUM(le.amount_minor), 0) AS cash_minor
      FROM tree t
      INNER JOIN ledger_entries le ON le.category_id = t.descendant_id
      GROUP BY t.target_id, le.currency
      ''',
      variables: vars,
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
      variables: vars,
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
