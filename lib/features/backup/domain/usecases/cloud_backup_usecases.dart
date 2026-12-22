import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/network/connectivity_monitor.dart';
import 'package:moneymanager_mobile/features/backup/domain/entities/cloud_backup_state.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/backup_repository.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/cloud_backup_repository.dart';
import 'package:moneymanager_mobile/features/backup/domain/utils/backup_key_generator.dart';

/// Pure-Dart orchestrator coordinating WhatsApp-style AES-256 encrypted
/// Google Drive (`appDataFolder`) backup, automatic periodic sync, and restore.
class CloudBackupCoordinator {
  CloudBackupCoordinator({
    required BackupRepository backupRepository,
    required CloudBackupRepository cloudRepository,
    required CloudBackupKeyStore keyStore,
    required CloudBackupSettingsStore settingsStore,
    required ConnectivityMonitor connectivityMonitor,
    required Future<String> Function() createTempBackupPath,
    required Future<void> Function(String path) deleteTempFile,
    Future<bool> Function()? isUnmeteredNetwork,
    String Function()? generateRecoveryKey,
    DateTime Function()? nowUtc,
  })  : _backupRepository = backupRepository,
        _cloudRepository = cloudRepository,
        _keyStore = keyStore,
        _settingsStore = settingsStore,
        _connectivityMonitor = connectivityMonitor,
        _createTempBackupPath = createTempBackupPath,
        _deleteTempFile = deleteTempFile,
        _isUnmeteredNetwork = isUnmeteredNetwork,
        _generateRecoveryKey =
            generateRecoveryKey ?? BackupKeyGenerator.generate,
        _nowUtc = nowUtc ?? (() => DateTime.now().toUtc());

  final BackupRepository _backupRepository;
  final CloudBackupRepository _cloudRepository;
  final CloudBackupKeyStore _keyStore;
  final CloudBackupSettingsStore _settingsStore;
  final ConnectivityMonitor _connectivityMonitor;
  final Future<String> Function() _createTempBackupPath;
  final Future<void> Function(String path) _deleteTempFile;
  final Future<bool> Function()? _isUnmeteredNetwork;
  final String Function() _generateRecoveryKey;
  final DateTime Function() _nowUtc;

  Future<Result<CloudBackupSyncResult, Failure>>? _inFlightSync;

  /// Connects a Google account and either returns an existing recovery key,
  /// signals that a remote Drive backup already exists on a fresh device (so
  /// the user can restore with their existing key instead of overwriting it),
  /// or generates a fresh AES-256 recovery key and enables Daily auto-backup.
  Future<Result<CloudAccountConnectionResult, Failure>>
      connectAndEnsureKey() async {
    final connectResult = await _cloudRepository.connectAccount();
    if (connectResult case Err(:final failure)) {
      return Err(failure);
    }
    final account = connectResult.valueOrNull!;
    await _persistConnectedAccount(account);
    await _settingsStore.setSetting(CloudBackupSettingsKeys.lastError, '');

    final existingKey = (await _keyStore.readKey() ?? '').trim();
    if (existingKey.isNotEmpty) {
      await _enableDailyFrequencyIfUnset();
      return Success(
        CloudAccountConnectionResult(
          account: account,
          recoveryKey: existingKey,
          isNewKey: false,
        ),
      );
    }

    // Check Drive before generating a new key or enabling auto-backup so a
    // fresh/cleared device can restore with its original key instead of
    // creating a mismatched key or overwriting remote data on lifecycle resume.
    final remoteRes = await _cloudRepository.fetchLatestBackupMetadata(
      interactiveIfNeeded: true,
      hintEmail: account.email,
    );
    if (remoteRes case Err(:final failure)) {
      await _settingsStore.setSetting(
        CloudBackupSettingsKeys.lastError,
        failure.message,
      );
      return Err(failure);
    }
    final existingRemote = remoteRes.valueOrNull;
    if (existingRemote != null) {
      return Success(
        CloudAccountConnectionResult(
          account: account,
          recoveryKey: null,
          isNewKey: false,
          existingRemoteBackup: existingRemote,
        ),
      );
    }

    final newKey = _generateRecoveryKey();
    await _keyStore.writeKey(newKey);
    await _enableDailyFrequencyIfUnset();
    return Success(
      CloudAccountConnectionResult(
        account: account,
        recoveryKey: newKey,
        isNewKey: true,
      ),
    );
  }

