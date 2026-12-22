/// Automatic schedule intervals for Google Drive encrypted cloud backup.
enum CloudBackupFrequency {
  off(storageValue: 'off', label: 'Off', interval: null),
  daily(storageValue: 'daily', label: 'Daily', interval: Duration(hours: 24)),
  weekly(storageValue: 'weekly', label: 'Weekly', interval: Duration(days: 7));

  const CloudBackupFrequency({
    required this.storageValue,
    required this.label,
    required this.interval,
  });

  final String storageValue;
  final String label;
  final Duration? interval;

  static CloudBackupFrequency fromStorage(String raw) {
    final normalized = raw.trim().toLowerCase();
    for (final value in values) {
      if (value.storageValue == normalized) return value;
    }
    return CloudBackupFrequency.off;
  }
}

/// Connected Google identity shown in cloud backup settings.
class CloudAccountInfo {
  const CloudAccountInfo({
    required this.email,
    this.displayName,
  });

  final String email;
  final String? displayName;
}

/// Metadata for the latest encrypted backup file stored in Google Drive
/// `appDataFolder`.
class RemoteBackupMetadata {
  const RemoteBackupMetadata({
    required this.fileId,
    required this.fileName,
    required this.modifiedTimeUtc,
    this.sizeBytes,
  });

  final String fileId;
  final String fileName;
  final DateTime modifiedTimeUtc;
  final int? sizeBytes;
}

/// Result returned when an encrypted backup finishes uploading to Google Drive.
class CloudBackupSyncResult {
  const CloudBackupSyncResult({
    required this.remoteBackup,
    required this.syncedAtUtc,
    required this.generatedNewKey,
  });

  final RemoteBackupMetadata remoteBackup;
  final DateTime syncedAtUtc;
  final bool generatedNewKey;
}

/// Result of connecting a Google account and checking for existing cloud
/// backups or creating a local AES-256 recovery key.
class CloudAccountConnectionResult {
  const CloudAccountConnectionResult({
    required this.account,
    required this.recoveryKey,
    required this.isNewKey,
    this.existingRemoteBackup,
  });

  final CloudAccountInfo account;
  final String? recoveryKey;
  final bool isNewKey;
  final RemoteBackupMetadata? existingRemoteBackup;

  bool get requiresRestoreDecision =>
      existingRemoteBackup != null &&
      (recoveryKey == null || recoveryKey!.isEmpty);
}

/// Key-value `app_settings` keys used by Google Drive cloud backup.
abstract final class CloudBackupSettingsKeys {
  static const String email = 'cloud_backup_email';
  static const String displayName = 'cloud_backup_display_name';
  static const String frequency = 'cloud_backup_frequency';
  static const String wifiOnly = 'cloud_backup_wifi_only';
  static const String lastSyncAt = 'cloud_backup_last_at';
  static const String lastSizeBytes = 'cloud_backup_last_size';
  static const String lastError = 'cloud_backup_last_error';
}
