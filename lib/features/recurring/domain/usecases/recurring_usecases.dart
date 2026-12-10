import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/recurring_repository.dart';

class SaveRecurringWorkflowUseCase {
  const SaveRecurringWorkflowUseCase(this._repo);
  final RecurringRepository _repo;

  Future<Result<RecurringWorkflow, Failure>> execute(
    SaveRecurringWorkflowCommand command,
  ) {
    if (command.title.trim().isEmpty) {
      return Future.value(
        const Err(ValidationFailure('Workflow title is required.')),
      );
    }
    if (command.intervalCount < 1) {
      return Future.value(
        const Err(
          ValidationFailure('Recurrence interval must be at least 1.'),
        ),
      );
    }
    if (command.steps.isEmpty) {
      return Future.value(
        const Err(
          ValidationFailure('Add at least one action step to the workflow.'),
        ),
      );
    }

    for (var i = 0; i < command.steps.length; i++) {
      final step = command.steps[i];
      if (step.amountMode != StepAmountMode.fixed) {
        return Future.value(
          const Err(
            ValidationFailure('Each step must use a fixed amount or unit count.'),
          ),
        );
      }

      if (step.feeMinor < 0) {
        return Future.value(
          const Err(ValidationFailure('Step fee cannot be negative.')),
        );
      }

      switch (step.stepType) {
        case WorkflowStepType.deposit:
          if (step.accountId == null || step.accountId!.isEmpty) {
            return Future.value(
              const Err(
                ValidationFailure('Deposit step requires a target account.'),
              ),
            );
          }
          if (step.amountMode == StepAmountMode.fixed && step.amountMinor <= 0) {
            return Future.value(
              const Err(
                ValidationFailure('Deposit amount must be greater than 0.'),
              ),
            );
          }
        case WorkflowStepType.withdrawal:
          if (step.accountId == null ||
              step.accountId!.isEmpty ||
              step.categoryId == null ||
              step.categoryId!.isEmpty) {
            return Future.value(
              const Err(
                ValidationFailure(
                  'Withdrawal step requires both account and category.',
                ),
              ),
            );
          }
          if (step.amountMode == StepAmountMode.fixed && step.amountMinor <= 0) {
            return Future.value(
              const Err(
                ValidationFailure('Withdrawal amount must be greater than 0.'),
              ),
            );
          }
        case WorkflowStepType.accountTransfer:
          if (step.accountId == null ||
              step.accountId!.isEmpty ||
              step.toAccountId == null ||
              step.toAccountId!.isEmpty) {
            return Future.value(
              const Err(
                ValidationFailure(
                  'Transfer step requires source and destination accounts.',
                ),
              ),
            );
          }
          if (step.accountId == step.toAccountId) {
            return Future.value(
              const Err(
                ValidationFailure(
                  'Transfer source and destination accounts must differ.',
                ),
              ),
            );
          }
          if (step.amountMode == StepAmountMode.fixed && step.amountMinor <= 0) {
            return Future.value(
              const Err(
                ValidationFailure('Transfer amount must be greater than 0.'),
              ),
            );
          }
        case WorkflowStepType.categoryReallocation:
          return Future.value(
            const Err(
              ValidationFailure(
                'Category reallocation steps are no longer supported.',
              ),
            ),
          );
        case WorkflowStepType.assetBuy:
          if (step.accountId == null ||
              step.accountId!.isEmpty ||
              step.categoryId == null ||
              step.categoryId!.isEmpty ||
              step.assetId == null ||
              step.assetId!.isEmpty) {
            return Future.value(
              const Err(
                ValidationFailure(
                  'Asset Buy step requires investment account, category bucket, and asset.',
                ),
              ),
            );
          }
          final basis = step.assetBuyBasis ?? AssetBuyBasis.cashBudget;
          if (basis == AssetBuyBasis.fixedUnits) {
            if (step.units == null || step.units! <= Decimal.zero) {
              return Future.value(
                const Err(
                  ValidationFailure('Fixed unit buy requires units > 0.'),
                ),
              );
            }
          } else if (step.amountMode == StepAmountMode.fixed &&
              step.amountMinor <= 0) {
            return Future.value(
              const Err(
                ValidationFailure('Cash budget buy requires amount > 0.'),
              ),
            );
          }
      }
    }

    return _repo.saveWorkflow(command);
  }
}

class ExecuteRecurringWorkflowUseCase {
  const ExecuteRecurringWorkflowUseCase(this._repo);
  final RecurringRepository _repo;

  Future<Result<List<LedgerTransaction>, Failure>> execute({
    required String workflowId,
    DateTime? occurrenceDateUtc,
    Map<String, WorkflowStepExecutionOverride> overrides = const {},
    bool advanceSchedule = true,
  }) {
    return _repo.executeWorkflowNow(
      workflowId: workflowId,
      occurrenceDateUtc: occurrenceDateUtc,
      overrides: overrides,
      advanceSchedule: advanceSchedule,
    );
  }
}