  /// Generates and stores a new AES-256 recovery key and enables Daily
  /// auto-backup when the user chooses to start fresh on a device where a
  /// remote backup already exists.
  Future<String> initializeFreshCloudKey() async {
    final newKey = _generateRecoveryKey();
    await _keyStore.writeKey(newKey);
    await _enableDailyFrequencyIfUnset();
    await _settingsStore.setSetting(CloudBackupSettingsKeys.lastError, '');
    return newKey;
  }

  /// Signs out of Google and clears the connected email while retaining the
  /// device recovery key in case the user reconnects later.
  Future<Result<void, Failure>> disconnect() async {
    final res = await _cloudRepository.disconnectAccount();
    if (res case Err(:final failure)) {
      return Err(failure);
    }
    await _settingsStore.setSetting(CloudBackupSettingsKeys.email, '');
    await _settingsStore.setSetting(CloudBackupSettingsKeys.displayName, '');
    await _settingsStore.setSetting(CloudBackupSettingsKeys.lastError, '');
    return const Success(null);
  }

  /// Silently restores an existing Google session if the user connected one
  /// previously and keeps local settings synchronized.
  Future<Result<CloudAccountInfo?, Failure>> restoreSessionOnLaunch() async {
    final savedEmail = (await _settingsStore.getSetting(
      CloudBackupSettingsKeys.email,
    ))
        .trim();
    if (savedEmail.isEmpty) {
      return const Success(null);
    }
    final res = await _cloudRepository.tryRestoreSession(hintEmail: savedEmail);
    if (res case Success(:final value) when value != null) {
      await _persistConnectedAccount(value);
      await _settingsStore.setSetting(CloudBackupSettingsKeys.lastError, '');
    }
    return res;
  }

  /// Synchronizes cloud backup settings inside a freshly imported/reloaded
  /// database after restoring from Google Drive.
  Future<void> completePostRestoreSetup({
    String? expectedEmail,
    RemoteBackupMetadata? restoredBackup,
  }) async {
    final currentEmail = (await _settingsStore.getSetting(
      CloudBackupSettingsKeys.email,
    ))
        .trim();
    final fallbackEmail = (expectedEmail ?? '').trim();
    final hintEmail =
        currentEmail.isNotEmpty ? currentEmail : fallbackEmail;

    if (hintEmail.isNotEmpty) {
      await _settingsStore.setSetting(
        CloudBackupSettingsKeys.email,
        hintEmail,
      );
      await _cloudRepository.tryRestoreSession(hintEmail: hintEmail);
    }

    if (restoredBackup != null) {
      final lastIso = (await _settingsStore.getSetting(
        CloudBackupSettingsKeys.lastSyncAt,
      ))
          .trim();
      final lastSync = DateTime.tryParse(lastIso)?.toUtc();
      if (lastSync == null ||
          lastSync.isBefore(restoredBackup.modifiedTimeUtc)) {
        await _settingsStore.setSetting(
          CloudBackupSettingsKeys.lastSyncAt,
          restoredBackup.modifiedTimeUtc.toIso8601String(),
        );
      }
      if (restoredBackup.sizeBytes != null) {
        await _settingsStore.setSetting(
          CloudBackupSettingsKeys.lastSizeBytes,
          restoredBackup.sizeBytes.toString(),
        );
      }
    }

    await _enableDailyFrequencyIfUnset();
    await _settingsStore.setSetting(CloudBackupSettingsKeys.lastError, '');
  }

