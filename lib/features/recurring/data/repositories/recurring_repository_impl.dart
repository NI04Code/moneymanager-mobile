import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/ledger/data/datasources/ledger_dao.dart';
import 'package:moneymanager_mobile/features/ledger/data/repositories/ledger_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/recurring/data/datasources/recurring_dao.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/recurring_repository.dart';

class RecurringRepositoryImpl implements RecurringRepository {
  RecurringRepositoryImpl(this._dao, this._ids);

  final RecurringDao _dao;
  final IdGenerator _ids;

  @override
  Stream<List<RecurringWorkflow>> watchWorkflows() {
    return _dao.watchWorkflows().map(
          (bundles) => bundles.map(mapWorkflowBundle).toList(growable: false),
        );
  }

  @override
  Future<Result<RecurringWorkflow, Failure>> saveWorkflow(
    SaveRecurringWorkflowCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.saveWorkflow(command, _ids);
      return mapWorkflowBundle(bundle);
    });
  }

  @override
  Future<Result<void, Failure>> setWorkflowActive({
    required String workflowId,
    required bool isActive,
  }) {
    return _guard(
      () => _dao.setWorkflowActive(workflowId: workflowId, isActive: isActive),
    );
  }

  @override
  Future<Result<void, Failure>> deleteWorkflow(String workflowId) {
    return _guard(() => _dao.deleteWorkflow(workflowId));
  }

  @override
  Future<Result<List<LedgerTransaction>, Failure>> executeWorkflowNow({
    required String workflowId,
    DateTime? occurrenceDateUtc,
    Map<String, WorkflowStepExecutionOverride> overrides = const {},
    bool advanceSchedule = true,
  }) {
    return _guard(() async {
      final bundles = await _dao.executeWorkflow(
        workflowId: workflowId,
        ids: _ids,
        occurrenceDateUtc: occurrenceDateUtc,
        overrides: overrides,
        advanceSchedule: advanceSchedule,
      );
      return bundles
          .map(mapPersistedTransactionBundle)
          .toList(growable: false);
    });
  }

  @override
  Future<Result<RecurringWorkflow, Failure>> skipNextOccurrence(
    String workflowId,
  ) {
    return _guard(() async {
      final bundle = await _dao.skipNextOccurrence(workflowId);
      return mapWorkflowBundle(bundle);
    });
  }

  @override
  Future<Result<int, Failure>> runDueAutoPostWorkflows({DateTime? asOfLocal}) {
    return _guard(
      () => _dao.runDueAutoPostWorkflows(_ids, asOfLocal: asOfLocal),
    );
  }

  Future<Result<T, Failure>> _guard<T>(Future<T> Function() action) async {
    try {
      final value = await action();
      return Success(value);
    } on LedgerFailureException catch (e) {
      return Err(e.failure);
    } catch (e) {
      return Err(DatabaseFailure('Recurring workflow error: $e', cause: e));
    }
  }
}
