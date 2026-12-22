import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/backup/domain/entities/cloud_backup_state.dart';

/// Secure device keystore abstraction (Android Keystore / iOS Keychain) for the
/// AES-256 SQLCipher cloud backup recovery key.
abstract interface class CloudBackupKeyStore {
  Future<String?> readKey();
  Future<void> writeKey(String key);
  Future<void> deleteKey();
}

/// Local preferences store for cloud backup schedule & last sync metadata.
abstract interface class CloudBackupSettingsStore {
  Future<String> getSetting(String key, {String defaultValue = ''});
  Future<void> setSetting(String key, String value);
  Stream<String> watchSetting(String key, {String defaultValue = ''});
}

/// Cloud provider contract (implemented by Google Drive `appDataFolder`).
abstract interface class CloudBackupRepository {
  /// Attempts silent/non-interactive session restoration for an already
  /// connected Google account (using [hintEmail] when available). Returns `null`
  /// when silent authorization is not active.
  Future<Result<CloudAccountInfo?, Failure>> tryRestoreSession({
    String? hintEmail,
  });

  /// Prompts the user to pick a Google account and grants `drive.appdata`
  /// permission.
  Future<Result<CloudAccountInfo, Failure>> connectAccount();

  /// Signs out and revokes the active Google Drive authorization cleanly.
  Future<Result<void, Failure>> disconnectAccount();

  /// Returns metadata for the latest encrypted snapshot inside `appDataFolder`,
  /// or `null` if no cloud backup has been uploaded yet.
  Future<Result<RemoteBackupMetadata?, Failure>> fetchLatestBackupMetadata({
    required bool interactiveIfNeeded,
    String? hintEmail,
  });

  /// Uploads [localEncryptedFilePath] to `appDataFolder`, overwriting the
  /// previous latest backup file so only one snapshot is retained remotely.
  Future<Result<RemoteBackupMetadata, Failure>> uploadLatestEncryptedBackup({
    required String localEncryptedFilePath,
    required bool interactiveIfNeeded,
    String? hintEmail,
  });

  /// Downloads [fileId] from `appDataFolder` to [destinationPath].
  Future<Result<void, Failure>> downloadLatestBackup({
    required String fileId,
    required String destinationPath,
    required bool interactiveIfNeeded,
    String? hintEmail,
  });
}
