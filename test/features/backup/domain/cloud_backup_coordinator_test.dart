import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/network/connectivity_monitor.dart';
import 'package:moneymanager_mobile/features/backup/domain/entities/cloud_backup_state.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/backup_repository.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/cloud_backup_repository.dart';
import 'package:moneymanager_mobile/features/backup/domain/usecases/cloud_backup_usecases.dart';

class _InMemoryKeyStore implements CloudBackupKeyStore {
  String? key;

  @override
  Future<String?> readKey() async => key;

  @override
  Future<void> writeKey(String k) async => key = k;

  @override
  Future<void> deleteKey() async => key = null;
}

class _InMemorySettingsStore implements CloudBackupSettingsStore {
  final Map<String, String> values = {};

  @override
  Future<String> getSetting(String key, {String defaultValue = ''}) async =>
      values[key] ?? defaultValue;

  @override
  Future<void> setSetting(String key, String value) async =>
      values[key] = value;

  @override
  Stream<String> watchSetting(String key, {String defaultValue = ''}) =>
      Stream<String>.value(values[key] ?? defaultValue);
}

class _FakeConnectivity implements ConnectivityMonitor {
  bool online = true;
  bool wifi = true;

  @override
  Future<bool> get isOnline async => online;

  @override
  Stream<bool> get onConnectivityChanged => const Stream<bool>.empty();
}

class _FakeBackupRepo implements BackupRepository {
  String? lastExportPath;
  String? lastExportKey;
  String? lastImportPath;
  String? lastImportKey;
  Failure? exportFailure;
  Failure? importFailure;

  @override
  Future<Result<String, Failure>> exportEncryptedDatabase({
    required String destinationPath,
    required String passphrase,
  }) async {
    lastExportPath = destinationPath;
    lastExportKey = passphrase;
    if (exportFailure != null) return Err(exportFailure!);
    await File(destinationPath).writeAsString('SQLite format fake encrypted');
    return Success(destinationPath);
  }

  @override
  Future<Result<void, Failure>> importEncryptedDatabase({
    required String sourcePath,
    required String passphrase,
  }) async {
    lastImportPath = sourcePath;
    lastImportKey = passphrase;
    if (importFailure != null) return Err(importFailure!);
    return const Success(null);
  }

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

class _FakeCloudRepo implements CloudBackupRepository {
  CloudAccountInfo? restoredSession;
  CloudAccountInfo connectAccountResult = const CloudAccountInfo(
    email: 'user@gmail.com',
    displayName: 'Test User',
  );
  RemoteBackupMetadata? remoteMetadata;
  int uploadCalls = 0;
  int downloadCalls = 0;
  int connectCalls = 0;
  bool disconnectedCalled = false;
  String? lastHintEmail;

  @override
  Future<Result<CloudAccountInfo?, Failure>> tryRestoreSession({
    String? hintEmail,
  }) async {
    lastHintEmail = hintEmail;
    return Success(restoredSession);
  }

  @override
  Future<Result<CloudAccountInfo, Failure>> connectAccount() async {
    connectCalls++;
    restoredSession = connectAccountResult;
    return Success(connectAccountResult);
  }

  @override
  Future<Result<void, Failure>> disconnectAccount() async {
    disconnectedCalled = true;
    restoredSession = null;
    return const Success(null);
  }

