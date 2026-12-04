import 'package:drift/drift.dart';

/// Stores [DateTime] values deterministically as UTC epoch milliseconds
/// (`INTEGER`) for unambiguous range queries and SQLite trigger/CTE sorting.
class EpochMillisConverter extends TypeConverter<DateTime, int> {
  const EpochMillisConverter();

  @override
  DateTime fromSql(int fromDb) {
    return DateTime.fromMillisecondsSinceEpoch(fromDb, isUtc: true);
  }

  @override
  int toSql(DateTime value) {
    return value.toUtc().millisecondsSinceEpoch;
  }
}
