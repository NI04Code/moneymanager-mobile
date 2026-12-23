import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';

/// Physical or digital cash containers (Bank BCA, GoPay, Stockbit RDN,
/// Moomoo Cash, Cash Wallet). Strictly decoupled from [Categories].
@DataClassName('AccountRow')
class Accounts extends Table {
  @override
  String get tableName => 'accounts';

  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 100)();

  /// Strictly segregated workspace type: 'daily' or 'investment'.
  TextColumn get accountType => text()();

  /// Descriptive classification: 'bank', 'e_wallet', 'credit_card', 'cash',
  /// 'brokerage', or 'other'.
  TextColumn get subtype => text().withDefault(const Constant('other'))();

  /// Uppercase ISO 4217 code (e.g., 'IDR', 'USD', 'SGD').
  TextColumn get currency => text().withLength(min: 3, max: 6)();

  TextColumn get icon => text().nullable()();
  TextColumn get colorHex => text().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  IntColumn get createdAt => integer().map(const EpochMillisConverter())();
  IntColumn get updatedAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        "CHECK (account_type IN ('daily', 'investment'))",
        "CHECK (subtype IN ('bank', 'e_wallet', 'credit_card', 'cash', 'brokerage', 'other'))",
        'CHECK (length(trim(currency)) >= 3)',
      ];
}