  Future<Result<RemoteBackupMetadata?, Failure>> inspectLatestRemoteBackup({
    bool interactiveIfNeeded = false,
  }) async {
    final savedEmail = (await _settingsStore.getSetting(
      CloudBackupSettingsKeys.email,
    ))
        .trim();
    return _cloudRepository.fetchLatestBackupMetadata(
      interactiveIfNeeded: interactiveIfNeeded,
      hintEmail: savedEmail.isEmpty ? null : savedEmail,
    );
  }

  Future<String?> readStoredRecoveryKey() async {
    final key = (await _keyStore.readKey() ?? '').trim();
    return key.isEmpty ? null : key;
  }

  Future<String> regenerateRecoveryKey() async {
    final nextKey = _generateRecoveryKey();
    await _keyStore.writeKey(nextKey);
    return nextKey;
  }

  Future<void> saveCustomRecoveryKey(String key) async {
    await _keyStore.writeKey(key.trim());
  }

  /// Checks auto-backup frequency and elapsed time since the last cloud sync.
  /// Returns `Success(null)` when automatic backup is disabled, not connected,
  /// skipped due to offline/Wi-Fi-only rules, or not due yet.
  Future<Result<CloudBackupSyncResult?, Failure>> syncIfDue({
    bool isAutomatic = true,
  }) async {
    final savedEmail = (await _settingsStore.getSetting(
      CloudBackupSettingsKeys.email,
    ))
        .trim();
    if (savedEmail.isEmpty) {
      return const Success(null);
    }

    final frequency = CloudBackupFrequency.fromStorage(
      await _settingsStore.getSetting(
        CloudBackupSettingsKeys.frequency,
        defaultValue: CloudBackupFrequency.off.storageValue,
      ),
    );
    final interval = frequency.interval;
    if (interval == null) {
      return const Success(null);
    }

    final lastIso = (await _settingsStore.getSetting(
      CloudBackupSettingsKeys.lastSyncAt,
    ))
        .trim();
    final lastSync = DateTime.tryParse(lastIso)?.toUtc();
    if (lastSync != null) {
      final elapsed = _nowUtc().difference(lastSync);
      if (elapsed < interval) {
        return const Success(null);
      }
    } else {
      // Never auto-upload without a local key or when an un-restored backup
      // already exists on Drive before this device has ever completed a sync.
      final localKey = (await _keyStore.readKey() ?? '').trim();
      if (localKey.isEmpty) {
        return const Success(null);
      }
      final remoteRes = await _cloudRepository.fetchLatestBackupMetadata(
        interactiveIfNeeded: false,
        hintEmail: savedEmail,
      );
      if (remoteRes case Success(:final value) when value != null) {
        return const Success(null);
      }
    }

    final syncRes = await syncNow(isAutomatic: isAutomatic);
    return switch (syncRes) {
      Success(:final value) => Success(value),
      Err(:final failure) => Err(failure),
    };
  }

  /// Exports a temporary AES-256 SQLCipher snapshot and uploads/overwrites the
  /// single latest backup file in Google Drive `appDataFolder`.
  Future<Result<CloudBackupSyncResult, Failure>> syncNow({
    bool isAutomatic = false,
  }) {
    final existing = _inFlightSync;
    if (existing != null) return existing;

    final future = _performSync(isAutomatic: isAutomatic).whenComplete(() {
      _inFlightSync = null;
    });
    _inFlightSync = future;
    return future;
  }

