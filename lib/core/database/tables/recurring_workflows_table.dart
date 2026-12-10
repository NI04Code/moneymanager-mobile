import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/decimal_text_converter.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';

/// Recurring schedules & multi-step ledger automation workflows.
@DataClassName('RecurringWorkflowRow')
class RecurringWorkflows extends Table {
  @override
  String get tableName => 'recurring_workflows';

  TextColumn get id => text()();
  TextColumn get title => text().withLength(min: 1, max: 120)();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  /// 'weekly', 'monthly', or 'yearly'
  TextColumn get frequency => text()();
  IntColumn get intervalCount => integer().withDefault(const Constant(1))();

  /// Comma-separated ISO weekdays (`1..7`) for weekly rules.
  TextColumn get weekdaysCsv => text().withDefault(const Constant(''))();

  /// `1..31`, or `0` = last day of month (monthly/yearly).
  IntColumn get dayOfMonth => integer().nullable()();

  /// `1..12` for yearly rules.
  IntColumn get monthOfYear => integer().nullable()();

  IntColumn get startDate => integer().map(const EpochMillisConverter())();
  IntColumn get endDate =>
      integer().nullable().map(const EpochMillisConverter())();
  IntColumn get maxOccurrences => integer().nullable()();
  IntColumn get occurrencesCompleted =>
      integer().withDefault(const Constant(0))();

  /// 'auto_post' or 'ask_confirmation'
  TextColumn get executionBehavior => text()();

  IntColumn get nextRunAt =>
      integer().nullable().map(const EpochMillisConverter())();
  IntColumn get lastRunAt =>
      integer().nullable().map(const EpochMillisConverter())();
  TextColumn get lastError => text().nullable()();
  IntColumn get createdAt => integer().map(const EpochMillisConverter())();
  IntColumn get updatedAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        "CHECK (frequency IN ('weekly', 'monthly', 'yearly'))",
        'CHECK (interval_count >= 1)',
        "CHECK (execution_behavior IN ('auto_post', 'ask_confirmation'))",
        'CHECK (occurrences_completed >= 0)',
      ];
}

/// Ordered action steps inside a [RecurringWorkflows] rule.
@DataClassName('RecurringWorkflowStepRow')
class RecurringWorkflowSteps extends Table {
  @override
  String get tableName => 'recurring_workflow_steps';

  TextColumn get id => text()();
  TextColumn get workflowId => text()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// 'deposit', 'withdrawal', 'account_transfer', 'category_reallocation', 'asset_buy'
  TextColumn get stepType => text()();

  /// 'fixed' or 'percent_of_step1'
  TextColumn get amountMode => text().withDefault(const Constant('fixed'))();
  IntColumn get amountMinor => integer().withDefault(const Constant(0))();
  IntColumn get percentBps => integer().nullable()();
  TextColumn get units =>
      text().nullable().map(const DecimalTextConverter())();

  /// 'cash_budget' or 'fixed_units' (for asset_buy)
  TextColumn get assetBuyBasis => text().nullable()();
  TextColumn get unitPriceOverride =>
      text().nullable().map(const DecimalTextConverter())();
  IntColumn get feeMinor => integer().withDefault(const Constant(0))();

  TextColumn get accountId => text().nullable()();
  TextColumn get toAccountId => text().nullable()();
  TextColumn get categoryId => text().nullable()();
  TextColumn get toCategoryId => text().nullable()();
  TextColumn get assetId => text().nullable()();
  TextColumn get memo => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        'FOREIGN KEY (workflow_id) REFERENCES recurring_workflows(id) ON DELETE CASCADE',
        'FOREIGN KEY (account_id) REFERENCES accounts(id) ON DELETE SET NULL',
        'FOREIGN KEY (to_account_id) REFERENCES accounts(id) ON DELETE SET NULL',
        'FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL',
        'FOREIGN KEY (to_category_id) REFERENCES categories(id) ON DELETE SET NULL',
        'FOREIGN KEY (asset_id) REFERENCES assets(id) ON DELETE SET NULL',
        "CHECK (step_type IN ('deposit', 'withdrawal', 'account_transfer', 'category_reallocation', 'asset_buy'))",
        "CHECK (amount_mode IN ('fixed', 'percent_of_step1'))",
        'CHECK (fee_minor >= 0)',
      ];
}
