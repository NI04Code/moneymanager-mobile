import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/accounts/domain/repositories/account_repository.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/repositories/auto_capture_repository.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/utils/transaction_alert_parser.dart';
import 'package:moneymanager_mobile/features/auto_capture/presentation/screens/capture_inbox_screen.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/repositories/category_repository.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';

class _FakeBridge implements AlertCaptureBridge {
  _FakeBridge({
    this.androidSupported = false,
    CaptureListenerDiagnostics? initialDiagnostics,
  }) : diagnostics =
            initialDiagnostics ?? const CaptureListenerDiagnostics();

  final bool androidSupported;
  CaptureListenerDiagnostics diagnostics;
  bool readerEnabledSetCalled = false;
  bool? lastReaderEnabledArg;

  @override
  bool get supportsBackgroundListener => androidSupported;

  @override
  Future<bool> isNotificationAccessEnabled() async =>
      diagnostics.permissionEnabled;

  @override
  Future<CaptureListenerDiagnostics> getListenerDiagnostics() async =>
      diagnostics;

  @override
  Future<CaptureListenerDiagnostics> reconnectAndScanNotifications() async =>
      diagnostics;

  @override
  Future<CaptureListenerDiagnostics> setReaderEnabled(bool enabled) async {
    readerEnabledSetCalled = true;
    lastReaderEnabledArg = enabled;
    diagnostics = CaptureListenerDiagnostics(
      permissionEnabled: diagnostics.permissionEnabled,
      serviceBound: diagnostics.serviceBound,
      readerEnabled: enabled,
      ignoringBatteryOptimizations: diagnostics.ignoringBatteryOptimizations,
      pendingQueueCount: diagnostics.pendingQueueCount,
    );
    return diagnostics;
  }

  @override
  Future<bool> openAutostartSettings() async => true;

  @override
  Future<void> openBatterySettings() async {}

  @override
  Future<void> openNotificationAccessSettings() async {}

  @override
  Future<List<RawIncomingAlert>> drainPendingNotifications() async => const [];

  @override
  Future<String?> consumePendingSharedText() async => null;

  @override
  void setIncomingCallback(void Function()? onIncoming) {}
}

class _FakeAccountRepo extends Fake implements AccountRepository {
  _FakeAccountRepo(this.items);
  final List<AccountWithBalance> items;

  @override
  Stream<List<AccountWithBalance>> watchAccountsWithBalances({
    bool includeArchived = false,
  }) =>
      Stream.value(items);
}

class _FakeCategoryRepo extends Fake implements CategoryRepository {
  _FakeCategoryRepo(this.categories);
  final List<Category> categories;

  @override
  Stream<List<Category>> watchAllCategories({bool includeArchived = false}) =>
      Stream.value(categories);
}

class _FakeLedgerRepo extends Fake implements LedgerRepository {
  @override
  Future<Result<LedgerTransaction, Failure>> recordWithdrawal(
    RecordWithdrawalCommand cmd,
  ) async {
    return Success(
      LedgerTransaction(
        id: 'tx-posted-1',
        txType: TransactionType.withdrawal,
        occurredAt: cmd.occurredAt,
        description: cmd.description,
        note: cmd.note,
        baseCurrency: 'IDR',
        txCurrency: 'IDR',
        fxRateToBase: Decimal.one,
        createdAt: cmd.occurredAt,
        entries: const [],
      ),
    );
  }
}

class _FakeMarketCacheRepo extends Fake implements MarketCacheRepository {
  final Map<String, String> settings = {};
  final _ctrl = StreamController<void>.broadcast();

  void dispose() => _ctrl.close();

  @override
  Future<Result<String, Failure>> getSetting(
    String key, {
    String defaultValue = '',
  }) async =>
      Success(settings[key] ?? defaultValue);

  @override
  Future<Result<void, Failure>> setSetting(String key, String value) async {
    settings[key] = value;
    if (!_ctrl.isClosed) _ctrl.add(null);
    return const Success(null);
  }

  @override
  Stream<String> watchSetting(String key, {String defaultValue = ''}) async* {
    yield settings[key] ?? defaultValue;
    await for (final _ in _ctrl.stream) {
      yield settings[key] ?? defaultValue;
    }
  }
}

