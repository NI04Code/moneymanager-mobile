import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:moneymanager_mobile/core/config/env_config.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/local_database_key_service.dart';
import 'package:moneymanager_mobile/core/network/connectivity_plus_monitor.dart';
import 'package:moneymanager_mobile/features/backup/data/datasources/backup_dao.dart';
import 'package:moneymanager_mobile/features/backup/data/datasources/google_drive_backup_datasource.dart';
import 'package:moneymanager_mobile/features/backup/data/datasources/secure_cloud_backup_key_store.dart';
import 'package:moneymanager_mobile/features/backup/data/repositories/backup_repository_impl.dart';
import 'package:moneymanager_mobile/features/backup/data/repositories/cloud_backup_repository_impl.dart';
import 'package:moneymanager_mobile/features/backup/domain/usecases/cloud_backup_usecases.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Constructs a standalone [CloudBackupCoordinator] for either the main
/// Riverpod graph or a detached background WorkManager / BGTask isolate.
CloudBackupCoordinator createCloudBackupCoordinator({
  required AppDatabase db,
  BackupRepositoryImpl? backupRepository,
  GoogleDriveBackupDataSource? driveDataSource,
  SecureCloudBackupKeyStore? keyStore,
  ConnectivityPlusMonitor? connectivityMonitor,
}) {
  final settingsStore = DbCloudBackupSettingsStore(db);
  final backupRepo = backupRepository ??
      BackupRepositoryImpl(
        BackupDao(
          db,
          resolveActiveDbPath: () async {
            final dir = await getApplicationDocumentsDirectory();
            return p.join(dir.path, 'moneymanager.db');
          },
          resolveTargetDbKey: () =>
              LocalDatabaseKeyService().ensureDeviceDatabaseKey(),
        ),
      );
  final cloudRepo = CloudBackupRepositoryImpl(
    driveDataSource ?? GoogleDriveBackupDataSource(),
  );

  return CloudBackupCoordinator(
    backupRepository: backupRepo,
    cloudRepository: cloudRepo,
    keyStore: keyStore ?? SecureCloudBackupKeyStore(),
    settingsStore: settingsStore,
    connectivityMonitor: connectivityMonitor ?? ConnectivityPlusMonitor(),
    isUnmeteredNetwork: () async {
      final results = await Connectivity().checkConnectivity();
      return results.any(
        (r) =>
            r == ConnectivityResult.wifi || r == ConnectivityResult.ethernet,
      );
    },
    createTempBackupPath: () async {
      final tempDir = await getTemporaryDirectory();
      return p.join(
        tempDir.path,
        'moneymanager_cloud_${DateTime.now().microsecondsSinceEpoch}.db',
      );
    },
    deleteTempFile: (path) async {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    },
  );
}

/// Best-effort automatic Google Drive backup runner executed inside the
/// detached periodic background isolate (`recurringBackgroundEntrypoint`).
abstract final class CloudBackupAutoSyncRunner {
  static Future<void> runIfDueInBackgroundIsolate(AppDatabase db) async {
    try {
      await EnvConfig.load();
      final coordinator = createCloudBackupCoordinator(db: db);
      await coordinator.syncIfDue(isAutomatic: true);
    } catch (_) {
      // Never propagate background backup failures into OS worker retry storms.
    }
  }
}
