import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';

/// Infinite nested category tree via adjacency list (`parent_id`).
///
/// Root categories (`parent_id IS NULL`) define `category_type`:
/// `'expense'`, `'savings'`, or `'investment'`. Child categories must inherit
/// their root ancestor's `category_type` (enforced via SQLite triggers and
/// domain validation).
@DataClassName('CategoryRow')
class Categories extends Table {
  @override
  String get tableName => 'categories';

  TextColumn get id => text()();

  TextColumn get parentId => text()
      .nullable()
      .references(Categories, #id, onDelete: KeyAction.restrict)();

  TextColumn get name => text().withLength(min: 1, max: 100)();

  /// One of: 'expense', 'savings', 'investment'.
  TextColumn get categoryType => text()();

  IntColumn get depth => integer().withDefault(const Constant(0))();
  TextColumn get icon => text().nullable()();
  TextColumn get colorHex => text().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get monthlyBudgetCapMinor =>
      integer().named('monthly_budget_cap').nullable()();
  TextColumn get budgetCapCurrency =>
      text().withDefault(const Constant('IDR'))();

  IntColumn get createdAt => integer().map(const EpochMillisConverter())();
  IntColumn get updatedAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        "CHECK (category_type IN ('expense', 'savings', 'investment'))",
        'CHECK (depth >= 0)',
        'CHECK (parent_id IS NULL OR parent_id <> id)',
        "CHECK (monthly_budget_cap IS NULL OR (parent_id IS NULL AND category_type = 'expense'))",
      ];
}
