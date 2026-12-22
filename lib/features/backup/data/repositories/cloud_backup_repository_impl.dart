import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/backup/data/datasources/google_drive_backup_datasource.dart';
import 'package:moneymanager_mobile/features/backup/domain/entities/cloud_backup_state.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/cloud_backup_repository.dart';

class CloudBackupRepositoryImpl implements CloudBackupRepository {
  CloudBackupRepositoryImpl(this._dataSource);

  final GoogleDriveBackupDataSource _dataSource;

  @override
  Future<Result<CloudAccountInfo?, Failure>> tryRestoreSession({
    String? hintEmail,
  }) async {
    try {
      final account = await _dataSource.tryRestoreSession(hintEmail: hintEmail);
      return Success(account);
    } on GoogleDriveException catch (e) {
      return Err(_toFailure(e));
    } catch (e) {
      return Err(
        NetworkFailure('Could not restore Google session: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<CloudAccountInfo, Failure>> connectAccount() async {
    try {
      final account = await _dataSource.connectAccount();
      return Success(account);
    } on GoogleDriveException catch (e) {
      return Err(_toFailure(e));
    } catch (e) {
      return Err(
        NetworkFailure('Could not connect Google account: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<void, Failure>> disconnectAccount() async {
    try {
      await _dataSource.disconnectAccount();
      return const Success(null);
    } on GoogleDriveException catch (e) {
      return Err(_toFailure(e));
    } catch (e) {
      return Err(
        NetworkFailure('Could not disconnect Google account: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<RemoteBackupMetadata?, Failure>> fetchLatestBackupMetadata({
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async {
    try {
      final metadata = await _dataSource.fetchLatestBackupMetadata(
        interactiveIfNeeded: interactiveIfNeeded,
        hintEmail: hintEmail,
      );
      return Success(metadata);
    } on GoogleDriveException catch (e) {
      return Err(_toFailure(e));
    } catch (e) {
      return Err(
        NetworkFailure('Failed to check Google Drive backup: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<RemoteBackupMetadata, Failure>> uploadLatestEncryptedBackup({
    required String localEncryptedFilePath,
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async {
    try {
      final uploaded = await _dataSource.uploadLatestEncryptedBackup(
        localEncryptedFilePath: localEncryptedFilePath,
        interactiveIfNeeded: interactiveIfNeeded,
        hintEmail: hintEmail,
      );
      return Success(uploaded);
    } on GoogleDriveException catch (e) {
      return Err(_toFailure(e));
    } catch (e) {
      return Err(
        NetworkFailure('Cloud backup upload failed: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<void, Failure>> downloadLatestBackup({
    required String fileId,
    required String destinationPath,
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async {
    try {
      await _dataSource.downloadLatestBackup(
        fileId: fileId,
        destinationPath: destinationPath,
        interactiveIfNeeded: interactiveIfNeeded,
        hintEmail: hintEmail,
      );
      return const Success(null);
    } on GoogleDriveException catch (e) {
      return Err(_toFailure(e));
    } catch (e) {
      return Err(
        NetworkFailure('Cloud backup download failed: $e', cause: e),
      );
    }
  }

  Failure _toFailure(GoogleDriveException e) {
    if (e.isCanceled) {
      return ValidationFailure(e.message, code: 'canceled', cause: e);
    }
    if (e.isConfigurationError) {
      return ValidationFailure(e.message, code: 'google_config_error', cause: e);
    }
    if (e.statusCode == 404) {
      return NotFoundFailure(e.message, cause: e);
    }
    return NetworkFailure(
      e.message,
      statusCode: e.statusCode,
      cause: e,
    );
  }
}
