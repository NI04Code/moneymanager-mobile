import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';

/// Emits an initial event on listen and re-emits whenever any table in [tables]
/// commits a mutation in SQLite.
///
/// Uses [DatabaseConnectionUser.tableUpdates] instead of a dummy
/// `customSelect('SELECT 1', readsFrom: ...)` because Drift caches custom
/// streams by SQL string + variables alone; multiple dummy `SELECT 1` watchers
/// would otherwise share the first subscriber's `readsFrom` table set.
Stream<void> watchTablesTrigger(
  DatabaseAccessor<AppDatabase> dao,
  Iterable<ResultSetImplementation<HasResultSet, dynamic>> tables,
) async* {
  yield null;
  yield* dao.attachedDatabase
      .tableUpdates(TableUpdateQuery.onAllTables(tables))
      .map((_) {});
}
