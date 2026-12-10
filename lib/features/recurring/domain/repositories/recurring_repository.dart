import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';

abstract interface class RecurringRepository {
  Stream<List<RecurringWorkflow>> watchWorkflows();

  Future<Result<RecurringWorkflow, Failure>> saveWorkflow(
    SaveRecurringWorkflowCommand command,
  );

  Future<Result<void, Failure>> setWorkflowActive({
    required String workflowId,
    required bool isActive,
  });

  Future<Result<void, Failure>> deleteWorkflow(String workflowId);

  Future<Result<List<LedgerTransaction>, Failure>> executeWorkflowNow({
    required String workflowId,
    DateTime? occurrenceDateUtc,
    Map<String, WorkflowStepExecutionOverride> overrides = const {},
    bool advanceSchedule = true,
  });

  Future<Result<RecurringWorkflow, Failure>> skipNextOccurrence(
    String workflowId,
  );

  /// Runs all active `auto_post` rules whose `nextRunAt <= todayUtc`.
  /// Returns the total number of occurrences posted.
  Future<Result<int, Failure>> runDueAutoPostWorkflows({DateTime? asOfLocal});
}