  Future<Result<CloudBackupSyncResult, Failure>> _performSync({
    required bool isAutomatic,
  }) async {
    final online = await _connectivityMonitor.isOnline;
    if (!online) {
      if (!isAutomatic) {
        const msg =
            'No internet connection. Connect to Wi-Fi or mobile data and try again.';
        await _settingsStore.setSetting(CloudBackupSettingsKeys.lastError, msg);
        return const Err(NetworkFailure(msg));
      }
      return const Err(
        NetworkFailure('Skipped automatic cloud backup while offline.'),
      );
    }

    if (isAutomatic) {
      final wifiOnlyRaw = await _settingsStore.getSetting(
        CloudBackupSettingsKeys.wifiOnly,
        defaultValue: 'true',
      );
      if (wifiOnlyRaw != 'false' && _isUnmeteredNetwork != null) {
        final onWifi = await _isUnmeteredNetwork();
        if (!onWifi) {
          return const Err(
            NetworkFailure(
              'Skipped automatic cloud backup while waiting for Wi-Fi.',
            ),
          );
        }
      }
    }

    final savedEmail = (await _settingsStore.getSetting(
      CloudBackupSettingsKeys.email,
    ))
        .trim();
    final hintEmail = savedEmail.isEmpty ? null : savedEmail;

    final sessionRes = await _cloudRepository.tryRestoreSession(
      hintEmail: hintEmail,
    );
    CloudAccountInfo? account = sessionRes.valueOrNull;
    if (account == null && !isAutomatic && hintEmail == null) {
      final connectRes = await _cloudRepository.connectAccount();
      if (connectRes case Err(:final failure)) {
        await _settingsStore.setSetting(
          CloudBackupSettingsKeys.lastError,
          failure.message,
        );
        return Err(failure);
      }
      account = connectRes.valueOrNull;
    }
    if (account == null && isAutomatic) {
      const msg =
          'Google account session expired. Open Settings to reconnect Google Drive backup.';
      await _settingsStore.setSetting(CloudBackupSettingsKeys.lastError, msg);
      return const Err(NetworkFailure(msg));
    }

    if (account != null) {
      await _persistConnectedAccount(account);
    }

    var key = (await _keyStore.readKey() ?? '').trim();
    var generatedNewKey = false;
    if (key.isEmpty) {
      if (isAutomatic) {
        const msg =
            'No AES-256 recovery key is stored on this device. Open Settings to generate one.';
        await _settingsStore.setSetting(CloudBackupSettingsKeys.lastError, msg);
        return const Err(ValidationFailure(msg));
      }
      key = _generateRecoveryKey();
      await _keyStore.writeKey(key);
      generatedNewKey = true;
    }

    final tempPath = await _createTempBackupPath();
    try {
      final exportRes = await _backupRepository.exportEncryptedDatabase(
        destinationPath: tempPath,
        passphrase: key,
      );
      if (exportRes case Err(:final failure)) {
        await _settingsStore.setSetting(
          CloudBackupSettingsKeys.lastError,
          failure.message,
        );
        return Err(failure);
      }

      final uploadRes = await _cloudRepository.uploadLatestEncryptedBackup(
        localEncryptedFilePath: tempPath,
        interactiveIfNeeded: !isAutomatic,
        hintEmail: account?.email ?? hintEmail,
      );
      if (uploadRes case Err(:final failure)) {
        await _settingsStore.setSetting(
          CloudBackupSettingsKeys.lastError,
          failure.message,
        );
        return Err(failure);
      }

      final remote = uploadRes.valueOrNull!;
      final syncedAtUtc = _nowUtc();
      await _settingsStore.setSetting(
        CloudBackupSettingsKeys.lastSyncAt,
        syncedAtUtc.toIso8601String(),
      );
      await _settingsStore.setSetting(
        CloudBackupSettingsKeys.lastSizeBytes,
        remote.sizeBytes?.toString() ?? '',
      );
      await _settingsStore.setSetting(CloudBackupSettingsKeys.lastError, '');

      return Success(
        CloudBackupSyncResult(
          remoteBackup: remote,
          syncedAtUtc: syncedAtUtc,
          generatedNewKey: generatedNewKey,
        ),
      );
    } finally {
      try {
        await _deleteTempFile(tempPath);
      } catch (_) {
        // Ignore cleanup failure for temporary export files.
      }
    }
  }

