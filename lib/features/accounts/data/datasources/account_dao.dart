import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/tables/accounts_table.dart';
import 'package:moneymanager_mobile/core/database/tables/asset_positions_table.dart';
import 'package:moneymanager_mobile/core/database/tables/assets_table.dart';
import 'package:moneymanager_mobile/core/database/tables/fx_rates_table.dart';
import 'package:moneymanager_mobile/core/database/tables/ledger_entries_table.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';

part 'account_dao.g.dart';

@DriftAccessor(
  tables: [Accounts, LedgerEntries, AssetLotsOrPositions, Assets, FxRates],
)
class AccountDao extends DatabaseAccessor<AppDatabase> with _$AccountDaoMixin {
  AccountDao(super.attachedDatabase);

  Stream<
      List<
          ({
            AccountRow account,
            int cashBalanceMinor,
            int investedAssetsMinor,
            int investedCostBasisMinor,
          })>>
      watchAccountsWithBalances({bool includeArchived = false}) {
    final whereClause = includeArchived ? '' : 'WHERE a.is_archived = 0';
    final query = '''
      SELECT
        a.*,
        COALESCE(SUM(le.amount_minor), 0) AS cash_balance_minor
      FROM accounts a
      LEFT JOIN ledger_entries le ON le.account_id = a.id
      $whereClause
      GROUP BY a.id
      ORDER BY a.sort_order ASC, a.name ASC
    ''';

    return customSelect(
      query,
      readsFrom: {accounts, ledgerEntries, assetLotsOrPositions, assets, fxRates},
    ).watch().asyncMap((rows) async {
      final posRows = await customSelect(
        '''
        SELECT
          p.account_id AS account_id,
          p.currency AS position_currency,
          p.units_held AS units_held,
          p.total_cost_basis_minor AS total_cost_basis_minor,
          a.currency AS asset_currency,
          a.last_price AS last_price
        FROM asset_lots_or_positions p
        INNER JOIN assets a ON a.id = p.asset_id
        ''',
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

      final investedByAcc = <String, int>{};
      final basisByAcc = <String, int>{};
      for (final p in posRows) {
        final accId = p.read<String>('account_id');
        final posCur = p.read<String>('position_currency');
        final units = Decimal.parse(p.read<String>('units_held'));
        final basis = p.read<int>('total_cost_basis_minor');
        final assetCur = p.read<String>('asset_currency');
        final lastPrice = Decimal.parse(p.read<String>('last_price'));

        basisByAcc[accId] = (basisByAcc[accId] ?? 0) + basis;
        if (units > Decimal.zero && lastPrice > Decimal.zero) {
          final major = units * lastPrice;
          final rate = fxTable.resolveRate(
            fromCurrency: assetCur,
            toCurrency: posCur,
          );
          if (rate != null) {
            final marketMinor = DecimalMath.decimalToMinorUnits(
              major * rate,
              posCur,
            );
            investedByAcc[accId] = (investedByAcc[accId] ?? 0) + marketMinor;
          }
        }
      }

      return rows.map((row) {
        final account = accounts.map(row.data);
        final balance = row.read<int>('cash_balance_minor');
        return (
          account: account,
          cashBalanceMinor: balance,
          investedAssetsMinor: investedByAcc[account.id] ?? 0,
          investedCostBasisMinor: basisByAcc[account.id] ?? 0,
        );
      }).toList(growable: false);
    });
  }

  Future<AccountRow?> getById(String id) {
    return (select(accounts)..where((t) => t.id.equals(id))).getSingleOrNull();
  }

  Future<void> insertAccount(AccountsCompanion entry) {
    return into(accounts).insert(entry);
  }

  Future<int> updateAccountById(String id, AccountsCompanion companion) {
    return (update(accounts)..where((t) => t.id.equals(id))).write(companion);
  }
}
