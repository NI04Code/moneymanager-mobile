import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';
import 'package:moneymanager_mobile/core/database/tables/accounts_table.dart';
import 'package:moneymanager_mobile/core/database/tables/categories_table.dart';

/// Saved payday/deposit split templates (e.g., Salary -> 50% Expense,
/// 20% Emergency Fund, 30% Investments).
@DataClassName('SplitTemplateRow')
class SplitTemplates extends Table {
  @override
  String get tableName => 'split_templates';

  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 100)();

  TextColumn get defaultAccountId => text()
      .nullable()
      .references(Accounts, #id, onDelete: KeyAction.setNull)();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get createdAt => integer().map(const EpochMillisConverter())();
  IntColumn get updatedAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Percentage allocation rows belonging to a [SplitTemplates] header.
///
/// Percentages are stored as integer **basis points** (`10000` = `100.00%`) to
/// avoid floating-point drift; allocations sum to 10000 across a template.
@DataClassName('SplitTemplateItemRow')
class SplitTemplateItems extends Table {
  @override
  String get tableName => 'split_template_items';

  TextColumn get id => text()();

  TextColumn get templateId => text()
      .references(SplitTemplates, #id, onDelete: KeyAction.cascade)();

  TextColumn get categoryId => text()
      .references(Categories, #id, onDelete: KeyAction.restrict)();

  /// Basis points in `(0, 10000]` (e.g., `2550` = `25.50%`).
  IntColumn get allocationBps => integer()();

  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        'UNIQUE (template_id, category_id)',
        'CHECK (allocation_bps > 0 AND allocation_bps <= 10000)',
      ];
}
