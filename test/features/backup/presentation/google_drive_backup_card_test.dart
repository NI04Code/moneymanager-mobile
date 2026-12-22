import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/network/connectivity_monitor.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/features/backup/domain/entities/cloud_backup_state.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/backup_repository.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/cloud_backup_repository.dart';
import 'package:moneymanager_mobile/features/backup/domain/usecases/cloud_backup_usecases.dart';
import 'package:moneymanager_mobile/features/backup/presentation/widgets/google_drive_backup_card.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';

class _FakeMarketCacheRepo extends Fake implements MarketCacheRepository {
  final Map<String, String> settings = {};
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

class _SettingsAdapter implements CloudBackupSettingsStore {
  _SettingsAdapter(this._repo);

  final _FakeMarketCacheRepo _repo;

  @override
  Future<String> getSetting(String key, {String defaultValue = ''}) async =>
      (await _repo.getSetting(key, defaultValue: defaultValue)).valueOrNull ??
      defaultValue;

  @override
  Future<void> setSetting(String key, String value) =>
      _repo.setSetting(key, value);

  @override
  Stream<String> watchSetting(String key, {String defaultValue = ''}) =>
      _repo.watchSetting(key, defaultValue: defaultValue);
}

class _TestKeyStore implements CloudBackupKeyStore {
  String? key;

  @override
  Future<String?> readKey() async => key;

  @override
  Future<void> writeKey(String k) async => key = k;

  @override
  Future<void> deleteKey() async => key = null;
}

class _TestConnectivity implements ConnectivityMonitor {
  @override
  Future<bool> get isOnline async => true;

  @override
  Stream<bool> get onConnectivityChanged => const Stream<bool>.empty();
}

class _TestBackupRepo implements BackupRepository {
  @override
  Future<Result<String, Failure>> exportEncryptedDatabase({
    required String destinationPath,
    required String passphrase,
  }) async =>
      Success(destinationPath);

  @override
  Future<Result<void, Failure>> importEncryptedDatabase({
    required String sourcePath,
    required String passphrase,
  }) async =>
      const Success(null);

  @override
  Future<Result<String, Failure>> exportLedgerCsv({
    required String destinationPath,
  }) async =>
      Success(destinationPath);

  @override
  Future<Result<String, Failure>> exportLedgerJson({
    required String destinationPath,
  }) async =>
      Success(destinationPath);
}

class _TestCloudRepo implements CloudBackupRepository {
  RemoteBackupMetadata? latest;
  int syncCount = 0;

  @override
  Future<Result<CloudAccountInfo?, Failure>> tryRestoreSession({
    String? hintEmail,
  }) async =>
      const Success(CloudAccountInfo(email: 'naufal@gmail.com'));

  @override
  Future<Result<CloudAccountInfo, Failure>> connectAccount() async =>
      const Success(CloudAccountInfo(email: 'naufal@gmail.com'));

  @override
  Future<Result<void, Failure>> disconnectAccount() async =>
      const Success(null);

