import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/tables/accounts_table.dart';
import 'package:moneymanager_mobile/core/database/tables/ledger_entries_table.dart';

part 'account_dao.g.dart';

@DriftAccessor(tables: [Accounts, LedgerEntries])
class AccountDao extends DatabaseAccessor<AppDatabase> with _$AccountDaoMixin {
  AccountDao(super.attachedDatabase);

  Stream<List<({AccountRow account, int cashBalanceMinor})>>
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
      readsFrom: {accounts, ledgerEntries},
    ).watch().map((rows) {
      return rows.map((row) {
        final account = accounts.map(row.data);
        final balance = row.read<int>('cash_balance_minor');
        return (account: account, cashBalanceMinor: balance);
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