  @override
  Future<Result<RemoteBackupMetadata?, Failure>> fetchLatestBackupMetadata({
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async {
    lastHintEmail = hintEmail;
    return Success(remoteMetadata);
  }

  @override
  Future<Result<RemoteBackupMetadata, Failure>> uploadLatestEncryptedBackup({
    required String localEncryptedFilePath,
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async {
    lastHintEmail = hintEmail;
    uploadCalls++;
    final meta = RemoteBackupMetadata(
      fileId: 'drive_file_1',
      fileName: 'moneymanager_latest_backup.db',
      modifiedTimeUtc: DateTime.utc(2026, 12, 20, 10, 0),
      sizeBytes: 2048,
    );
    remoteMetadata = meta;
    return Success(meta);
  }

  @override
  Future<Result<void, Failure>> downloadLatestBackup({
    required String fileId,
    required String destinationPath,
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async {
    lastHintEmail = hintEmail;
    downloadCalls++;
    await File(destinationPath).writeAsString('downloaded_cipher_bytes');
    return const Success(null);
  }
}

void main() {
  late Directory tempDir;
  late _InMemoryKeyStore keyStore;
  late _InMemorySettingsStore settingsStore;
  late _FakeConnectivity connectivity;
  late _FakeBackupRepo backupRepo;
  late _FakeCloudRepo cloudRepo;
  late DateTime currentUtc;
  late List<String> deletedPaths;
  late CloudBackupCoordinator coordinator;
  var counter = 0;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('cloud_backup_test_');
    keyStore = _InMemoryKeyStore();
    settingsStore = _InMemorySettingsStore();
    connectivity = _FakeConnectivity();
    backupRepo = _FakeBackupRepo();
    cloudRepo = _FakeCloudRepo();
    currentUtc = DateTime.utc(2026, 12, 20, 12, 0);
    deletedPaths = [];

    coordinator = CloudBackupCoordinator(
      backupRepository: backupRepo,
      cloudRepository: cloudRepo,
      keyStore: keyStore,
      settingsStore: settingsStore,
      connectivityMonitor: connectivity,
      isUnmeteredNetwork: () async => connectivity.wifi,
      createTempBackupPath: () async =>
          '${tempDir.path}${Platform.pathSeparator}tmp_${counter++}.db',
      deleteTempFile: (path) async {
        deletedPaths.add(path);
        final f = File(path);
        if (await f.exists()) await f.delete();
      },
      generateRecoveryKey: () => '4K8M-P2Q9-R7T3-V5W6-X9Y2-Z3A4',
      nowUtc: () => currentUtc,
    );
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('connectAndEnsureKey connects account, enables daily schedule, and stores key once', () async {
    final res1 = await coordinator.connectAndEnsureKey();
    expect(res1.isSuccess, isTrue);
    expect(res1.valueOrNull!.isNewKey, isTrue);
    expect(res1.valueOrNull!.recoveryKey, '4K8M-P2Q9-R7T3-V5W6-X9Y2-Z3A4');
    expect(settingsStore.values[CloudBackupSettingsKeys.email], 'user@gmail.com');
    expect(settingsStore.values[CloudBackupSettingsKeys.frequency], 'daily');

    // Reconnecting keeps the existing key instead of overwriting it.
    final res2 = await coordinator.connectAndEnsureKey();
    expect(res2.isSuccess, isTrue);
    expect(res2.valueOrNull!.isNewKey, isFalse);
  });

  test('syncNow exports encrypted snapshot, uploads, updates settings, and deletes temp file', () async {
    await coordinator.connectAndEnsureKey();
    final syncRes = await coordinator.syncNow(isAutomatic: false);

    expect(syncRes.isSuccess, isTrue);
    expect(backupRepo.lastExportKey, '4K8M-P2Q9-R7T3-V5W6-X9Y2-Z3A4');
    expect(cloudRepo.uploadCalls, 1);
    expect(deletedPaths, contains(backupRepo.lastExportPath));
    expect(await File(backupRepo.lastExportPath!).exists(), isFalse);
    expect(
      settingsStore.values[CloudBackupSettingsKeys.lastSyncAt],
      currentUtc.toIso8601String(),
    );
    expect(settingsStore.values[CloudBackupSettingsKeys.lastSizeBytes], '2048');
    expect(settingsStore.values[CloudBackupSettingsKeys.lastError], '');
  });

  test('syncIfDue honors schedule interval and Wi-Fi-only guard cleanly', () async {
    await coordinator.connectAndEnsureKey();

    // First auto sync runs immediately because no lastSyncAt exists.
    final first = await coordinator.syncIfDue(isAutomatic: true);
    expect(first.isSuccess, isTrue);
    expect(first.valueOrNull, isNotNull);
    expect(cloudRepo.uploadCalls, 1);

    // 6 hours later on daily schedule -> not due yet.
    currentUtc = currentUtc.add(const Duration(hours: 6));
    final tooEarly = await coordinator.syncIfDue(isAutomatic: true);
    expect(tooEarly.isSuccess, isTrue);
    expect(tooEarly.valueOrNull, isNull);
    expect(cloudRepo.uploadCalls, 1);

    // 25 hours later, but Wi-Fi is off -> skipped cleanly without recording error.
    currentUtc = DateTime.utc(2026, 12, 21, 13, 0);
    connectivity.wifi = false;
    final wifiBlocked = await coordinator.syncIfDue(isAutomatic: true);
    expect(wifiBlocked.isFailure, isTrue);
    expect(cloudRepo.uploadCalls, 1);
    expect(settingsStore.values[CloudBackupSettingsKeys.lastError], '');

    // Back on Wi-Fi -> sync executes.
    connectivity.wifi = true;
    final dueNow = await coordinator.syncIfDue(isAutomatic: true);
    expect(dueNow.isSuccess, isTrue);
    expect(dueNow.valueOrNull, isNotNull);
    expect(cloudRepo.uploadCalls, 2);
  });

  test('restoreLatestFromCloud downloads, imports, saves key, and triggers reload callback', () async {
    cloudRepo.restoredSession = const CloudAccountInfo(email: 'user@gmail.com');
    cloudRepo.remoteMetadata = RemoteBackupMetadata(
      fileId: 'drive_file_1',
      fileName: 'moneymanager_latest_backup.db',
      modifiedTimeUtc: DateTime.utc(2026, 12, 19, 8, 0),
      sizeBytes: 4096,
    );

    var reloaded = false;
    final restoreRes = await coordinator.restoreLatestFromCloud(
      recoveryKey: '9999-AAAA-BBBB-CCCC-DDDD-EEEE',
      onDatabaseImported: () async => reloaded = true,
    );

    expect(restoreRes.isSuccess, isTrue);
    expect(cloudRepo.downloadCalls, 1);
    expect(backupRepo.lastImportKey, '9999-AAAA-BBBB-CCCC-DDDD-EEEE');
    expect(keyStore.key, '9999-AAAA-BBBB-CCCC-DDDD-EEEE');
    expect(reloaded, isTrue);
    expect(await File(backupRepo.lastImportPath!).exists(), isFalse);
  });

  test('restoreLatestFromCloud returns NotFoundFailure when Drive has no backup', () async {
    cloudRepo.restoredSession = const CloudAccountInfo(email: 'user@gmail.com');
    cloudRepo.remoteMetadata = null;

    final res = await coordinator.restoreLatestFromCloud(recoveryKey: 'ABC');
    expect(res.isFailure, isTrue);
    expect(res.failureOrNull, isA<NotFoundFailure>());
  });

  test('connectAndEnsureKey detects existing remote backup on fresh device without overwriting or generating key', () async {
    final existingBackup = RemoteBackupMetadata(
      fileId: 'drive_old',
      fileName: 'moneymanager_latest_backup.db',
      modifiedTimeUtc: DateTime.utc(2026, 12, 18, 9, 30),
      sizeBytes: 8192,
    );
    cloudRepo.remoteMetadata = existingBackup;

    final res = await coordinator.connectAndEnsureKey();
    expect(res.isSuccess, isTrue);
    final result = res.valueOrNull!;
    expect(result.requiresRestoreDecision, isTrue);
    expect(result.isNewKey, isFalse);
    expect(result.recoveryKey, isNull);
    expect(result.existingRemoteBackup?.fileId, 'drive_old');
    expect(keyStore.key, isNull);
    expect(settingsStore.values[CloudBackupSettingsKeys.frequency], isNull);
    expect(settingsStore.values[CloudBackupSettingsKeys.lastError], '');

    // Lifecycle resume syncIfDue must NOT auto-upload or set session expired error.
    final autoSync = await coordinator.syncIfDue(isAutomatic: true);
    expect(autoSync.isSuccess, isTrue);
    expect(autoSync.valueOrNull, isNull);
    expect(cloudRepo.uploadCalls, 0);
    expect(settingsStore.values[CloudBackupSettingsKeys.lastError], '');
  });

  test('manual restore with saved email uses hintEmail without forcing account picker and cleans reloaded state', () async {
    settingsStore.values[CloudBackupSettingsKeys.email] = 'user@gmail.com';
    settingsStore.values[CloudBackupSettingsKeys.lastError] =
        'Google account session expired. Open Settings to reconnect Google Drive backup.';
    cloudRepo.restoredSession = null; // Silent restore returns null before interactive scope check.
    cloudRepo.remoteMetadata = RemoteBackupMetadata(
      fileId: 'drive_old',
      fileName: 'moneymanager_latest_backup.db',
      modifiedTimeUtc: DateTime.utc(2026, 12, 18, 9, 30),
      sizeBytes: 4096,
    );

    final restoreRes = await coordinator.restoreLatestFromCloud(
      recoveryKey: 'K111-K222-K333-K444-K555-K666',
      onDatabaseImported: () async {},
    );
    expect(restoreRes.isSuccess, isTrue);
    expect(cloudRepo.connectCalls, 0);
    expect(cloudRepo.lastHintEmail, 'user@gmail.com');
    expect(keyStore.key, 'K111-K222-K333-K444-K555-K666');

    await coordinator.completePostRestoreSetup(
      expectedEmail: 'user@gmail.com',
      restoredBackup: cloudRepo.remoteMetadata,
    );
    expect(settingsStore.values[CloudBackupSettingsKeys.lastError], '');
    expect(
      settingsStore.values[CloudBackupSettingsKeys.lastSyncAt],
      DateTime.utc(2026, 12, 18, 9, 30).toIso8601String(),
    );
    expect(settingsStore.values[CloudBackupSettingsKeys.frequency], 'daily');
  });
}