class _FakeAutoCaptureRepo extends Fake implements AutoCaptureRepository {
  final List<CapturedNotification> captures = [];
  final List<CaptureAccountRule> accountRules = [];
  final List<CaptureCategoryRule> categoryRules = [];
  final _ctrl = StreamController<void>.broadcast();
  var _seq = 0;

  void _emit() {
    if (!_ctrl.isClosed) _ctrl.add(null);
  }

  Future<void> dispose() => _ctrl.close();

  @override
  Stream<List<CapturedNotification>> watchPendingCaptures() async* {
    yield captures
        .where((c) => c.status == CaptureStatus.pending)
        .toList(growable: false);
    await for (final _ in _ctrl.stream) {
      yield captures
          .where((c) => c.status == CaptureStatus.pending)
          .toList(growable: false);
    }
  }

  @override
  Stream<List<CaptureAccountRule>> watchAccountRules() async* {
    yield List.of(accountRules);
    await for (final _ in _ctrl.stream) {
      yield List.of(accountRules);
    }
  }

  @override
  Stream<List<CaptureCategoryRule>> watchCategoryRules() async* {
    yield List.of(categoryRules);
    await for (final _ in _ctrl.stream) {
      yield List.of(categoryRules);
    }
  }

  @override
  Future<Result<CaptureAccountRule, Failure>> saveAccountRule({
    required String aliasPattern,
    required CaptureMatchTarget matchTarget,
    required String accountId,
    int priority = 0,
  }) async {
    final now = DateTime.utc(2026, 12, 22);
    final rule = CaptureAccountRule(
      id: 'ra-${_seq++}',
      aliasPattern: aliasPattern.trim(),
      matchTarget: matchTarget,
      accountId: accountId,
      createdAt: now,
      updatedAt: now,
    );
    accountRules.add(rule);
    _emit();
    return Success(rule);
  }

  @override
  Future<Result<CaptureCategoryRule, Failure>> saveCategoryRule({
    required String keywordPattern,
    required String categoryId,
    int priority = 0,
  }) async {
    final now = DateTime.utc(2026, 12, 22);
    final rule = CaptureCategoryRule(
      id: 'rc-${_seq++}',
      keywordPattern: keywordPattern.trim(),
      categoryId: categoryId,
      createdAt: now,
      updatedAt: now,
    );
    categoryRules.add(rule);
    _emit();
    return Success(rule);
  }

  @override
  Future<Result<void, Failure>> markCapturePosted({
    required String captureId,
    required String transactionId,
    String? matchedAccountId,
    String? matchedCategoryId,
    String? fromAccountId,
    CapturedTxType? finalTxType,
  }) async {
    final idx = captures.indexWhere((c) => c.id == captureId);
    if (idx >= 0) {
      final old = captures[idx];
      captures[idx] = CapturedNotification(
        id: old.id,
        sourceType: old.sourceType,
        packageName: old.packageName,
        appTitle: old.appTitle,
        rawText: old.rawText,
        detectedTxType: finalTxType ?? old.detectedTxType,
        amountMinor: old.amountMinor,
        currency: old.currency,
        merchant: old.merchant,
        matchedAccountId: matchedAccountId ?? old.matchedAccountId,
        matchedCategoryId: matchedCategoryId ?? old.matchedCategoryId,
        fromAccountId: fromAccountId ?? old.fromAccountId,
        status: CaptureStatus.posted,
        postedTransactionId: transactionId,
        dedupKey: old.dedupKey,
        receivedAt: old.receivedAt,
        createdAt: old.createdAt,
        updatedAt: DateTime.utc(2026, 12, 22),
      );
      _emit();
    }
    return const Success(null);
  }
}

