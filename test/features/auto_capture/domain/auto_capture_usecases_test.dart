import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/auto_capture/data/repositories/auto_capture_repository_impl.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/usecases/auto_capture_usecases.dart';
import 'package:moneymanager_mobile/features/categories/data/repositories/category_repository_impl.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/ledger/data/repositories/ledger_repository_impl.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_account_transfer_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_deposit_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_withdrawal_usecase.dart';

void main() {
  late AppDatabase db;
  late AccountRepositoryImpl accountRepo;
  late CategoryRepositoryImpl categoryRepo;
  late LedgerRepositoryImpl ledgerRepo;
  late AutoCaptureRepositoryImpl captureRepo;
  late ProcessCapturedAlertUseCase processUseCase;
  late ApproveCapturedNotificationUseCase approveUseCase;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    final ids = UuidV4Generator();
    accountRepo = AccountRepositoryImpl(db.accountDao, ids);
    categoryRepo = CategoryRepositoryImpl(db.categoryDao, ids);
    ledgerRepo = LedgerRepositoryImpl(db.ledgerDao, ids);
    captureRepo = AutoCaptureRepositoryImpl(db.autoCaptureDao, ids);

    processUseCase = ProcessCapturedAlertUseCase(
      captureRepository: captureRepo,
      accountRepository: accountRepo,
      recordWithdrawal: RecordWithdrawalUseCase(ledgerRepo),
      recordDeposit: RecordDepositUseCase(ledgerRepo),
    );
    approveUseCase = ApproveCapturedNotificationUseCase(
      captureRepository: captureRepo,
      recordWithdrawal: RecordWithdrawalUseCase(ledgerRepo),
      recordDeposit: RecordDepositUseCase(ledgerRepo),
      recordTransfer: RecordAccountTransferUseCase(ledgerRepo),
    );
  });

  tearDown(() async => db.close());

  test('auto-posts matched alert, deduplicates repeat, and queues unmatched or top-up for review', () async {
    final bank = (await accountRepo.createAccount(
      name: 'Bank Utama',
      accountType: AccountType.daily,
      subtype: AccountSubtype.bank,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final gopay = (await accountRepo.createAccount(
      name: 'Dompet Saya',
      accountType: AccountType.daily,
      subtype: AccountSubtype.eWallet,
      currency: 'IDR',
    ))
        .valueOrNull!;
    final jajan = (await categoryRepo.createCategory(
      name: 'Jajan',
      rootCategoryType: CategoryType.expense,
    ))
        .valueOrNull!;

    final recordDeposit = RecordDepositUseCase(ledgerRepo);
    await recordDeposit.execute(
      RecordDepositCommand(
        accountId: bank.id,
        amountMinor: 1000000,
        occurredAt: DateTime.utc(2026, 12, 22, 6, 0),
        description: 'Seed',
      ),
    );
    await recordDeposit.execute(
      RecordDepositCommand(
        accountId: gopay.id,
        amountMinor: 500000,
        occurredAt: DateTime.utc(2026, 12, 22, 6, 0),
        description: 'Seed',
      ),
    );

    await captureRepo.saveAccountRule(
      aliasPattern: 'com.gojek.app',
      matchTarget: CaptureMatchTarget.packageName,
      accountId: gopay.id,
    );
    await captureRepo.saveCategoryRule(
      keywordPattern: 'grabfood',
      categoryId: jajan.id,
    );

    // 1) Matched notification auto-posts immediately
    final alert = RawIncomingAlert(
      sourceType: CaptureSourceType.androidNotification,
      packageName: 'com.gojek.app',
      appTitle: 'GoPay',
      rawText: 'Pembayaran Rp 45.000 di GrabFood via GoPay berhasil',
      receivedAt: DateTime.utc(2026, 12, 22, 6, 30),
    );
    final res1 = await processUseCase.execute(alert, autoPostMatched: true);
    expect(res1.isSuccess, isTrue);
    expect(res1.valueOrNull!.autoPosted, isTrue);

    final gopayBalanceAfter =
        (await ledgerRepo.getAccountCashBalanceMinor(gopay.id)).valueOrNull;
    expect(gopayBalanceAfter, 455000);

    // 2) Identical notification 1 minute later is deduplicated
    final dupRes = await processUseCase.execute(
      RawIncomingAlert(
        sourceType: CaptureSourceType.androidNotification,
        packageName: 'com.gojek.app',
        appTitle: 'GoPay',
        rawText: 'Pembayaran Rp 45.000 di GrabFood via GoPay berhasil',
        receivedAt: DateTime.utc(2026, 12, 22, 6, 30, 30),
      ),
      autoPostMatched: true,
    );
    expect(dupRes.valueOrNull, isNull);

    // 3) Top-Up notification stays pending even when account rule matches
    final topUpRes = await processUseCase.execute(
      RawIncomingAlert(
        sourceType: CaptureSourceType.androidNotification,
        packageName: 'com.gojek.app',
        appTitle: 'GoPay',
        rawText: 'Top up saldo Rp 200.000 berhasil',
        receivedAt: DateTime.utc(2026, 12, 22, 6, 35),
      ),
      autoPostMatched: true,
    );
    expect(topUpRes.valueOrNull!.autoPosted, isFalse);
    expect(topUpRes.valueOrNull!.capture.detectedTxType, CapturedTxType.topUp);

    // Approve Top-Up as Account Transfer from Bank Utama -> Dompet Saya
    final pendingList = await captureRepo.watchPendingCaptures().first;
    expect(pendingList.length, 1);

    final approveRes = await approveUseCase.execute(
      ApproveCapturedAlertCommand(
        captureId: pendingList.single.id,
        finalTxType: CapturedTxType.accountTransfer,
        accountId: gopay.id,
        fromAccountId: bank.id,
        amountMinor: 200000,
        occurredAt: pendingList.single.receivedAt,
        description: 'Top up GoPay',
      ),
    );
    expect(approveRes.isSuccess, isTrue);

    expect(
      (await ledgerRepo.getAccountCashBalanceMinor(bank.id)).valueOrNull,
      800000,
    );
    expect(
      (await ledgerRepo.getAccountCashBalanceMinor(gopay.id)).valueOrNull,
      655000,
    );
    expect(await captureRepo.watchPendingCaptureCount().first, 0);
  });

  test('executeBatch summarizes queued, auto-posted, and skipped alerts for notifications', () async {
    final summary = await processUseCase.executeBatch(
      [
        RawIncomingAlert(
          sourceType: CaptureSourceType.androidNotification,
          packageName: 'ovo.id',
          appTitle: 'OVO',
          rawText:
              'Yay, pembayaran sebesar Rp9.000 di FMI SINARMAS PLAZA telah berhasil',
          receivedAt: DateTime.utc(2026, 12, 22, 9, 50),
        ),
        RawIncomingAlert(
          sourceType: CaptureSourceType.androidNotification,
          packageName: 'com.whatsapp',
          appTitle: 'Mom',
          rawText: 'Halo sudah makan?',
          receivedAt: DateTime.utc(2026, 12, 22, 9, 50),
        ),
      ],
      autoPostMatched: true,
    );

    expect(summary.totalScanned, 2);
    expect(summary.inboxAdded, 1);
    expect(summary.autoPosted, 0);
    expect(summary.skippedOrDup, 1);
    expect(summary.hasCaptured, isTrue);
    expect(
      summary.buildNotificationBody(),
      'Fmi Sinarmas Plaza · IDR 9,000 — Tap to open Inbox',
    );
  });

  test('deduplicates Gmail OVO receipt against OVO notification while keeping standalone bank email alerts', () async {
    final ovoRes = await processUseCase.execute(
      RawIncomingAlert(
        sourceType: CaptureSourceType.androidNotification,
        packageName: 'ovo.id',
        appTitle: 'OVO',
        rawText:
            'Yay, pembayaran sebesar Rp9.000 di FMI SINARMAS PLAZA telah berhasil',
        receivedAt: DateTime.utc(2026, 12, 22, 10, 0),
      ),
      autoPostMatched: false,
    );
    expect(ovoRes.valueOrNull, isNotNull);

    // Same payment arrives 7 minutes later via Gmail notification
    final gmailDupRes = await processUseCase.execute(
      RawIncomingAlert(
        sourceType: CaptureSourceType.androidNotification,
        packageName: 'com.google.android.gm',
        appTitle: 'OVO',
        rawText:
            'Bukti transaksi Rp9.000 pembayaran merchant FMI telah berhasil',
        receivedAt: DateTime.utc(2026, 12, 22, 10, 7),
      ),
      autoPostMatched: false,
    );
    expect(gmailDupRes.valueOrNull, isNull);

    // Standalone bank email (different transaction, no matching prior alert) is kept
    final standaloneEmailRes = await processUseCase.execute(
      RawIncomingAlert(
        sourceType: CaptureSourceType.androidNotification,
        packageName: 'com.google.android.gm',
        appTitle: 'Bank BCA',
        rawText: 'Transaksi QRIS Rp50.000 di Kopi Kenangan berhasil',
        receivedAt: DateTime.utc(2026, 12, 22, 10, 12),
      ),
      autoPostMatched: false,
    );
    expect(standaloneEmailRes.valueOrNull, isNotNull);

    final pending = await captureRepo.watchPendingCaptures().first;
    expect(pending.length, 2);
  });
}
