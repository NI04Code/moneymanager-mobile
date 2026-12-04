import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';

/// Key-value local preferences stored inside the SQLite database (e.g.
/// `base_currency = 'IDR'`, `last_market_sync_at`).
@DataClassName('AppSettingRow')
class AppSettings extends Table {
  @override
  String get tableName => 'app_settings';

  TextColumn get key => text()();
  TextColumn get value => text()();
  IntColumn get updatedAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {key};
}