void main() {
  testWidgets(
    'CaptureInboxScreen displays pending alert, allows review to save custom category rule, and lists rules',
    (tester) async {
      final now = DateTime.utc(2026, 12, 22, 7, 0);
      final account = Account(
        id: 'acc-gopay',
        name: 'Dompet GoPay',
        accountType: AccountType.daily,
        subtype: AccountSubtype.eWallet,
        currency: 'IDR',
        createdAt: now,
        updatedAt: now,
      );
      final category = Category(
        id: 'cat-jajan',
        name: 'Jajan',
        categoryType: CategoryType.expense,
        depth: 0,
        createdAt: now,
        updatedAt: now,
      );

      final raw = RawIncomingAlert(
        sourceType: CaptureSourceType.paste,
        rawText: 'Pembayaran Rp 32.000 di GrabFood via GoPay berhasil',
        receivedAt: now,
      );
      final parsed = TransactionAlertParser.parse(raw)!;

      final captureRepo = _FakeAutoCaptureRepo();
      addTearDown(captureRepo.dispose);
      captureRepo.captures.add(
        CapturedNotification(
          id: 'cap-1',
          sourceType: parsed.sourceType,
          appTitle: parsed.appTitle,
          rawText: parsed.rawText,
          detectedTxType: parsed.detectedTxType,
          amountMinor: parsed.amountMinor,
          currency: parsed.currency,
          merchant: parsed.merchant,
          status: CaptureStatus.pending,
          dedupKey: parsed.dedupKey,
          receivedAt: parsed.receivedAt,
          createdAt: now,
          updatedAt: now,
        ),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountRepositoryProvider.overrideWithValue(
              _FakeAccountRepo([
                AccountWithBalance(
                  account: account,
                  cashBalanceMinor: 500000,
                  investedAssetsMinor: 0,
                ),
              ]),
            ),
            categoryRepositoryProvider.overrideWithValue(
              _FakeCategoryRepo([category]),
            ),
            ledgerRepositoryProvider.overrideWithValue(_FakeLedgerRepo()),
            marketCacheRepositoryProvider
                .overrideWithValue(_FakeMarketCacheRepo()),
            autoCaptureRepositoryProvider.overrideWithValue(captureRepo),
            alertCaptureBridgeProvider.overrideWithValue(_FakeBridge()),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const CaptureInboxScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1-Tap Paste & Share Capture'), findsOneWidget);
      expect(find.text('Grabfood'), findsOneWidget);
      expect(find.text('Review & Post'), findsOneWidget);

      await tester.tap(find.text('Review & Post'));
      await tester.pumpAndSettle();

      expect(find.text('Review Captured Alert'), findsOneWidget);
      await tester.tap(find.text('Approve & Post'));
      await tester.pumpAndSettle();

      expect(find.text('No pending alerts to review.'), findsOneWidget);

      await tester.tap(find.text('Rules'));
      await tester.pumpAndSettle();

      expect(find.text('grabfood'), findsOneWidget);
      expect(find.text('Jajan'), findsWidgets);
    },
  );

  testWidgets(
    'Android listener prompts Autostart only when disconnected, omits debug UI, and allows disabling Notification Reader',
    (tester) async {
      final captureRepo = _FakeAutoCaptureRepo();
      final cacheRepo = _FakeMarketCacheRepo();
      final bridge = _FakeBridge(
        androidSupported: true,
        initialDiagnostics: const CaptureListenerDiagnostics(
          permissionEnabled: true,
          serviceBound: false,
          readerEnabled: true,
          ignoringBatteryOptimizations: false,
        ),
      );
      addTearDown(captureRepo.dispose);
      addTearDown(cacheRepo.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountRepositoryProvider.overrideWithValue(_FakeAccountRepo(const [])),
            categoryRepositoryProvider.overrideWithValue(_FakeCategoryRepo(const [])),
            ledgerRepositoryProvider.overrideWithValue(_FakeLedgerRepo()),
            marketCacheRepositoryProvider.overrideWithValue(cacheRepo),
            autoCaptureRepositoryProvider.overrideWithValue(captureRepo),
            alertCaptureBridgeProvider.overrideWithValue(bridge),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const CaptureInboxScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // Background prompt appears because serviceBound is false
      expect(find.text('Keep Notification Reader Running'), findsOneWidget);
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();

      expect(
        find.text('Permission On, Listener Disconnected by OS'),
        findsOneWidget,
      );
      expect(find.text('Reconnect'), findsOneWidget);
      expect(find.text('Allow Autostart'), findsNothing);
      expect(find.text('Scan Now'), findsNothing);
      expect(find.textContaining('Last Android alert seen'), findsNothing);
      expect(find.textContaining('Last parser decision'), findsNothing);

      // Disable the notification reader switch
      await tester.tap(find.text('Read transaction notifications'));
      await tester.pumpAndSettle();

      expect(bridge.readerEnabledSetCalled, isTrue);
      expect(bridge.lastReaderEnabledArg, isFalse);
      expect(find.text('Notification Reader Disabled'), findsOneWidget);
    },
  );
}
