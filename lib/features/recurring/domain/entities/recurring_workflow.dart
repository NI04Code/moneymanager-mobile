import 'package:decimal/decimal.dart';

enum RecurrenceFrequency {
  weekly('weekly'),
  monthly('monthly'),
  yearly('yearly');

  const RecurrenceFrequency(this.dbValue);
  final String dbValue;

  static RecurrenceFrequency fromDb(String raw) => switch (raw) {
        'weekly' => RecurrenceFrequency.weekly,
        'monthly' => RecurrenceFrequency.monthly,
        'yearly' => RecurrenceFrequency.yearly,
        _ => throw ArgumentError.value(raw, 'raw', 'Unknown RecurrenceFrequency'),
      };
}

enum ExecutionBehavior {
  autoPostSilently('auto_post'),
  askConfirmation('ask_confirmation');

  const ExecutionBehavior(this.dbValue);
  final String dbValue;

  static ExecutionBehavior fromDb(String raw) => switch (raw) {
        'auto_post' => ExecutionBehavior.autoPostSilently,
        'ask_confirmation' => ExecutionBehavior.askConfirmation,
        _ => throw ArgumentError.value(raw, 'raw', 'Unknown ExecutionBehavior'),
      };
}

enum WorkflowStepType {
  deposit('deposit'),
  withdrawal('withdrawal'),
  accountTransfer('account_transfer'),
  categoryReallocation('category_reallocation'),
  assetBuy('asset_buy');

  const WorkflowStepType(this.dbValue);
  final String dbValue;

  static WorkflowStepType fromDb(String raw) => switch (raw) {
        'deposit' => WorkflowStepType.deposit,
        'withdrawal' => WorkflowStepType.withdrawal,
        'account_transfer' => WorkflowStepType.accountTransfer,
        'category_reallocation' => WorkflowStepType.categoryReallocation,
        'asset_buy' => WorkflowStepType.assetBuy,
        _ => throw ArgumentError.value(raw, 'raw', 'Unknown WorkflowStepType'),
      };
}

enum StepAmountMode {
  fixed('fixed'),
  percentOfStep1Inflow('percent_of_step1');

  const StepAmountMode(this.dbValue);
  final String dbValue;

  static StepAmountMode fromDb(String raw) => switch (raw) {
        'fixed' => StepAmountMode.fixed,
        'percent_of_step1' => StepAmountMode.percentOfStep1Inflow,
        _ => throw ArgumentError.value(raw, 'raw', 'Unknown StepAmountMode'),
      };
}

enum AssetBuyBasis {
  cashBudget('cash_budget'),
  fixedUnits('fixed_units');

  const AssetBuyBasis(this.dbValue);
  final String dbValue;

  static AssetBuyBasis fromDb(String raw) => switch (raw) {
        'cash_budget' => AssetBuyBasis.cashBudget,
        'fixed_units' => AssetBuyBasis.fixedUnits,
        _ => throw ArgumentError.value(raw, 'raw', 'Unknown AssetBuyBasis'),
      };
}

/// Ordered action step inside a [RecurringWorkflow].
class RecurringWorkflowStep {
  const RecurringWorkflowStep({
    required this.id,
    required this.workflowId,
    required this.sortOrder,
    required this.stepType,
    required this.amountMode,
    required this.amountMinor,
    this.percentBps,
    this.units,
    this.assetBuyBasis,
    this.unitPriceOverride,
    this.feeMinor = 0,
    this.accountId,
    this.toAccountId,
    this.categoryId,
    this.toCategoryId,
    this.assetId,
    this.memo,
  });

  final String id;
  final String workflowId;
  final int sortOrder;
  final WorkflowStepType stepType;
  final StepAmountMode amountMode;

  /// Fixed amount in minor units of the step's primary account currency
  /// (or cash budget for `assetBuy` + `AssetBuyBasis.cashBudget`).
  final int amountMinor;

  /// Basis points (`2000` = `20.00%`) when [amountMode] is
  /// [StepAmountMode.percentOfStep1Inflow].
  final int? percentBps;

  /// Fractional unit count when [stepType] is [WorkflowStepType.assetBuy]
  /// with [AssetBuyBasis.fixedUnits].
  final Decimal? units;

