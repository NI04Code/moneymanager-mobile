import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/recurring_repository.dart';
import 'package:moneymanager_mobile/features/recurring/domain/usecases/recurring_usecases.dart';
import 'package:moneymanager_mobile/features/recurring/domain/utils/recurrence_schedule.dart';

class _MockRecurringRepo extends Mock implements RecurringRepository {}

void main() {
  group('RecurrenceSchedule', () {
    test('weekly multi-day with intervalCount > 1 advances cleanly across weeks', () {
      // 2026-12-07 is a Monday. Every 2 weeks on Mon(1) & Thu(4).
      final start = DateTime.utc(2026, 12, 7);
      final first = RecurrenceSchedule.computeFirstOccurrence(
        frequency: RecurrenceFrequency.weekly,
        intervalCount: 2,
        weekdays: const [DateTime.monday, DateTime.thursday],
        dayOfMonth: null,
        monthOfYear: null,
        startDate: start,
      );
      expect(first, DateTime.utc(2026, 12, 7));

      final rule = RecurringWorkflow(
        id: 'wf-1',
        title: 'Biweekly',
        isActive: true,
        frequency: RecurrenceFrequency.weekly,
        intervalCount: 2,
        weekdays: const [DateTime.monday, DateTime.thursday],
        startDate: start,
        executionBehavior: ExecutionBehavior.autoPostSilently,
        nextRunAt: first,
        createdAt: start,
        updatedAt: start,
        steps: const [],
      );

      final second = RecurrenceSchedule.advanceAfterOccurrence(
        rule,
        completedOccurrenceDateUtc: first!,
        newOccurrencesCompleted: 1,
      );
      expect(second, DateTime.utc(2026, 12, 10)); // Thursday same week

      final third = RecurrenceSchedule.advanceAfterOccurrence(
        rule,
        completedOccurrenceDateUtc: second!,
        newOccurrencesCompleted: 2,
      );
      expect(third, DateTime.utc(2026, 12, 21)); // Skips week of Dec 14!
    });

    test('weekly with all 7 weekdays and intervalCount=1 recurs every day', () {
      final start = DateTime.utc(2026, 12, 7);
      const allDays = [1, 2, 3, 4, 5, 6, 7];
      final rule = RecurringWorkflow(
        id: 'wf-daily',
        title: 'Daily Coffee',
        isActive: true,
        frequency: RecurrenceFrequency.weekly,
        intervalCount: 1,
        weekdays: allDays,
        startDate: start,
        executionBehavior: ExecutionBehavior.autoPostSilently,
        nextRunAt: start,
        createdAt: start,
        updatedAt: start,
        steps: const [],
      );
      final next1 = RecurrenceSchedule.advanceAfterOccurrence(
        rule,
        completedOccurrenceDateUtc: start,
        newOccurrencesCompleted: 1,
      );
      expect(next1, DateTime.utc(2026, 12, 8));
      final next2 = RecurrenceSchedule.advanceAfterOccurrence(
        rule,
        completedOccurrenceDateUtc: next1!,
        newOccurrencesCompleted: 2,
      );
      expect(next2, DateTime.utc(2026, 12, 9));
    });

    test('monthly 31st clamps to month length and dayOfMonth=0 picks last day', () {
      final start31 = DateTime.utc(2026, 1, 31);
      final rule31 = RecurringWorkflow(
        id: 'wf-31',
        title: 'Month End 31',
        isActive: true,
        frequency: RecurrenceFrequency.monthly,
        intervalCount: 1,
        weekdays: const [],
        dayOfMonth: 31,
        startDate: start31,
        executionBehavior: ExecutionBehavior.autoPostSilently,
        nextRunAt: start31,
        createdAt: start31,
        updatedAt: start31,
        steps: const [],
      );

      final feb = RecurrenceSchedule.advanceAfterOccurrence(
        rule31,
        completedOccurrenceDateUtc: DateTime.utc(2026, 1, 31),
        newOccurrencesCompleted: 1,
      );
      expect(feb, DateTime.utc(2026, 2, 28));

      final mar = RecurrenceSchedule.advanceAfterOccurrence(
        rule31,
        completedOccurrenceDateUtc: feb!,
        newOccurrencesCompleted: 2,
      );
      expect(mar, DateTime.utc(2026, 3, 31));

      final apr = RecurrenceSchedule.advanceAfterOccurrence(
        rule31,
        completedOccurrenceDateUtc: mar!,
        newOccurrencesCompleted: 3,
      );
      expect(apr, DateTime.utc(2026, 4, 30));

      // dayOfMonth = 0 -> exact last day of leap-year Feb 2028
      final feb29 = RecurrenceSchedule.computeFirstOccurrence(
        frequency: RecurrenceFrequency.monthly,
        intervalCount: 1,
        weekdays: const [],
        dayOfMonth: 0,
        monthOfYear: null,
        startDate: DateTime.utc(2028, 2, 1),
      );
      expect(feb29, DateTime.utc(2028, 2, 29));
    });

    test('yearly Feb 29 clamps to Feb 28 in non-leap year and respects maxOccurrences', () {
      final start = DateTime.utc(2024, 2, 29);
      final rule = RecurringWorkflow(
        id: 'wf-yr',
        title: 'Leap Year Annual',
        isActive: true,
        frequency: RecurrenceFrequency.yearly,
        intervalCount: 1,
        weekdays: const [],
        dayOfMonth: 29,
        monthOfYear: 2,
        startDate: start,
        maxOccurrences: 2,
        executionBehavior: ExecutionBehavior.autoPostSilently,
        nextRunAt: start,
        createdAt: start,
        updatedAt: start,
        steps: const [],
      );

      final yr2025 = RecurrenceSchedule.advanceAfterOccurrence(
        rule,
        completedOccurrenceDateUtc: start,
        newOccurrencesCompleted: 1,
      );
      expect(yr2025, DateTime.utc(2025, 2, 28));

      final ended = RecurrenceSchedule.advanceAfterOccurrence(
        rule,
        completedOccurrenceDateUtc: yr2025!,
        newOccurrencesCompleted: 2,
      );
      expect(ended, isNull);
    });

    test('resolveStepAmountsMinor computes % of Step 1 and cash budget asset units', () {
      final steps = [
        const RecurringWorkflowStep(
          id: 's1',
          workflowId: 'wf',
          sortOrder: 0,
          stepType: WorkflowStepType.deposit,
          amountMode: StepAmountMode.fixed,
          amountMinor: 15000000,
          accountId: 'acc-bca',
        ),
        const RecurringWorkflowStep(
          id: 's2',
          workflowId: 'wf',
          sortOrder: 1,
          stepType: WorkflowStepType.accountTransfer,
          amountMode: StepAmountMode.percentOfStep1Inflow,
          amountMinor: 0,
          percentBps: 2000, // 20%
          accountId: 'acc-bca',
          toAccountId: 'acc-moomoo',
        ),
      ];

      final resolvedDefault = RecurrenceSchedule.resolveStepAmountsMinor(steps);
      expect(resolvedDefault['s1'], 15000000);
      expect(resolvedDefault['s2'], 3000000);

      final resolvedEdited = RecurrenceSchedule.resolveStepAmountsMinor(
        steps,
        overrides: const {
          's1': WorkflowStepExecutionOverride(amountMinor: 20000000),
        },
      );
      expect(resolvedEdited['s2'], 4000000);

      // 3,200,000 IDR budget @ $200 USD (1 USD = 16,000 IDR) -> exact 1 unit!
      final units = RecurrenceSchedule.computeUnitsFromCashBudget(
        cashBudgetMinor: 3200000,
        accountCurrency: 'IDR',
        unitPriceInAssetCurrency: Decimal.fromInt(200),
        assetToAccountFxRate: Decimal.fromInt(16000),
      );
      expect(units, Decimal.one);
    });
  });

  group('SaveRecurringWorkflowUseCase validation', () {
    test('rejects percentOfStep1Inflow and categoryReallocation steps', () async {
      final useCase = SaveRecurringWorkflowUseCase(_MockRecurringRepo());
      final r1 = await useCase.execute(
        SaveRecurringWorkflowCommand(
          title: 'Bad Percent',
          frequency: RecurrenceFrequency.monthly,
          startDate: DateTime.utc(2026, 12, 1),
          executionBehavior: ExecutionBehavior.autoPostSilently,
          steps: const [
            SaveRecurringWorkflowStepInput(
              stepType: WorkflowStepType.deposit,
              amountMode: StepAmountMode.percentOfStep1Inflow,
              amountMinor: 0,
              percentBps: 2000,
              accountId: 'acc-1',
            ),
          ],
        ),
      );
      expect(r1.isFailure, isTrue);
      expect(r1.failureOrNull, isA<ValidationFailure>());

      final r2 = await useCase.execute(
        SaveRecurringWorkflowUseCaseValidationData.reallocationStep,
      );
      expect(r2.isFailure, isTrue);
      expect(r2.failureOrNull, isA<ValidationFailure>());
    });
  });
}

abstract final class SaveRecurringWorkflowUseCaseValidationData {
  static final reallocationStep = SaveRecurringWorkflowCommand(
    title: 'Removed Reallocation',
    frequency: RecurrenceFrequency.monthly,
    startDate: DateTime.utc(2026, 12, 1),
    executionBehavior: ExecutionBehavior.autoPostSilently,
    steps: const [
      SaveRecurringWorkflowStepInput(
        stepType: WorkflowStepType.categoryReallocation,
        amountMode: StepAmountMode.fixed,
        amountMinor: 100000,
        accountId: 'acc-1',
        categoryId: 'cat-1',
        toCategoryId: 'cat-2',
      ),
    ],
  );
}
