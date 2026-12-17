import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/recurring/data/repositories/recurring_repository_impl.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';

class _SeqIdGen implements IdGenerator {
  int _counter = 0;
  @override
  String nextId() => 'id-${++_counter}';
}

void main() {
  late AppDatabase db;
  late RecurringRepositoryImpl repo;
  late _SeqIdGen ids;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    ids = _SeqIdGen();
    repo = RecurringRepositoryImpl(db.recurringDao, ids);

    final now = DateTime.utc(2026, 12, 1);
    await db.into(db.accounts).insert(
          AccountsCompanion.insert(
            id: 'acc-bca',
            name: 'Bank BCA',
            accountType: AccountType.daily.dbValue,
            currency: 'IDR',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.accounts).insert(
          AccountsCompanion.insert(
            id: 'acc-rdn',
            name: 'Stockbit RDN',
            accountType: AccountType.investment.dbValue,
            currency: 'IDR',
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.categories).insert(
          CategoriesCompanion.insert(
            id: 'cat-food',
            name: 'Food',
            categoryType: CategoryType.expense.dbValue,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.categories).insert(
          CategoriesCompanion.insert(
            id: 'cat-inv',
            name: 'Stocks',
            categoryType: CategoryType.investment.dbValue,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.assets).insert(
          AssetsCompanion.insert(
            id: 'asset-bbca',
            ticker: 'BBCA.JK',
            name: 'Bank Central Asia',
            assetClass: AssetClass.stock.dbValue,
            currency: 'IDR',
            priceSource: PriceSource.manual.dbValue,
            lastPrice: Value(Decimal.fromInt(10000)),
            createdAt: now,
            updatedAt: now,
          ),
        );
  });

  tearDown(() async => db.close());

  test(
      'executes multi-step Payday workflow (Deposit -> Fixed Transfer -> Cash-Budget Asset Buy) atomically',
      () async {
    final savedRes = await repo.saveWorkflow(
      SaveRecurringWorkflowCommand(
        title: 'Monthly Payday Automation',
        frequency: RecurrenceFrequency.monthly,
        intervalCount: 1,
        dayOfMonth: 10,
        startDate: DateTime.utc(2026, 12, 10),
        executionBehavior: ExecutionBehavior.askConfirmation,
        steps: const [
          SaveRecurringWorkflowStepInput(
            stepType: WorkflowStepType.deposit,
            amountMode: StepAmountMode.fixed,
            amountMinor: 10000000,
            accountId: 'acc-bca',
            memo: 'Salary',
          ),
          SaveRecurringWorkflowStepInput(
            stepType: WorkflowStepType.accountTransfer,
            amountMode: StepAmountMode.fixed,
            amountMinor: 2000000, // 2,000,000 IDR fixed transfer
            accountId: 'acc-bca',
            toAccountId: 'acc-rdn',
            memo: 'Invest',
          ),
          SaveRecurringWorkflowStepInput(
            stepType: WorkflowStepType.assetBuy,
            amountMode: StepAmountMode.fixed,
            amountMinor: 1500000, // Buys 150 units @ 10,000 IDR
            assetBuyBasis: AssetBuyBasis.cashBudget,
            accountId: 'acc-rdn',
            categoryId: 'cat-inv',
            assetId: 'asset-bbca',
          ),
        ],
      ),
    );
    expect(savedRes.isSuccess, isTrue);
    final wf = savedRes.valueOrNull!;
    expect(wf.nextRunAt, DateTime.utc(2026, 12, 10));

    final execRes = await repo.executeWorkflowNow(
      workflowId: wf.id,
      occurrenceDateUtc: wf.nextRunAt,
      advanceSchedule: true,
    );
    expect(execRes.isSuccess, isTrue);
    final posted = execRes.valueOrNull!;
    expect(posted.length, 3);

    // Bank BCA cash: +10,000,000 - 2,000,000 = 8,000,000 IDR.
    expect(await db.ledgerDao.getAccountCashBalanceMinor('acc-bca'), 8000000);
    // Stockbit RDN cash: +2,000,000 - 1,500,000 = 500,000 IDR.
    expect(await db.ledgerDao.getAccountCashBalanceMinor('acc-rdn'), 500000);

    // Position created for 150 units of BBCA.JK!
    final positions = await db.select(db.assetLotsOrPositions).get();
    expect(positions.single.unitsHeld, Decimal.fromInt(150));
    expect(positions.single.totalCostBasisMinor, 1500000);

    // nextRunAt advanced to Jan 10, 2027.
    final updatedRows = await db.select(db.recurringWorkflows).get();
    expect(updatedRows.single.nextRunAt, DateTime.utc(2027, 1, 10));
    expect(updatedRows.single.occurrencesCompleted, 1);
  });

  test('rolls back entire multi-step batch when a later step fails', () async {
    final wfRes = await repo.saveWorkflow(
      SaveRecurringWorkflowCommand(
        title: 'Atomic Failure Check',
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 1,
        startDate: DateTime.utc(2026, 12, 1),
        executionBehavior: ExecutionBehavior.autoPostSilently,
        steps: const [
          SaveRecurringWorkflowStepInput(
            stepType: WorkflowStepType.deposit,
            amountMode: StepAmountMode.fixed,
            amountMinor: 500000,
            accountId: 'acc-bca',
          ),
          SaveRecurringWorkflowStepInput(
            stepType: WorkflowStepType.accountTransfer,
            amountMode: StepAmountMode.fixed,
            amountMinor: 2000000, // Exceeds 500,000 BCA balance!
            accountId: 'acc-bca',
            toAccountId: 'acc-rdn',
          ),
        ],
      ),
    );
    final wf = wfRes.valueOrNull!;
    final runRes = await repo.executeWorkflowNow(workflowId: wf.id);
    expect(runRes.isFailure, isTrue);

    // Zero partial Deposit transactions leaked!
    expect(await db.select(db.transactions).get(), isEmpty);
    expect(await db.ledgerDao.getAccountCashBalanceMinor('acc-bca'), 0);
  });

  test('runDueAutoPostWorkflows auto-posts overdue auto_post rules and leaves ask_confirmation pending', () async {
    await repo.saveWorkflow(
      SaveRecurringWorkflowCommand(
        title: 'Auto Rent Outflow',
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 1,
        startDate: DateTime.utc(2026, 12, 1),
        executionBehavior: ExecutionBehavior.autoPostSilently,
        steps: const [
          SaveRecurringWorkflowStepInput(
            stepType: WorkflowStepType.deposit,
            amountMode: StepAmountMode.fixed,
            amountMinor: 1000000,
            accountId: 'acc-bca',
          ),
          SaveRecurringWorkflowStepInput(
            stepType: WorkflowStepType.withdrawal,
            amountMode: StepAmountMode.fixed,
            amountMinor: 400000,
            accountId: 'acc-bca',
            categoryId: 'cat-food',
          ),
        ],
      ),
    );
    await repo.saveWorkflow(
      SaveRecurringWorkflowCommand(
        title: 'Confirm Bonus Split',
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 1,
        startDate: DateTime.utc(2026, 12, 1),
        executionBehavior: ExecutionBehavior.askConfirmation,
        steps: const [
          SaveRecurringWorkflowStepInput(
            stepType: WorkflowStepType.deposit,
            amountMode: StepAmountMode.fixed,
            amountMinor: 500000,
            accountId: 'acc-bca',
          ),
        ],
      ),
    );

    final runCountRes = await repo.runDueAutoPostWorkflows(
      asOfLocal: DateTime(2026, 12, 10),
    );
    expect(runCountRes.valueOrNull, 1);

    // Only Auto Rent Outflow ran (+1,000,000 - 400,000 = 600,000).
    expect(await db.ledgerDao.getAccountCashBalanceMinor('acc-bca'), 600000);
    final rows = await db.select(db.recurringWorkflows).get();
    final confirmRule =
        rows.firstWhere((r) => r.title == 'Confirm Bonus Split');
    expect(confirmRule.nextRunAt, DateTime.utc(2026, 12, 1));
    expect(confirmRule.occurrencesCompleted, 0);
  });

  test('watchWorkflows preserves creation date order after pausing an active workflow', () async {
    final first = (await repo.saveWorkflow(
      SaveRecurringWorkflowCommand(
        title: 'First Created Rule',
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 5,
        startDate: DateTime.utc(2026, 12, 5),
        executionBehavior: ExecutionBehavior.autoPostSilently,
        steps: const [
          SaveRecurringWorkflowStepInput(
            stepType: WorkflowStepType.deposit,
            amountMode: StepAmountMode.fixed,
            amountMinor: 100000,
            accountId: 'acc-bca',
          ),
        ],
      ),
    ))
        .valueOrNull!;

    // Ensure distinct created_at millisecond ordering between inserts.
    await Future<void>.delayed(const Duration(milliseconds: 10));

    final second = (await repo.saveWorkflow(
      SaveRecurringWorkflowCommand(
        title: 'Second Created Rule',
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 1,
        startDate: DateTime.utc(2026, 12, 1),
        executionBehavior: ExecutionBehavior.autoPostSilently,
        steps: const [
          SaveRecurringWorkflowStepInput(
            stepType: WorkflowStepType.deposit,
            amountMode: StepAmountMode.fixed,
            amountMinor: 200000,
            accountId: 'acc-bca',
          ),
        ],
      ),
    ))
        .valueOrNull!;

    // Toggle the top item (newest created) off — order must remain [second, first].
    await repo.setWorkflowActive(workflowId: second.id, isActive: false);

    final listed = await repo.watchWorkflows().first;
    expect(listed.map((w) => w.id).toList(), [second.id, first.id]);
  });

  test('executeWorkflowNow records actual execution time of day instead of noon', () async {
    final wf = (await repo.saveWorkflow(
      SaveRecurringWorkflowCommand(
        title: 'Timed Bill',
        frequency: RecurrenceFrequency.monthly,
        dayOfMonth: 1,
        startDate: DateTime.utc(2026, 12, 1),
        executionBehavior: ExecutionBehavior.autoPostSilently,
        steps: const [
          SaveRecurringWorkflowStepInput(
            stepType: WorkflowStepType.deposit,
            amountMode: StepAmountMode.fixed,
            amountMinor: 150000,
            accountId: 'acc-bca',
          ),
        ],
      ),
    ))
        .valueOrNull!;

    final beforeRun = DateTime.now();
    await repo.executeWorkflowNow(
      workflowId: wf.id,
      occurrenceDateUtc: DateTime.utc(
        beforeRun.year,
        beforeRun.month,
        beforeRun.day,
      ),
    );
    final afterRun = DateTime.now();

    final txRows = await db.select(db.transactions).get();
    expect(txRows.length, 1);
    final occurred = txRows.single.occurredAt.toUtc();
    expect(
      occurred.millisecondsSinceEpoch,
      greaterThanOrEqualTo(beforeRun.toUtc().millisecondsSinceEpoch),
    );
    expect(
      occurred.millisecondsSinceEpoch,
      lessThanOrEqualTo(afterRun.toUtc().millisecondsSinceEpoch),
    );
  });
}
