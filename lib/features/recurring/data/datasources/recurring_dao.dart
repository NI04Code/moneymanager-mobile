import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/reactive_watch.dart';
import 'package:moneymanager_mobile/core/database/tables/tables.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/ledger/data/datasources/ledger_dao.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/domain/utils/recurrence_schedule.dart';

part 'recurring_dao.g.dart';

class PersistedWorkflowBundle {
  const PersistedWorkflowBundle({
    required this.workflow,
    required this.steps,
  });

  final RecurringWorkflowRow workflow;
  final List<RecurringWorkflowStepRow> steps;
}

@DriftAccessor(
  tables: [
    RecurringWorkflows,
    RecurringWorkflowSteps,
    Accounts,
    Assets,
  ],
)
class RecurringDao extends DatabaseAccessor<AppDatabase>
    with _$RecurringDaoMixin {
  RecurringDao(super.db);

  Stream<List<PersistedWorkflowBundle>> watchWorkflows() {
    return watchTablesTrigger(this, {
      recurringWorkflows,
      recurringWorkflowSteps,
      accounts,
      attachedDatabase.categories,
      assets,
    }).asyncMap((_) async {
      final rows = await (select(recurringWorkflows)
            ..orderBy([
              (t) => OrderingTerm.desc(t.createdAt),
              (t) => OrderingTerm.asc(t.id),
            ]))
          .get();
      if (rows.isEmpty) return const [];

      final allSteps = await (select(recurringWorkflowSteps)
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();
      final byWorkflow = <String, List<RecurringWorkflowStepRow>>{};
      for (final step in allSteps) {
        byWorkflow.putIfAbsent(step.workflowId, () => []).add(step);
      }
      return rows
          .map(
            (w) => PersistedWorkflowBundle(
              workflow: w,
              steps: byWorkflow[w.id] ?? const [],
            ),
          )
          .toList(growable: false);
    });
  }

  Future<PersistedWorkflowBundle> saveWorkflow(
    SaveRecurringWorkflowCommand command,
    IdGenerator ids,
  ) {
    return transaction(() async {
      final now = DateTime.now().toUtc();
      final isUpdate = command.existingId != null;
      final wfId = command.existingId ?? ids.nextId();
      final startUtc = RecurrenceSchedule.normalizeUtcDate(command.startDate);
      final endUtc = command.endDate == null
          ? null
          : RecurrenceSchedule.normalizeUtcDate(command.endDate!);

      RecurringWorkflowRow? existing;
      if (isUpdate) {
        existing = await (select(recurringWorkflows)
              ..where((t) => t.id.equals(wfId)))
            .getSingleOrNull();
        if (existing == null) {
          throw const LedgerFailureException(
            ValidationFailure('Recurring workflow no longer exists.'),
          );
        }
      }

      final completedCount = existing?.occurrencesCompleted ?? 0;
      final minSearchDate = existing?.lastRunAt != null
          ? RecurrenceSchedule.normalizeUtcDate(existing!.lastRunAt!)
              .add(const Duration(days: 1))
          : startUtc;
      final nextRunAt = RecurrenceSchedule.computeFirstOccurrence(
        frequency: command.frequency,
        intervalCount: command.intervalCount,
        weekdays: command.weekdays,
        dayOfMonth: command.dayOfMonth,
        monthOfYear: command.monthOfYear,
        startDate: minSearchDate.isAfter(startUtc) ? minSearchDate : startUtc,
        endDate: endUtc,
        maxOccurrences: command.maxOccurrences == null
            ? null
            : (command.maxOccurrences! - completedCount),
      );

      final weekdaysCsv =
          ([...command.weekdays]..sort()).map((d) => '$d').join(',');

      final companion = RecurringWorkflowsCompanion(
        id: Value(wfId),
        title: Value(command.title.trim()),
        isActive: Value(command.isActive),
        frequency: Value(command.frequency.dbValue),
        intervalCount: Value(command.intervalCount),
        weekdaysCsv: Value(weekdaysCsv),
        dayOfMonth: Value(command.dayOfMonth),
        monthOfYear: Value(command.monthOfYear),
        startDate: Value(startUtc),
        endDate: Value(endUtc),
        maxOccurrences: Value(command.maxOccurrences),
        occurrencesCompleted: Value(completedCount),
        executionBehavior: Value(command.executionBehavior.dbValue),
        nextRunAt: Value(nextRunAt),
        lastRunAt: Value(existing?.lastRunAt),
        lastError: const Value(null),
        createdAt: Value(existing?.createdAt ?? now),
        updatedAt: Value(now),
      );

      if (isUpdate) {
        await (update(recurringWorkflows)..where((t) => t.id.equals(wfId)))
            .write(companion);
        await (delete(recurringWorkflowSteps)
              ..where((t) => t.workflowId.equals(wfId)))
            .go();
      } else {
        await into(recurringWorkflows).insert(companion);
      }

      for (var i = 0; i < command.steps.length; i++) {
        final s = command.steps[i];
        await into(recurringWorkflowSteps).insert(
          RecurringWorkflowStepsCompanion.insert(
            id: ids.nextId(),
            workflowId: wfId,
            sortOrder: Value(i),
            stepType: s.stepType.dbValue,
            amountMode: Value(s.amountMode.dbValue),
            amountMinor: Value(s.amountMinor),
            percentBps: Value(s.percentBps),
            units: Value(s.units),
            assetBuyBasis: Value(s.assetBuyBasis?.dbValue),
            unitPriceOverride: Value(s.unitPriceOverride),
            feeMinor: Value(s.feeMinor),
            accountId: Value(s.accountId),
            toAccountId: Value(s.toAccountId),
            categoryId: Value(s.categoryId),
            toCategoryId: Value(s.toCategoryId),
            assetId: Value(s.assetId),
            memo: Value(s.memo),
          ),
        );
      }

      return _loadBundle(wfId);
    });
  }

  Future<void> setWorkflowActive({
    required String workflowId,
    required bool isActive,
  }) async {
    await (update(recurringWorkflows)..where((t) => t.id.equals(workflowId)))
        .write(
      RecurringWorkflowsCompanion(
        isActive: Value(isActive),
        lastError: const Value(null),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }

  Future<void> deleteWorkflow(String workflowId) async {
    await (delete(recurringWorkflows)..where((t) => t.id.equals(workflowId)))
        .go();
  }

  Future<PersistedWorkflowBundle> skipNextOccurrence(
    String workflowId,
  ) {
    return transaction(() async {
      final bundle = await _loadBundle(workflowId);
      final domain = mapWorkflowBundle(bundle);
      final occurrenceDate = domain.nextRunAt ??
          RecurrenceSchedule.normalizeUtcDate(DateTime.now());
      final nextCompleted = domain.occurrencesCompleted + 1;
      final nextRun = RecurrenceSchedule.advanceAfterOccurrence(
        domain,
        completedOccurrenceDateUtc: occurrenceDate,
        newOccurrencesCompleted: nextCompleted,
      );
      await (update(recurringWorkflows)..where((t) => t.id.equals(workflowId)))
          .write(
        RecurringWorkflowsCompanion(
          occurrencesCompleted: Value(nextCompleted),
          nextRunAt: Value(nextRun),
          lastRunAt: Value(occurrenceDate),
          lastError: const Value(null),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
      return _loadBundle(workflowId);
    });
  }

  /// Atomically executes all ordered steps of [workflowId] inside a single
  /// SQLite transaction and advances `nextRunAt` if [advanceSchedule] is true.
  Future<List<PersistedTransactionBundle>> executeWorkflow({
    required String workflowId,
    required IdGenerator ids,
    DateTime? occurrenceDateUtc,
    Map<String, WorkflowStepExecutionOverride> overrides = const {},
    bool advanceSchedule = true,
  }) {
    return transaction(() async {
      final bundle = await _loadBundle(workflowId);
      final domain = mapWorkflowBundle(bundle);
      if (domain.steps.isEmpty) {
        throw const LedgerFailureException(
          ValidationFailure('Workflow has no action steps configured.'),
        );
      }

      final nowLocal = DateTime.now();
      final baseDate = occurrenceDateUtc ??
          domain.nextRunAt ??
          RecurrenceSchedule.normalizeUtcDate(nowLocal);
      final isToday = baseDate.year == nowLocal.year &&
          baseDate.month == nowLocal.month &&
          baseDate.day == nowLocal.day;
      final occurredAtBase = isToday
          ? nowLocal.toUtc()
          : DateTime(
              baseDate.year,
              baseDate.month,
              baseDate.day,
              nowLocal.hour,
              nowLocal.minute,
              nowLocal.second,
            ).toUtc();

      final resolvedAmounts = RecurrenceSchedule.resolveStepAmountsMinor(
        domain.steps,
        overrides: overrides,
      );

      final ledgerDao = attachedDatabase.ledgerDao;
      final createdBundles = <PersistedTransactionBundle>[];

      for (var i = 0; i < domain.steps.length; i++) {
        final step = domain.steps[i];
        final stepOv = overrides[step.id];
        final amountMinor = resolvedAmounts[step.id] ?? step.amountMinor;
        final feeMinor = stepOv?.feeMinor ?? step.feeMinor;
        final stepOccurredAt = occurredAtBase.add(Duration(seconds: i));
        final desc = step.memo?.trim().isNotEmpty == true
            ? '${domain.title} · ${step.memo!.trim()}'
            : domain.title;

        switch (step.stepType) {
          case WorkflowStepType.deposit:
            if (step.accountId == null) {
              throw const LedgerFailureException(
                ValidationFailure('Deposit step is missing an account.'),
              );
            }
            createdBundles.add(
              await ledgerDao.executeDepositInOpenTx(
                RecordDepositCommand(
                  accountId: step.accountId!,
                  amountMinor: step.categoryId == null ? amountMinor : null,
                  splits: step.categoryId == null
                      ? const []
                      : [
                          CategorySplitAllocation(
                            categoryId: step.categoryId!,
                            amountMinor: amountMinor,
                            memo: step.memo,
                          ),
                        ],
                  occurredAt: stepOccurredAt,
                  description: desc,
                  externalRef: 'recurring:${domain.id}',
                ),
                ids,
              ),
            );

          case WorkflowStepType.withdrawal:
            if (step.accountId == null || step.categoryId == null) {
              throw const LedgerFailureException(
                ValidationFailure(
                  'Withdrawal step requires an account and category.',
                ),
              );
            }
            createdBundles.add(
              await ledgerDao.executeWithdrawalInOpenTx(
                RecordWithdrawalCommand(
                  accountId: step.accountId!,
                  lines: [
                    CategorySplitAllocation(
                      categoryId: step.categoryId!,
                      amountMinor: amountMinor,
                      memo: step.memo,
                    ),
                  ],
                  occurredAt: stepOccurredAt,
                  description: desc,
                  externalRef: 'recurring:${domain.id}',
                ),
                ids,
              ),
            );

          case WorkflowStepType.accountTransfer:
            if (step.accountId == null || step.toAccountId == null) {
              throw const LedgerFailureException(
                ValidationFailure(
                  'Transfer step requires source and destination accounts.',
                ),
              );
            }
            final fromAcc = await (select(accounts)
                  ..where((a) => a.id.equals(step.accountId!)))
                .getSingleOrNull();
            final toAcc = await (select(accounts)
                  ..where((a) => a.id.equals(step.toAccountId!)))
                .getSingleOrNull();
            if (fromAcc == null || toAcc == null) {
              throw const LedgerFailureException(
                ValidationFailure('Transfer account no longer exists.'),
              );
            }
            final fxRate = await ledgerDao.resolveFxRateOrOne(
              fromCurrency: fromAcc.currency,
              toCurrency: toAcc.currency,
            );
            final toAmountMinor = DecimalMath.convertMinorUnits(
              amountMinor: amountMinor,
              fromCurrency: fromAcc.currency,
              toCurrency: toAcc.currency,
              fxRate: fxRate,
            );
            createdBundles.add(
              await ledgerDao.executeAccountTransferInOpenTx(
                RecordAccountTransferCommand(
                  fromAccountId: step.accountId!,
                  toAccountId: step.toAccountId!,
                  categoryId: step.categoryId,
                  toCategoryId: step.toCategoryId,
                  fromAmountMinor: amountMinor,
                  toAmountMinor: toAmountMinor,
                  feeMinor: feeMinor,
                  occurredAt: stepOccurredAt,
                  description: desc,
                ),
                ids,
              ),
            );

          case WorkflowStepType.categoryReallocation:
            if (step.accountId == null ||
                step.categoryId == null ||
                step.toCategoryId == null) {
              throw const LedgerFailureException(
                ValidationFailure(
                  'Reallocation step requires account, source category, and target category.',
                ),
              );
            }
            createdBundles.add(
              await ledgerDao.executeCategoryReallocationInOpenTx(
                RecordCategoryReallocationCommand(
                  accountId: step.accountId!,
                  fromCategoryId: step.categoryId!,
                  toCategoryId: step.toCategoryId!,
                  amountMinor: amountMinor,
                  occurredAt: stepOccurredAt,
                  description: desc,
                ),
                ids,
              ),
            );

          case WorkflowStepType.assetBuy:
            if (step.accountId == null ||
                step.categoryId == null ||
                step.assetId == null) {
              throw const LedgerFailureException(
                ValidationFailure(
                  'Asset Buy step requires account, category bucket, and asset.',
                ),
              );
            }
            final acc = await (select(accounts)
                  ..where((a) => a.id.equals(step.accountId!)))
                .getSingleOrNull();
            final asset = await (select(assets)
                  ..where((a) => a.id.equals(step.assetId!)))
                .getSingleOrNull();
            if (acc == null || asset == null) {
              throw const LedgerFailureException(
                ValidationFailure(
                  'Asset or investment account no longer exists.',
                ),
              );
            }
            final unitPrice = stepOv?.unitPriceOverride ??
                step.unitPriceOverride ??
                asset.lastPrice;
            if (unitPrice <= Decimal.zero) {
              throw LedgerFailureException(
                ValidationFailure(
                  'No positive price available for ${asset.ticker}. Set a price override or sync prices first.',
                ),
              );
            }
            final basis = step.assetBuyBasis ?? AssetBuyBasis.cashBudget;
            final Decimal units;
            if (basis == AssetBuyBasis.fixedUnits && stepOv?.amountMinor == null) {
              units = stepOv?.units ?? step.units ?? Decimal.zero;
            } else {
              final fxAssetToAccount = await ledgerDao.resolveFxRateOrOne(
                fromCurrency: asset.currency,
                toCurrency: acc.currency,
              );
              units = RecurrenceSchedule.computeUnitsFromCashBudget(
                cashBudgetMinor: amountMinor,
                accountCurrency: acc.currency,
                unitPriceInAssetCurrency: unitPrice,
                assetToAccountFxRate: fxAssetToAccount,
              );
            }
            if (units <= Decimal.zero) {
              throw LedgerFailureException(
                ValidationFailure(
                  'Allocated budget is too small to purchase ${asset.ticker} at $unitPrice ${asset.currency}.',
                ),
              );
            }
            createdBundles.add(
              await ledgerDao.executeAssetBuyInOpenTx(
                RecordAssetBuyCommand(
                  accountId: step.accountId!,
                  categoryId: step.categoryId!,
                  assetId: step.assetId!,
                  units: units,
                  unitPrice: unitPrice,
                  feeMinor: feeMinor,
                  occurredAt: stepOccurredAt,
                  description: desc,
                ),
                ids,
              ),
            );
        }
      }

      if (advanceSchedule) {
        final nextCompleted = domain.occurrencesCompleted + 1;
        final nextRun = RecurrenceSchedule.advanceAfterOccurrence(
          domain,
          completedOccurrenceDateUtc: baseDate,
          newOccurrencesCompleted: nextCompleted,
        );
        await (update(recurringWorkflows)
              ..where((t) => t.id.equals(workflowId)))
            .write(
          RecurringWorkflowsCompanion(
            occurrencesCompleted: Value(nextCompleted),
            nextRunAt: Value(nextRun),
            lastRunAt: Value(baseDate),
            lastError: const Value(null),
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
      }

      return createdBundles;
    });
  }

  Future<int> runDueAutoPostWorkflows(
    IdGenerator ids, {
    DateTime? asOfLocal,
  }) async {
    final nowLocal = asOfLocal ?? DateTime.now();
    final todayUtc = RecurrenceSchedule.normalizeUtcDate(nowLocal);
    final dueRows = await (select(recurringWorkflows)
          ..where(
            (t) =>
                t.isActive.equals(true) &
                t.executionBehavior
                    .equals(ExecutionBehavior.autoPostSilently.dbValue) &
                t.nextRunAt.isNotNull() &
                t.nextRunAt.isSmallerOrEqualValue(
                  todayUtc.millisecondsSinceEpoch,
                ),
          ))
        .get();

    var postedCount = 0;
    const maxCatchUpPerRule = 24;

    for (final row in dueRows) {
      for (var iter = 0; iter < maxCatchUpPerRule; iter++) {
        final current = await (select(recurringWorkflows)
              ..where((t) => t.id.equals(row.id)))
            .getSingleOrNull();
        if (current == null ||
            !current.isActive ||
            current.nextRunAt == null ||
            current.nextRunAt!.isAfter(todayUtc)) {
          break;
        }
        try {
          await executeWorkflow(
            workflowId: row.id,
            ids: ids,
            occurrenceDateUtc: current.nextRunAt,
            advanceSchedule: true,
          );
          postedCount++;
        } on LedgerFailureException catch (e) {
          await (update(recurringWorkflows)..where((t) => t.id.equals(row.id)))
              .write(
            RecurringWorkflowsCompanion(
              lastError: Value(e.failure.message),
              updatedAt: Value(DateTime.now().toUtc()),
            ),
          );
          break;
        } catch (e) {
          await (update(recurringWorkflows)..where((t) => t.id.equals(row.id)))
              .write(
            RecurringWorkflowsCompanion(
              lastError: Value('$e'),
              updatedAt: Value(DateTime.now().toUtc()),
            ),
          );
          break;
        }
      }
    }
    return postedCount;
  }

  Future<PersistedWorkflowBundle> _loadBundle(String workflowId) async {
    final wf = await (select(recurringWorkflows)
          ..where((t) => t.id.equals(workflowId)))
        .getSingle();
    final steps = await (select(recurringWorkflowSteps)
          ..where((t) => t.workflowId.equals(workflowId))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();
    return PersistedWorkflowBundle(workflow: wf, steps: steps);
  }
}

RecurringWorkflow mapWorkflowBundle(PersistedWorkflowBundle bundle) {
  final w = bundle.workflow;
  final weekdays = w.weekdaysCsv
      .split(',')
      .where((s) => s.trim().isNotEmpty)
      .map((s) => int.tryParse(s.trim()))
      .whereType<int>()
      .where((d) => d >= 1 && d <= 7)
      .toList(growable: false);

  return RecurringWorkflow(
    id: w.id,
    title: w.title,
    isActive: w.isActive,
    frequency: RecurrenceFrequency.fromDb(w.frequency),
    intervalCount: w.intervalCount,
    weekdays: weekdays,
    dayOfMonth: w.dayOfMonth,
    monthOfYear: w.monthOfYear,
    startDate: w.startDate,
    endDate: w.endDate,
    maxOccurrences: w.maxOccurrences,
    occurrencesCompleted: w.occurrencesCompleted,
    executionBehavior: ExecutionBehavior.fromDb(w.executionBehavior),
    nextRunAt: w.nextRunAt,
    lastRunAt: w.lastRunAt,
    lastError: w.lastError,
    createdAt: w.createdAt,
    updatedAt: w.updatedAt,
    steps: bundle.steps
        .map(
          (s) => RecurringWorkflowStep(
            id: s.id,
            workflowId: s.workflowId,
            sortOrder: s.sortOrder,
            stepType: WorkflowStepType.fromDb(s.stepType),
            amountMode: StepAmountMode.fromDb(s.amountMode),
            amountMinor: s.amountMinor,
            percentBps: s.percentBps,
            units: s.units,
            assetBuyBasis: s.assetBuyBasis == null
                ? null
                : AssetBuyBasis.fromDb(s.assetBuyBasis!),
            unitPriceOverride: s.unitPriceOverride,
            feeMinor: s.feeMinor,
            accountId: s.accountId,
            toAccountId: s.toAccountId,
            categoryId: s.categoryId,
            toCategoryId: s.toCategoryId,
            assetId: s.assetId,
            memo: s.memo,
          ),
        )
        .toList(growable: false),
  );
}
