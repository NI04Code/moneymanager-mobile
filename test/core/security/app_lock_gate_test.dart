import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/security/app_lock_service.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/theme/widgets/app_lock_gate.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';
import 'package:moneymanager_mobile/features/settings/presentation/screens/settings_screen.dart';

class _FakeSettingsRepo extends Fake implements MarketCacheRepository {
  _FakeSettingsRepo([Map<String, String>? initial])
      : settings = Map<String, String>.from(initial ?? const {});

  final Map<String, String> settings;
  final _ctrl = StreamController<void>.broadcast();

  Future<void> dispose() => _ctrl.close();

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

class _FakeAppLockService implements AppLockService {
  bool supported = true;
  bool nextAuthResult = true;
  int authCalls = 0;

  @override
  Future<bool> isDeviceSupported() async => supported;

  @override
  Future<bool> authenticate({required String reason}) async {
    authCalls++;
    return nextAuthResult;
  }
}

void main() {
  testWidgets(
    'AppLockGate locks when enabled on launch and resume, and unlocks after auth succeeds',
    (tester) async {
      final repo = _FakeSettingsRepo({
        AppLockSettingsKeys.appLockEnabled: 'true',
      });
      addTearDown(repo.dispose);
      final lockService = _FakeAppLockService()..nextAuthResult = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            marketCacheRepositoryProvider.overrideWithValue(repo),
            appLockServiceProvider.overrideWithValue(lockService),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const AppLockGate(
              child: Scaffold(body: Center(child: Text('Secret Ledger Content'))),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Failed initial auth keeps lock overlay visible.
      expect(find.text('Movest Locked'), findsOneWidget);
      expect(find.text('Unlock Movest'), findsOneWidget);
      expect(lockService.authCalls, 1);

      // Approve auth and tap Unlock.
      lockService.nextAuthResult = true;
      await tester.tap(find.text('Unlock Movest'));
      await tester.pumpAndSettle();

      expect(find.text('Movest Locked'), findsNothing);
      expect(find.text('Secret Ledger Content'), findsOneWidget);

      // Backgrounding and resuming re-locks and re-authenticates cleanly
      // (SchedulerBinding disables frame pumping while paused, so resume
      // re-enables frames and surfaces the lock screen + biometric prompt).
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      lockService.nextAuthResult = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Movest Locked'), findsOneWidget);
      expect(lockService.authCalls, 3);
    },
  );

  testWidgets(
    'SettingsScreen Biometric App Lock switch requires device support and authentication',
    (tester) async {
      final repo = _FakeSettingsRepo();
      addTearDown(repo.dispose);
      final lockService = _FakeAppLockService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            marketCacheRepositoryProvider.overrideWithValue(repo),
            appLockServiceProvider.overrideWithValue(lockService),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final toggle = find.text('Biometric / Device App Lock');
      expect(toggle, findsOneWidget);

      // If auth fails, setting remains off.
      lockService.nextAuthResult = false;
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(repo.settings[AppLockSettingsKeys.appLockEnabled], isNull);

      // If auth succeeds, setting flips to true.
      lockService.nextAuthResult = true;
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(repo.settings[AppLockSettingsKeys.appLockEnabled], 'true');
    },
  );
}
