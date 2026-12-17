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

  Future<
      ({
        int cashBalanceMinor,
        int ledgerEntryCount,
        int transactionCount,
        int crossAccountTransferCount,
        int openPositionCount,
        int positionRowCount,
        int tradeRecordCount,
        int recurringStepCount,
      })> inspectAccountDeletionImpact(String id) async {
    final leRow = await customSelect(
      '''
      SELECT
        COALESCE(SUM(amount_minor), 0) AS cash_balance_minor,
        COUNT(*) AS entry_count,
        COUNT(DISTINCT transaction_id) AS tx_count
      FROM ledger_entries
      WHERE account_id = ?
      ''',
      variables: [Variable.withString(id)],
    ).getSingle();

    final crossRow = await customSelect(
      '''
      SELECT COUNT(DISTINCT le.transaction_id) AS cross_cnt
      FROM ledger_entries le
      INNER JOIN ledger_entries other
        ON other.transaction_id = le.transaction_id
        AND other.account_id <> le.account_id
      WHERE le.account_id = ?
      ''',
      variables: [Variable.withString(id)],
    ).getSingle();

    final posRows = await customSelect(
      '''
      SELECT units_held
      FROM asset_lots_or_positions
      WHERE account_id = ?
      ''',
      variables: [Variable.withString(id)],
    ).get();
    var openPosCount = 0;
    for (final p in posRows) {
      if (Decimal.parse(p.read<String>('units_held')) > Decimal.zero) {
        openPosCount++;
      }
    }

    final tradeRow = await customSelect(
      'SELECT COUNT(*) AS cnt FROM asset_trade_records WHERE account_id = ?',
      variables: [Variable.withString(id)],
    ).getSingle();

    final recRow = await customSelect(
      '''
      SELECT COUNT(*) AS cnt
      FROM recurring_workflow_steps
      WHERE account_id = ? OR to_account_id = ?
      ''',
      variables: [Variable.withString(id), Variable.withString(id)],
    ).getSingle();

    return (
      cashBalanceMinor: leRow.read<int>('cash_balance_minor'),
      ledgerEntryCount: leRow.read<int>('entry_count'),
      transactionCount: leRow.read<int>('tx_count'),
      crossAccountTransferCount: crossRow.read<int>('cross_cnt'),
      openPositionCount: openPosCount,
      positionRowCount: posRows.length,
      tradeRecordCount: tradeRow.read<int>('cnt'),
      recurringStepCount: recRow.read<int>('cnt'),
    );
  }

  Future<int> _pauseReferencingWorkflows(String accountId, DateTime now) async {
    final activeRows = await customSelect(
      '''
      SELECT DISTINCT rw.id AS id
      FROM recurring_workflows rw
      INNER JOIN recurring_workflow_steps rws ON rws.workflow_id = rw.id
      WHERE rw.is_active = 1
        AND (rws.account_id = ? OR rws.to_account_id = ?)
      ''',
      variables: [Variable.withString(accountId), Variable.withString(accountId)],
    ).get();
    if (activeRows.isEmpty) return 0;

    final ids =
        activeRows.map((r) => r.read<String>('id')).toList(growable: false);
    await (update(attachedDatabase.recurringWorkflows)
          ..where((t) => t.id.isIn(ids)))
        .write(
      RecurringWorkflowsCompanion(
        isActive: const Value(false),
        updatedAt: Value(now),
      ),
    );
    return ids.length;
  }

  Future<int> archiveAccountAtomically(String id) {
    return transaction(() async {
      final now = DateTime.now().toUtc();
      final paused = await _pauseReferencingWorkflows(id, now);
      await (update(accounts)..where((t) => t.id.equals(id))).write(
        AccountsCompanion(
          isArchived: const Value(true),
          updatedAt: Value(now),
        ),
      );
      attachedDatabase.markTablesUpdated({
        accounts,
        attachedDatabase.recurringWorkflows,
      });
      return paused;
    });
  }

  Future<int> deleteAccountAtomically({
    required String id,
    required bool deleteHistory,
  }) {
    return transaction(() async {
      final now = DateTime.now().toUtc();
      final paused = await _pauseReferencingWorkflows(id, now);

      if (deleteHistory) {
        final txRows = await customSelect(
          'SELECT DISTINCT transaction_id FROM ledger_entries WHERE account_id = ?',
          variables: [Variable.withString(id)],
        ).get();
        final txIds = txRows
            .map((r) => r.read<String>('transaction_id'))
            .toList(growable: false);

        await (delete(attachedDatabase.assetTradeRecords)
              ..where((t) => t.accountId.equals(id)))
            .go();
        await (delete(assetLotsOrPositions)
              ..where((t) => t.accountId.equals(id)))
            .go();

        for (var i = 0; i < txIds.length; i += 400) {
          final chunk = txIds.sublist(
            i,
            i + 400 > txIds.length ? txIds.length : i + 400,
          );
          await (delete(ledgerEntries)..where((t) => t.transactionId.isIn(chunk)))
              .go();
          await (delete(attachedDatabase.transactions)
                ..where((t) => t.id.isIn(chunk)))
              .go();
        }
      }

      await (update(attachedDatabase.recurringWorkflowSteps)
            ..where((t) => t.accountId.equals(id)))
          .write(const RecurringWorkflowStepsCompanion(accountId: Value(null)));
      await (update(attachedDatabase.recurringWorkflowSteps)
            ..where((t) => t.toAccountId.equals(id)))
          .write(
        const RecurringWorkflowStepsCompanion(toAccountId: Value(null)),
      );
      await (update(attachedDatabase.splitTemplates)
            ..where((t) => t.defaultAccountId.equals(id)))
          .write(const SplitTemplatesCompanion(defaultAccountId: Value(null)));
      await (delete(accounts)..where((t) => t.id.equals(id))).go();

      attachedDatabase.markTablesUpdated({
        accounts,
        ledgerEntries,
        attachedDatabase.transactions,
        assetLotsOrPositions,
        attachedDatabase.assetTradeRecords,
        attachedDatabase.recurringWorkflows,
        attachedDatabase.recurringWorkflowSteps,
        attachedDatabase.splitTemplates,
      });
      return paused;
    });
  }
}
