import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/database_connection.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/presentation/screens/accounts_and_tools_screen.dart';
import 'package:moneymanager_mobile/features/categories/data/repositories/category_repository_impl.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/investments/data/repositories/investment_repository_impl.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/data/repositories/ledger_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_account_transfer_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_balance_adjustment_usecase.dart';
import 'package:moneymanager_mobile/features/market_sync/data/repositories/market_cache_repository_impl.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';
import 'package:moneymanager_mobile/features/recurring/data/repositories/recurring_repository_impl.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';

void main() {
  late AppDatabase db;
  late AccountRepositoryImpl accountRepo;
  late CategoryRepositoryImpl categoryRepo;
  late InvestmentRepositoryImpl investmentRepo;
  late LedgerRepositoryImpl ledgerRepo;
  late MarketCacheRepositoryImpl marketCacheRepo;
  late RecurringRepositoryImpl recurringRepo;

  setUp(() async {
    db = AppDatabase(openInMemoryConnection());
    final ids = UuidV4Generator();
    accountRepo = AccountRepositoryImpl(db.accountDao, ids);
    categoryRepo = CategoryRepositoryImpl(db.categoryDao, ids);
    investmentRepo = InvestmentRepositoryImpl(db.investmentDao, ids);
    ledgerRepo = LedgerRepositoryImpl(db.ledgerDao, ids);
    marketCacheRepo = MarketCacheRepositoryImpl(db.marketCacheDao);
    recurringRepo = RecurringRepositoryImpl(db.recurringDao, ids);
  });

  tearDown(() async {
    await db.close();
  });

  test(
      'empty account deletes cleanly, archive enforces zero cash & holdings and pauses recurring rules',
      () async {
    final nowUtc = DateTime.now().toUtc();

    final unused = (await accountRepo.createAccount(
      name: 'Unused Wallet',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final emptyImpact = (await accountRepo.inspectDeletionImpact(unused.id))
        .valueOrNull!;
    expect(emptyImpact.isEmptyAccount, isTrue);
    expect((await accountRepo.deleteAccount(id: unused.id)).isSuccess, isTrue);
    expect((await accountRepo.getById(unused.id)).valueOrNull, isNull);

    final rdn = (await accountRepo.createAccount(
      name: 'Stockbit RDN',
      accountType: AccountType.investment,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final idxCat = (await categoryRepo.createCategory(
      name: 'IDX Stocks',
      rootCategoryType: CategoryType.investment,
    ))
        .valueOrNull!;
    final bbca = (await investmentRepo.createAsset(
      ticker: 'BBCA',
      name: 'Bank Central Asia',
      assetClass: AssetClass.stock,
      currency: 'IDR',
      priceSource: PriceSource.manual,
      initialPrice: Decimal.fromInt(10000),
    ))
        .valueOrNull!;

    // Fund 5M and buy 100 BBCA @ 10,000 -> cash 4M, open holding 100 units.
    await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: rdn.id,
        amountMinor: 5000000,
        occurredAt: nowUtc,
      ),
    );
    await ledgerRepo.recordAssetBuy(
      RecordAssetBuyCommand(
        accountId: rdn.id,
        categoryId: idxCat.id,
        assetId: bbca.id,
        units: Decimal.fromInt(100),
        unitPrice: Decimal.fromInt(10000),
        occurredAt: nowUtc,
      ),
    );

    // Link an active recurring workflow to RDN.
    final createdWf = await recurringRepo.saveWorkflow(
      SaveRecurringWorkflowCommand(
        title: 'Monthly RDN Topup',
        frequency: RecurrenceFrequency.monthly,
        intervalCount: 1,
        dayOfMonth: 5,
        startDate: nowUtc.add(const Duration(days: 5)),
        executionBehavior: ExecutionBehavior.autoPostSilently,
        steps: [
          SaveRecurringWorkflowStepInput(
            stepType: WorkflowStepType.deposit,
            amountMode: StepAmountMode.fixed,
            amountMinor: 1000000,
            accountId: rdn.id,
          ),
        ],
      ),
    );
    expect(createdWf.isSuccess, isTrue);

    // Archiving with open holdings is rejected.
    final archiveHoldingErr = await accountRepo.archiveAccount(rdn.id);
    expect(archiveHoldingErr.failureOrNull, isA<ValidationFailure>());

    // Sell all 100 BBCA @ 10,000 -> holdings = 0, cash = 5M -> still rejected (non-zero cash).
    await ledgerRepo.recordAssetSell(
      RecordAssetSellCommand(
        accountId: rdn.id,
        categoryId: idxCat.id,
        assetId: bbca.id,
        units: Decimal.fromInt(100),
        unitPrice: Decimal.fromInt(10000),
        occurredAt: nowUtc,
      ),
    );
    final archiveCashErr = await accountRepo.archiveAccount(rdn.id);
    expect(archiveCashErr.failureOrNull, isA<ValidationFailure>());

    // Reconcile cash down to 0 -> archiving now succeeds and pauses recurring rule!
    await ledgerRepo.recordBalanceAdjustment(
      RecordBalanceAdjustmentCommand(
        accountId: rdn.id,
        actualBalanceMinor: 0,
        occurredAt: nowUtc,
      ),
    );
    final archivedRes = await accountRepo.archiveAccount(rdn.id);
    expect(archivedRes.valueOrNull, 1);

    final activeList = await accountRepo.watchAccountsWithBalances().first;
    expect(activeList.any((e) => e.account.id == rdn.id), isFalse);

    final allList = await accountRepo
        .watchAccountsWithBalances(includeArchived: true)
        .first;
    expect(
      allList.singleWhere((e) => e.account.id == rdn.id).account.isArchived,
      isTrue,
    );

    final pausedWf = (await recurringRepo.watchWorkflows().first).single;
    expect(pausedWf.isActive, isFalse);

    // Restore works cleanly.
    expect(
      (await accountRepo.setArchived(id: rdn.id, isArchived: false)).isSuccess,
      isTrue,
    );
    final restoredList = await accountRepo.watchAccountsWithBalances().first;
    expect(restoredList.any((e) => e.account.id == rdn.id), isTrue);
  });

  test(
      'deleteAccount(deleteHistory: true) atomically deletes history, paired transfers, and trades with zero FK violations',
      () async {
    final nowUtc = DateTime.now().toUtc();

    final bca = (await accountRepo.createAccount(
      name: 'Bank BCA',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final gopay = (await accountRepo.createAccount(
      name: 'GoPay',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;

    await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: bca.id,
        amountMinor: 5000000,
        occurredAt: nowUtc,
      ),
    );
    await ledgerRepo.recordAccountTransfer(
      RecordAccountTransferCommand(
        fromAccountId: bca.id,
        toAccountId: gopay.id,
        fromAmountMinor: 1000000,
        toAmountMinor: 1000000,
        occurredAt: nowUtc,
      ),
    );

    final impact = (await accountRepo.inspectDeletionImpact(bca.id)).valueOrNull!;
    expect(impact.transactionCount, 2);
    expect(impact.crossAccountTransferCount, 1);
    expect(impact.cashBalanceMinor, 4000000);

    // Empty account allows changing name, type, and currency cleanly.
    final emptyWallet = (await accountRepo.createAccount(
      name: 'Temp Wallet',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final editableRes = await accountRepo.updateAccount(
      id: emptyWallet.id,
      name: 'USD Brokerage',
      accountType: AccountType.investment,
      currency: 'USD',
    );
    expect(editableRes.valueOrNull!.name, 'USD Brokerage');
    expect(editableRes.valueOrNull!.accountType, AccountType.investment);
    expect(editableRes.valueOrNull!.currency, 'USD');

    // Account with history allows renaming, but blocks changing type/currency.
    final renameRes = await accountRepo.updateAccount(
      id: bca.id,
      name: 'BCA Main',
    );
    expect(renameRes.valueOrNull!.name, 'BCA Main');
    final blockedCcy = await accountRepo.updateAccount(
      id: bca.id,
      currency: 'USD',
    );
    expect(blockedCcy.failureOrNull, isA<ValidationFailure>());

    // Without deleteHistory flag, refuses to wipe history.
    final refused = await accountRepo.deleteAccount(
      id: bca.id,
      deleteHistory: false,
    );
    expect(refused.failureOrNull, isA<ValidationFailure>());

    // With deleteHistory: true, erases BCA and cascades paired transfer on GoPay.
    final deleted = await accountRepo.deleteAccount(
      id: bca.id,
      deleteHistory: true,
    );
    expect(deleted.isSuccess, isTrue);

    final gopayBalance =
        (await ledgerRepo.getAccountCashBalanceMinor(gopay.id)).valueOrNull;
    expect(gopayBalance, 0);

    final fkIssues = await db.customSelect('PRAGMA foreign_key_check;').get();
    expect(fkIssues, isEmpty);
  });

  testWidgets(
      'AccountsAndToolsScreen settles cash balance via transfer and archives, then restores from Archived tab',
      (tester) async {
    final nowUtc = DateTime.now().toUtc();
    final bca = (await accountRepo.createAccount(
      name: 'Bank BCA',
      accountType: AccountType.daily,
      currency: 'IDR',
    ))
        .valueOrNull!;
    await accountRepo.createAccount(
      name: 'GoPay',
      accountType: AccountType.daily,
      currency: 'IDR',
    );
    await ledgerRepo.recordDeposit(
      RecordDepositCommand(
        accountId: bca.id,
        amountMinor: 2500000,
        occurredAt: nowUtc,
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountRepositoryProvider.overrideWithValue(accountRepo),
          ledgerRepositoryProvider.overrideWithValue(ledgerRepo),
          marketCacheRepositoryProvider.overrideWithValue(marketCacheRepo),
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          allFxRatesProvider.overrideWith((_) => Stream.value(const <FxRate>[])),
          recordAccountTransferUseCaseProvider.overrideWithValue(
            RecordAccountTransferUseCase(ledgerRepo),
          ),
          recordBalanceAdjustmentUseCaseProvider.overrideWithValue(
            RecordBalanceAdjustmentUseCase(ledgerRepo),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const AccountsAndToolsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Bank BCA'), findsOneWidget);
    expect(find.text('GoPay'), findsOneWidget);
    expect(find.textContaining('DAILY ·'), findsNothing);
    expect(find.textContaining('INVESTMENT ·'), findsNothing);
    expect(
      tester.getTopLeft(find.text('IDR').first).dx,
      greaterThan(tester.getTopLeft(find.text('Bank BCA')).dx),
    );

    // Open New Account dialog, verify 20-char limit, and Cancel cleanly without dispose crash.
    await tester.tap(find.byTooltip('Add Account'));
    await tester.pumpAndSettle();
    expect(find.text('New Account'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Account Name'),
      '12345678901234567890EXTRA',
    );
    final newNameField = tester.widget<TextField>(
      find.widgetWithText(TextField, 'Account Name'),
    );
    expect(newNameField.controller?.text, '12345678901234567890');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('New Account'), findsNothing);

    // Edit Account name directly via visible Edit button.
    await tester.tap(find.byTooltip('Edit Account').first);
    await tester.pumpAndSettle();
    expect(find.text('Edit Account'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Account Name'),
      'BCA Primary',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('BCA Primary'), findsOneWidget);

    await tester.tap(find.byTooltip('Close / Delete Account').first);
    await tester.pumpAndSettle();

    expect(find.text('Close or Delete "BCA Primary"'), findsOneWidget);
    expect(find.text('Settle & Archive Account'), findsOneWidget);

    await tester.tap(find.text('Settle & Archive Account'));
    await tester.pumpAndSettle();

    // BCA Primary is archived; GoPay now holds 2,500,000.
    expect(find.text('BCA Primary'), findsNothing);
    expect(find.text('IDR 2,500,000'), findsWidgets);

    // Open Archived tab & Restore BCA Primary.
    await tester.tap(find.text('Archived'));
    await tester.pumpAndSettle();
    expect(find.text('BCA Primary'), findsOneWidget);

    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    expect(find.text('BCA Primary'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(Duration.zero);
  });

  test('createAccount & updateAccount reject non-3-letter ISO currency codes',
      () async {
    for (final invalid in ['Rp 1000000', 'DOLLAR', '123', 'ID', r'US$']) {
      final res = await accountRepo.createAccount(
        name: 'Test Wallet',
        accountType: AccountType.daily,
        currency: invalid,
      );
      expect(res.isSuccess, isFalse);
      expect(res.failureOrNull, isA<ValidationFailure>());
    }

    final ok = await accountRepo.createAccount(
      name: 'Valid Account',
      accountType: AccountType.daily,
      currency: ' sgd ',
    );
    expect(ok.isSuccess, isTrue);
    expect(ok.valueOrNull!.currency, 'SGD');

    final updInvalid = await accountRepo.updateAccount(
      id: ok.valueOrNull!.id,
      currency: 'Rp 100',
    );
    expect(updInvalid.isSuccess, isFalse);
    expect(updInvalid.failureOrNull, isA<ValidationFailure>());

    final tooLongCreate = await accountRepo.createAccount(
      name: '123456789012345678901',
      accountType: AccountType.daily,
      currency: 'IDR',
    );
    expect(tooLongCreate.isSuccess, isFalse);
    expect(tooLongCreate.failureOrNull, isA<ValidationFailure>());

    final tooLongUpdate = await accountRepo.updateAccount(
      id: ok.valueOrNull!.id,
      name: '123456789012345678901',
    );
    expect(tooLongUpdate.isSuccess, isFalse);
    expect(tooLongUpdate.failureOrNull, isA<ValidationFailure>());
  });
}