  /// Downloads the latest encrypted snapshot from Google Drive `appDataFolder`,
  /// decrypts it using [recoveryKey] (or the stored local key), replaces the
  /// local database, and saves the working key onto this device.
  ///
  /// [onDatabaseImported] runs right after the database file swap so callers can
  /// reload any closed `AppDatabase` provider before subsequent DB writes.
  Future<Result<RemoteBackupMetadata, Failure>> restoreLatestFromCloud({
    String? recoveryKey,
    Future<void> Function()? onDatabaseImported,
  }) async {
    final online = await _connectivityMonitor.isOnline;
    if (!online) {
      return const Err(
        NetworkFailure(
          'No internet connection. Connect to Wi-Fi or mobile data and try again.',
        ),
      );
    }

    final savedEmail = (await _settingsStore.getSetting(
      CloudBackupSettingsKeys.email,
    ))
        .trim();
    final hintEmail = savedEmail.isEmpty ? null : savedEmail;

    var account = (await _cloudRepository.tryRestoreSession(
      hintEmail: hintEmail,
    ))
        .valueOrNull;
    if (account == null && hintEmail == null) {
      final connectRes = await _cloudRepository.connectAccount();
      if (connectRes case Err(:final failure)) {
        return Err(failure);
      }
      account = connectRes.valueOrNull;
    }
    final activeEmail = account?.email ?? hintEmail;

    final metaRes = await _cloudRepository.fetchLatestBackupMetadata(
      interactiveIfNeeded: true,
      hintEmail: activeEmail,
    );
    if (metaRes case Err(:final failure)) {
      return Err(failure);
    }
    final meta = metaRes.valueOrNull;
    if (meta == null) {
      return const Err(
        NotFoundFailure(
          'No encrypted backup was found in this Google Drive account.',
        ),
      );
    }

    final providedKey = (recoveryKey ?? '').trim();
    final keyToUse =
        providedKey.isNotEmpty ? providedKey : (await _keyStore.readKey() ?? '').trim();
    if (keyToUse.isEmpty) {
      return const Err(
        ValidationFailure(
          'Enter your 24-character recovery key to decrypt this cloud backup.',
        ),
      );
    }

    final tempPath = await _createTempBackupPath();
    try {
      final downloadRes = await _cloudRepository.downloadLatestBackup(
        fileId: meta.fileId,
        destinationPath: tempPath,
        interactiveIfNeeded: true,
        hintEmail: activeEmail,
      );
      if (downloadRes case Err(:final failure)) {
        return Err(failure);
      }

      final importRes = await _backupRepository.importEncryptedDatabase(
        sourcePath: tempPath,
        passphrase: keyToUse,
      );
      if (importRes case Err(:final failure)) {
        return Err(failure);
      }

      // Persist the verified key into secure storage on this device so future
      // automatic backups work seamlessly after restoration.
      await _keyStore.writeKey(keyToUse);

      // Trigger DB reload before updating settings so writes hit the fresh
      // database connection rather than the closed pre-import instance.
      if (onDatabaseImported != null) {
        await onDatabaseImported();
      } else {
        if (account != null) {
          await _persistConnectedAccount(account);
        }
        await _settingsStore.setSetting(CloudBackupSettingsKeys.lastError, '');
      }

      return Success(meta);
    } finally {
      try {
        await _deleteTempFile(tempPath);
      } catch (_) {
        // Ignore cleanup failure for temporary download files.
      }
    }
  }

  Future<void> _enableDailyFrequencyIfUnset() async {
    final currentFrequency = await _settingsStore.getSetting(
      CloudBackupSettingsKeys.frequency,
      defaultValue: '',
    );
    if (currentFrequency.trim().isEmpty ||
        currentFrequency.trim().toLowerCase() ==
            CloudBackupFrequency.off.storageValue) {
      await _settingsStore.setSetting(
        CloudBackupSettingsKeys.frequency,
        CloudBackupFrequency.daily.storageValue,
      );
    }
  }

  Future<void> _persistConnectedAccount(CloudAccountInfo account) async {
    final email = account.email.trim();
    if (email.isNotEmpty) {
      await _settingsStore.setSetting(CloudBackupSettingsKeys.email, email);
    }
    final displayName = (account.displayName ?? '').trim();
    if (displayName.isNotEmpty) {
      await _settingsStore.setSetting(
        CloudBackupSettingsKeys.displayName,
        displayName,
      );
    }
  }
}
