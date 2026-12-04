import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_position.dart';
import 'package:moneymanager_mobile/features/investments/domain/repositories/investment_repository.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/split_template.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_account_transfer_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_asset_buy_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_asset_sell_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_balance_adjustment_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_category_reallocation_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_deposit_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_dividend_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_withdrawal_usecase.dart';

class MockLedgerRepository extends Mock implements LedgerRepository {}

class MockInvestmentRepository extends Mock implements InvestmentRepository {}

void main() {
  late MockLedgerRepository ledgerRepo;
  late MockInvestmentRepository investmentRepo;
  final now = DateTime.utc(2026, 12, 4);

  final dummyTx = LedgerTransaction(
    id: 'tx-1',
    txType: TransactionType.deposit,
    occurredAt: now,
    description: 'Test',
    baseCurrency: 'IDR',
    txCurrency: 'IDR',
    fxRateToBase: Decimal.one,
    createdAt: now,
    entries: const [],
  );

  setUpAll(() {
    registerFallbackValue(
      RecordDepositCommand(
        accountId: 'acc',
        splits: const [],
        occurredAt: DateTime.utc(2026),
      ),
    );
    registerFallbackValue(
      RecordWithdrawalCommand(
        accountId: 'acc',
        lines: const [],
        occurredAt: DateTime.utc(2026),
      ),
    );
    registerFallbackValue(
      RecordAccountTransferCommand(
        fromAccountId: 'a',
        toAccountId: 'b',
        categoryId: 'c',
        fromAmountMinor: 1,
        toAmountMinor: 1,
        occurredAt: DateTime.utc(2026),
      ),
    );
    registerFallbackValue(
      RecordCategoryReallocationCommand(
        accountId: 'a',
        fromCategoryId: 'c1',
        toCategoryId: 'c2',
        amountMinor: 1,
        occurredAt: DateTime.utc(2026),
      ),
    );
    registerFallbackValue(
      RecordAssetBuyCommand(
        accountId: 'a',
        categoryId: 'c',
        assetId: 'as',
        units: Decimal.one,
        unitPrice: Decimal.one,
        occurredAt: DateTime.utc(2026),
      ),
    );
    registerFallbackValue(
      RecordAssetSellCommand(
        accountId: 'a',
        categoryId: 'c',
        assetId: 'as',
        units: Decimal.one,
        unitPrice: Decimal.one,
        occurredAt: DateTime.utc(2026),
      ),
    );
    registerFallbackValue(
      RecordDividendCommand(
        accountId: 'a',
        categoryId: 'c',
        assetId: 'as',
        grossAmountMinor: 1,
        occurredAt: DateTime.utc(2026),
      ),
    );
    registerFallbackValue(
      RecordBalanceAdjustmentCommand(
        accountId: 'a',
        categoryId: 'c',
        actualBalanceMinor: 0,
        occurredAt: DateTime.utc(2026),
      ),
    );
  });

  setUp(() {
    ledgerRepo = MockLedgerRepository();
    investmentRepo = MockInvestmentRepository();
  });

  test('RecordDepositUseCase splits payday template without rounding leakage',
      () async {
    final useCase = RecordDepositUseCase(ledgerRepo);
    final template = SplitTemplate(
      id: 'tpl-1',
      name: 'Salary Split',
      items: const [
        SplitTemplateItem(
          id: 'i1',
          templateId: 'tpl-1',
          categoryId: 'cat-exp',
          allocationBps: 5000,
        ),
        SplitTemplateItem(
          id: 'i2',
          templateId: 'tpl-1',
          categoryId: 'cat-sav',
          allocationBps: 2000,
        ),
        SplitTemplateItem(
          id: 'i3',
          templateId: 'tpl-1',
          categoryId: 'cat-inv',
          allocationBps: 3000,
        ),
      ],
      createdAt: now,
      updatedAt: now,
    );

    when(() => ledgerRepo.getSplitTemplateById('tpl-1'))
        .thenAnswer((_) async => Success(template));
    when(() => ledgerRepo.recordDeposit(any()))
        .thenAnswer((_) async => Success(dummyTx));

    final res = await useCase.executeFromTemplate(
      accountId: 'acc-bca',
      totalAmountMinor: 10001,
      templateId: 'tpl-1',
      occurredAt: now,
    );

    expect(res.isSuccess, isTrue);
    final captured = verify(() => ledgerRepo.recordDeposit(captureAny()))
        .captured
        .single as RecordDepositCommand;
    final sum = captured.splits.fold<int>(0, (acc, s) => acc + s.amountMinor);
    expect(sum, 10001);
    expect(captured.splits.map((s) => s.amountMinor).toList(), [5001, 2000, 3000]);
  });

  test('RecordWithdrawalUseCase rejects empty or non-positive lines', () async {
    final useCase = RecordWithdrawalUseCase(ledgerRepo);
    final emptyRes = await useCase.execute(
      RecordWithdrawalCommand(
        accountId: 'acc',
        lines: const [],
        occurredAt: now,
      ),
    );
    expect(emptyRes.failureOrNull, isA<ValidationFailure>());

    final zeroRes = await useCase.execute(
      RecordWithdrawalCommand(
        accountId: 'acc',
        lines: const [CategorySplitAllocation(categoryId: 'c1', amountMinor: 0)],
        occurredAt: now,
      ),
    );
    expect(zeroRes.failureOrNull, isA<ValidationFailure>());
  });

  test('RecordAccountTransferUseCase rejects identical accounts', () async {
    final useCase = RecordAccountTransferUseCase(ledgerRepo);
    final res = await useCase.execute(
      RecordAccountTransferCommand(
        fromAccountId: 'acc-1',
        toAccountId: 'acc-1',
        categoryId: 'cat-1',
        fromAmountMinor: 1000,
        toAmountMinor: 1000,
        occurredAt: now,
      ),
    );
    expect(res.failureOrNull, isA<ValidationFailure>());
  });

  test('RecordCategoryReallocationUseCase rejects identical categories',
      () async {
    final useCase = RecordCategoryReallocationUseCase(ledgerRepo);
    final res = await useCase.execute(
      RecordCategoryReallocationCommand(
        accountId: 'acc-1',
        fromCategoryId: 'cat-1',
        toCategoryId: 'cat-1',
        amountMinor: 1000,
        occurredAt: now,
      ),
    );
    expect(res.failureOrNull, isA<ValidationFailure>());
  });

  test('RecordAssetBuyUseCase rejects non-positive units or price', () async {
    final useCase = RecordAssetBuyUseCase(ledgerRepo);
    final res = await useCase.execute(
      RecordAssetBuyCommand(
        accountId: 'acc-1',
        categoryId: 'cat-1',
        assetId: 'asset-1',
        units: Decimal.zero,
        unitPrice: Decimal.fromInt(100),
        occurredAt: now,
      ),
    );
    expect(res.failureOrNull, isA<ValidationFailure>());
  });

  test('RecordAssetSellUseCase rejects overselling held units', () async {
    final useCase = RecordAssetSellUseCase(ledgerRepo, investmentRepo);
    when(
      () => investmentRepo.getPosition(
        accountId: 'acc-1',
        categoryId: 'cat-1',
        assetId: 'asset-1',
      ),
    ).thenAnswer(
      (_) async => Success(
        AssetPosition(
          id: 'pos-1',
          accountId: 'acc-1',
          categoryId: 'cat-1',
          assetId: 'asset-1',
          unitsHeld: Decimal.fromInt(5),
          totalCostBasisMinor: 50000,
          realizedPlMinor: 0,
          totalDividendsMinor: 0,
          currency: 'IDR',
          updatedAt: now,
        ),
      ),
    );

    final res = await useCase.execute(
      RecordAssetSellCommand(
        accountId: 'acc-1',
        categoryId: 'cat-1',
        assetId: 'asset-1',
        units: Decimal.fromInt(10),
        unitPrice: Decimal.fromInt(12000),
        occurredAt: now,
      ),
    );
    expect(res.failureOrNull, isA<InsufficientHoldingsFailure>());
    verifyNever(() => ledgerRepo.recordAssetSell(any()));
  });

  test('RecordDividendUseCase validates fee < grossAmountMinor', () async {
    final useCase = RecordDividendUseCase(ledgerRepo);
    final res = await useCase.execute(
      RecordDividendCommand(
        accountId: 'acc-1',
        categoryId: 'cat-1',
        assetId: 'asset-1',
        grossAmountMinor: 1000,
        feeMinor: 1000,
        occurredAt: now,
      ),
    );
    expect(res.failureOrNull, isA<ValidationFailure>());
  });

  test('RecordBalanceAdjustmentUseCase delegates to repository', () async {
    final useCase = RecordBalanceAdjustmentUseCase(ledgerRepo);
    when(() => ledgerRepo.recordBalanceAdjustment(any()))
        .thenAnswer((_) async => const Success(null));

    final res = await useCase.execute(
      RecordBalanceAdjustmentCommand(
        accountId: 'acc-1',
        categoryId: 'cat-1',
        actualBalanceMinor: 50000,
        occurredAt: now,
      ),
    );
    expect(res.isSuccess, isTrue);
    verify(() => ledgerRepo.recordBalanceAdjustment(any())).called(1);
  });
}
