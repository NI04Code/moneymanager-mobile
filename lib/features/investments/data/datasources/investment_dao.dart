import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/reactive_watch.dart';
import 'package:moneymanager_mobile/core/database/tables/accounts_table.dart';
import 'package:moneymanager_mobile/core/database/tables/asset_positions_table.dart';
import 'package:moneymanager_mobile/core/database/tables/assets_table.dart';
import 'package:moneymanager_mobile/core/database/tables/categories_table.dart';
import 'package:moneymanager_mobile/core/database/tables/fx_rates_table.dart';
import 'package:moneymanager_mobile/core/database/tables/ledger_entries_table.dart';

part 'investment_dao.g.dart';

class RawHoldingQueryRow {
  const RawHoldingQueryRow({
    required this.position,
    required this.asset,
    required this.accountName,
    required this.categoryName,
    required this.uninvestedCashMinor,
    int? principalInvestedMinor,
  }) : principalInvestedMinor = principalInvestedMinor;

  final AssetPositionRow position;
  final AssetRow asset;
  final String accountName;
  final String categoryName;
  final int uninvestedCashMinor;
  final int? principalInvestedMinor;
}

@DriftAccessor(
  tables: [
    Assets,
    AssetLotsOrPositions,
    AssetTradeRecords,
    Accounts,
    Categories,
    LedgerEntries,
    FxRates,
  ],
)
class InvestmentDao extends DatabaseAccessor<AppDatabase>
    with _$InvestmentDaoMixin {
  InvestmentDao(super.attachedDatabase);

  Stream<List<AssetRow>> watchAllAssets() {
    return (select(assets)..orderBy([(t) => OrderingTerm.asc(t.ticker)]))
        .watch();
  }

  Future<AssetRow?> getAssetById(String id) {
    return (select(assets)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<AssetRow?> getAssetByTicker(String ticker) {
    return (select(assets)..where((t) => t.ticker.equals(ticker)))
        .getSingleOrNull();
  }

  Future<void> insertAsset(AssetsCompanion entry) {
    return into(assets).insert(entry);
  }

  Future<int> updateAssetById(String id, AssetsCompanion companion) {
    return (update(assets)..where((t) => t.id.equals(id))).write(companion);
  }

  Future<int> deleteAssetById(String id) {
    return (delete(assets)..where((t) => t.id.equals(id))).go();
  }

  Stream<void> watchAssetUsageChanges() {
    return watchTablesTrigger(this, {
      assets,
      assetLotsOrPositions,
      assetTradeRecords,
      attachedDatabase.recurringWorkflowSteps,
    });
  }

  Future<Map<String, ({int positions, int trades, int recurring})>>
      fetchAllAssetUsageCounts() async {
    final rows = await customSelect(
      '''
      SELECT asset_id, COUNT(*) AS pos_cnt, 0 AS trade_cnt, 0 AS rec_cnt
      FROM asset_lots_or_positions
      GROUP BY asset_id
      UNION ALL
      SELECT asset_id, 0 AS pos_cnt, COUNT(*) AS trade_cnt, 0 AS rec_cnt
      FROM asset_trade_records
      GROUP BY asset_id
      UNION ALL
      SELECT asset_id, 0 AS pos_cnt, 0 AS trade_cnt, COUNT(*) AS rec_cnt
      FROM recurring_workflow_steps
      WHERE asset_id IS NOT NULL
      GROUP BY asset_id
      ''',
    ).get();

    final map = <String, ({int positions, int trades, int recurring})>{};
    for (final row in rows) {
      final assetId = row.read<String>('asset_id');
      final prev = map[assetId] ?? (positions: 0, trades: 0, recurring: 0);
      map[assetId] = (
        positions: prev.positions + row.read<int>('pos_cnt'),
        trades: prev.trades + row.read<int>('trade_cnt'),
        recurring: prev.recurring + row.read<int>('rec_cnt'),
      );
    }
    return map;
  }

  Future<({int positions, int trades, int recurring})> inspectAssetUsage(
    String assetId,
  ) async {
    final row = await customSelect(
      '''
      SELECT
        (SELECT COUNT(*) FROM asset_lots_or_positions WHERE asset_id = ?) AS pos_cnt,
        (SELECT COUNT(*) FROM asset_trade_records WHERE asset_id = ?) AS trade_cnt,
        (SELECT COUNT(*) FROM recurring_workflow_steps WHERE asset_id = ?) AS rec_cnt
      ''',
      variables: [
        Variable.withString(assetId),
        Variable.withString(assetId),
        Variable.withString(assetId),
      ],
    ).getSingle();
    return (
      positions: row.read<int>('pos_cnt'),
      trades: row.read<int>('trade_cnt'),
      recurring: row.read<int>('rec_cnt'),
    );
  }

  Future<AssetPositionRow?> getPosition({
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

  Stream<List<AssetTradeRecordRow>> watchTradesForPosition(String positionId) {
    return (select(assetTradeRecords)
          ..where((t) => t.positionId.equals(positionId))
          ..orderBy([(t) => OrderingTerm.desc(t.executedAt)]))
        .watch();
  }

  Stream<void> watchHoldingsChanges() {
    return watchTablesTrigger(this, {
      assetLotsOrPositions,
      assets,
      accounts,
      categories,
      ledgerEntries,
      attachedDatabase.transactions,
      assetTradeRecords,
      fxRates,
    });
  }

  Future<List<RawHoldingQueryRow>> fetchHoldingsInCategorySubtree({
    required String categoryId,
    required bool includeClosedPositions,
  }) async {
    final closedClause =
        includeClosedPositions ? '' : "AND p.units_held <> '0'";

    final rows = await customSelect(
      '''
      WITH RECURSIVE descendants(id) AS (
        SELECT id FROM categories WHERE id = ?
        UNION ALL
        SELECT c.id FROM categories c
        INNER JOIN descendants d ON c.parent_id = d.id
      ),
      bucket_cash AS (
        SELECT
          le.account_id,
          le.category_id,
          COALESCE(SUM(le.amount_minor), 0) AS cash_minor
        FROM ledger_entries le
        INNER JOIN descendants d ON le.category_id = d.id
        GROUP BY le.account_id, le.category_id
      )
      SELECT
        p.id AS pos_id,
        p.account_id AS pos_account_id,
        p.category_id AS pos_category_id,
        p.asset_id AS pos_asset_id,
        p.units_held AS pos_units_held,
        p.total_cost_basis_minor AS pos_total_cost_basis_minor,
        p.realized_pl_minor AS pos_realized_pl_minor,
        p.total_dividends_minor AS pos_total_dividends_minor,
        p.currency AS pos_currency,
        p.updated_at AS pos_updated_at,
        a.id AS asset_id,
        a.ticker AS asset_ticker,
        a.name AS asset_name,
        a.asset_class AS asset_class,
        a.currency AS asset_currency,
        a.price_source AS asset_price_source,
        a.external_id AS asset_external_id,
        a.last_price AS asset_last_price,
        a.last_price_at AS asset_last_price_at,
        a.is_manual_override AS asset_is_manual_override,
        a.unit_label AS asset_unit_label,
        a.interest_rate_bps AS asset_interest_rate_bps,
        a.maturity_date AS asset_maturity_date,
        a.created_at AS asset_created_at,
        a.updated_at AS asset_updated_at,
        acc.name AS account_name,
        cat.name AS category_name,
        COALESCE(bc.cash_minor, 0) AS uninvested_cash_minor
      FROM asset_lots_or_positions p
      INNER JOIN descendants d ON p.category_id = d.id
      INNER JOIN assets a ON a.id = p.asset_id
      INNER JOIN accounts acc ON acc.id = p.account_id
      INNER JOIN categories cat ON cat.id = p.category_id
      LEFT JOIN bucket_cash bc
        ON bc.account_id = p.account_id AND bc.category_id = p.category_id
      WHERE 1 = 1 $closedClause
      ORDER BY acc.sort_order ASC, a.ticker ASC
      ''',
      variables: [Variable.withString(categoryId)],
    ).get();

    return rows.map((r) {
      final lastPriceAtRaw = r.readNullable<int>('asset_last_price_at');
      final maturityDateRaw = r.readNullable<int>('asset_maturity_date');
      final position = AssetPositionRow(
        id: r.read<String>('pos_id'),
        accountId: r.read<String>('pos_account_id'),
        categoryId: r.read<String>('pos_category_id'),
        assetId: r.read<String>('pos_asset_id'),
        unitsHeld: Decimal.parse(r.read<String>('pos_units_held')),
        totalCostBasisMinor: r.read<int>('pos_total_cost_basis_minor'),
        realizedPlMinor: r.read<int>('pos_realized_pl_minor'),
        totalDividendsMinor: r.read<int>('pos_total_dividends_minor'),
        currency: r.read<String>('pos_currency'),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          r.read<int>('pos_updated_at'),
          isUtc: true,
        ),
      );

      final asset = AssetRow(
        id: r.read<String>('asset_id'),
        ticker: r.read<String>('asset_ticker'),
        name: r.read<String>('asset_name'),
        assetClass: r.read<String>('asset_class'),
        currency: r.read<String>('asset_currency'),
        priceSource: r.read<String>('asset_price_source'),
        externalId: r.readNullable<String>('asset_external_id'),
        lastPrice: Decimal.parse(r.read<String>('asset_last_price')),
        lastPriceAt: lastPriceAtRaw == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(lastPriceAtRaw, isUtc: true),
        isManualOverride: r.read<int>('asset_is_manual_override') != 0,
        unitLabel: r.readNullable<String>('asset_unit_label'),
        interestRateBps: r.readNullable<int>('asset_interest_rate_bps'),
        maturityDate: maturityDateRaw == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(maturityDateRaw, isUtc: true),
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          r.read<int>('asset_created_at'),
          isUtc: true,
        ),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          r.read<int>('asset_updated_at'),
          isUtc: true,
        ),
      );

      return RawHoldingQueryRow(
        position: position,
        asset: asset,
        accountName: r.read<String>('account_name'),
        categoryName: r.read<String>('category_name'),
        uninvestedCashMinor: r.read<int>('uninvested_cash_minor'),
      );
    }).toList(growable: false);
  }

  Future<List<FxRateRow>> fetchAllFxRates() {
    return select(fxRates).get();
  }
}