  final AssetBuyBasis? assetBuyBasis;
  final Decimal? unitPriceOverride;
  final int feeMinor;

  final String? accountId;
  final String? toAccountId;
  final String? categoryId;
  final String? toCategoryId;
  final String? assetId;
  final String? memo;
}

/// Saved recurring schedule & multi-step ledger automation rule.
class RecurringWorkflow {
  const RecurringWorkflow({
    required this.id,
    required this.title,
    required this.isActive,
    required this.frequency,
    required this.intervalCount,
    required this.weekdays,
    this.dayOfMonth,
    this.monthOfYear,
    required this.startDate,
    this.endDate,
    this.maxOccurrences,
    this.occurrencesCompleted = 0,
    required this.executionBehavior,
    this.nextRunAt,
    this.lastRunAt,
    this.lastError,
    required this.createdAt,
    required this.updatedAt,
    required this.steps,
  });

  final String id;
  final String title;
  final bool isActive;
  final RecurrenceFrequency frequency;
  final int intervalCount;

  /// ISO weekday numbers (`1` = Monday .. `7` = Sunday) for [RecurrenceFrequency.weekly].
  final List<int> weekdays;

  /// `1..31` or `0` = last day of month (for [RecurrenceFrequency.monthly] / [yearly]).
  final int? dayOfMonth;

  /// `1..12` for [RecurrenceFrequency.yearly].
  final int? monthOfYear;

  /// Normalized UTC date (00:00:00Z).
  final DateTime startDate;
  final DateTime? endDate;
  final int? maxOccurrences;
  final int occurrencesCompleted;
  final ExecutionBehavior executionBehavior;

  /// Next scheduled UTC date (00:00:00Z), or `null` if schedule ended.
  final DateTime? nextRunAt;
  final DateTime? lastRunAt;
  final String? lastError;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<RecurringWorkflowStep> steps;

  bool isDueAsOf(DateTime nowLocal) {
    if (!isActive || nextRunAt == null) return false;
    final todayUtc = DateTime.utc(nowLocal.year, nowLocal.month, nowLocal.day);
    return !nextRunAt!.isAfter(todayUtc);
  }
}

class SaveRecurringWorkflowStepInput {
  const SaveRecurringWorkflowStepInput({
    required this.stepType,
    required this.amountMode,
    required this.amountMinor,
    this.percentBps,
    this.units,
    this.assetBuyBasis,
    this.unitPriceOverride,
    this.feeMinor = 0,
    this.accountId,
    this.toAccountId,
    this.categoryId,
    this.toCategoryId,
    this.assetId,
    this.memo,
  });

  final WorkflowStepType stepType;
  final StepAmountMode amountMode;
  final int amountMinor;
  final int? percentBps;
  final Decimal? units;
  final AssetBuyBasis? assetBuyBasis;
  final Decimal? unitPriceOverride;
  final int feeMinor;
  final String? accountId;
  final String? toAccountId;
  final String? categoryId;
  final String? toCategoryId;
  final String? assetId;
  final String? memo;
}

class SaveRecurringWorkflowCommand {
  const SaveRecurringWorkflowCommand({
    this.existingId,
    required this.title,
    this.isActive = true,
    required this.frequency,
    this.intervalCount = 1,
    this.weekdays = const [],
    this.dayOfMonth,
    this.monthOfYear,
    required this.startDate,
    this.endDate,
    this.maxOccurrences,
    required this.executionBehavior,
    required this.steps,
  });

  final String? existingId;
  final String title;
  final bool isActive;
  final RecurrenceFrequency frequency;
  final int intervalCount;
  final List<int> weekdays;
  final int? dayOfMonth;
  final int? monthOfYear;
  final DateTime startDate;
  final DateTime? endDate;
  final int? maxOccurrences;
  final ExecutionBehavior executionBehavior;
  final List<SaveRecurringWorkflowStepInput> steps;
}

/// Optional amount/unit/price override when confirming a due occurrence.
class WorkflowStepExecutionOverride {
  const WorkflowStepExecutionOverride({
    this.amountMinor,
    this.units,
    this.unitPriceOverride,
    this.feeMinor,
  });

  final int? amountMinor;
  final Decimal? units;
  final Decimal? unitPriceOverride;
  final int? feeMinor;
}