  @override
  Future<Result<RemoteBackupMetadata?, Failure>> fetchLatestBackupMetadata({
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async =>
      Success(latest);

  @override
  Future<Result<RemoteBackupMetadata, Failure>> uploadLatestEncryptedBackup({
    required String localEncryptedFilePath,
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async {
    syncCount++;
    final meta = RemoteBackupMetadata(
      fileId: 'f_1',
      fileName: 'moneymanager_latest_backup.db',
      modifiedTimeUtc: DateTime.utc(2026, 12, 20, 5, 30),
      sizeBytes: 3072,
    );
    latest = meta;
    return Success(meta);
  }

  @override
  Future<Result<void, Failure>> downloadLatestBackup({
    required String fileId,
    required String destinationPath,
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async =>
      const Success(null);
}

void main() {
  testWidgets(
    'GoogleDriveBackupCard connects Google account, shows recovery key, syncs, and restores',
    (tester) async {
      final cacheRepo = _FakeMarketCacheRepo();
      addTearDown(cacheRepo.dispose);

      final keyStore = _TestKeyStore();
      final cloudRepo = _TestCloudRepo();
      var reloadedCount = 0;

      final coordinator = CloudBackupCoordinator(
        backupRepository: _TestBackupRepo(),
        cloudRepository: cloudRepo,
        keyStore: keyStore,
        settingsStore: _SettingsAdapter(cacheRepo),
        connectivityMonitor: _TestConnectivity(),
        createTempBackupPath: () async => 'memory://card_tmp.db',
        deleteTempFile: (_) async {},
        generateRecoveryKey: () => '2A3B-4C5D-6E7F-8G9H-J2K3-M4N5',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            marketCacheRepositoryProvider.overrideWithValue(cacheRepo),
            cloudBackupCoordinatorProvider.overrideWithValue(coordinator),
            databaseReloadHandlerProvider
                .overrideWithValue(() => reloadedCount++),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: GoogleDriveBackupCard(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Initially disconnected
      expect(find.text('Connect Google Account'), findsOneWidget);

      // Connect Google Account -> shows new recovery key dialog
      await tester.tap(find.text('Connect Google Account'));
      await tester.pumpAndSettle();
      expect(find.text('Save Your Cloud Recovery Key'), findsOneWidget);
      expect(find.text('2A3B-4C5D-6E7F-8G9H-J2K3-M4N5'), findsOneWidget);

      await tester.tap(find.text('I Saved It'));
      await tester.pumpAndSettle();

      // Connected controls visible
      expect(find.text('Connected: naufal@gmail.com'), findsOneWidget);
      expect(find.text('Sync Now'), findsOneWidget);
      expect(find.text('Restore'), findsOneWidget);

      // Sync Now uploads and persists timestamp/size
      await tester.tap(find.text('Sync Now'));
      await tester.pumpAndSettle();
      expect(cloudRepo.syncCount, 1);
      expect(find.textContaining('Last cloud sync:'), findsOneWidget);
      expect(find.textContaining('3 KB'), findsOneWidget);

      // Switch auto schedule to Weekly
      await tester.tap(find.text('Weekly'));
      await tester.pumpAndSettle();
      expect(
        cacheRepo.settings[CloudBackupSettingsKeys.frequency],
        'weekly',
      );

      // Restore opens dialog with pre-filled key & reloads DB
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();
      expect(find.text('Restore from Google Drive'), findsOneWidget);

      final dialogRestoreBtn = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Restore'),
      );
      await tester.tap(dialogRestoreBtn);
      await tester.pumpAndSettle();
      expect(reloadedCount, 1);
    },
  );

  testWidgets(
    'GoogleDriveBackupCard prompts Restore vs Start Fresh when connecting on cleared device with existing Drive backup',
    (tester) async {
      final cacheRepo = _FakeMarketCacheRepo();
      addTearDown(cacheRepo.dispose);

      final keyStore = _TestKeyStore();
      final cloudRepo = _TestCloudRepo()
        ..latest = RemoteBackupMetadata(
          fileId: 'f_existing',
          fileName: 'moneymanager_latest_backup.db',
          modifiedTimeUtc: DateTime.utc(2026, 12, 19, 10, 0),
          sizeBytes: 4096,
        );
      var reloadedCount = 0;

      final coordinator = CloudBackupCoordinator(
        backupRepository: _TestBackupRepo(),
        cloudRepository: cloudRepo,
        keyStore: keyStore,
        settingsStore: _SettingsAdapter(cacheRepo),
        connectivityMonitor: _TestConnectivity(),
        createTempBackupPath: () async => 'memory://card_tmp2.db',
        deleteTempFile: (_) async {},
        generateRecoveryKey: () => 'NEWW-KEYY-ONLY-WHEN-FRSH-1111',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            marketCacheRepositoryProvider.overrideWithValue(cacheRepo),
            cloudBackupCoordinatorProvider.overrideWithValue(coordinator),
            databaseReloadHandlerProvider
                .overrideWithValue(() => reloadedCount++),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: GoogleDriveBackupCard(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Connect Google Account'));
      await tester.pumpAndSettle();

      // Offers choice instead of blindly generating a mismatched key K2.
      expect(find.text('Existing Cloud Backup Found'), findsOneWidget);
      expect(find.text('Restore Backup'), findsOneWidget);
      expect(find.text('Start Fresh (New Key)'), findsOneWidget);
      expect(keyStore.key, isNull);

      await tester.tap(find.text('Restore Backup'));
      await tester.pumpAndSettle();
      expect(find.text('Restore from Google Drive'), findsOneWidget);

      // Recovery key field is empty so user enters their original key K1.
      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.controller?.text, isEmpty);
      await tester.enterText(
        find.byType(TextField),
        'ORIG-INAL-REST-OREK-EY12-3456',
      );
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Restore'),
        ),
      );
      await tester.pumpAndSettle();

      expect(reloadedCount, 1);
      expect(keyStore.key, 'ORIG-INAL-REST-OREK-EY12-3456');
    },
  );
}
