import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/backup/data/datasources/backup_dao.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/backup_repository.dart';

class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl(this._dao);

  final BackupDao _dao;

  @override
  Future<Result<String, Failure>> exportEncryptedDatabase({
    required String destinationPath,
    required String passphrase,
  }) async {
    if (destinationPath.trim().isEmpty) {
      return const Err(ValidationFailure('Destination path is required.'));
    }
    if (passphrase.length < 6) {
      return const Err(
        ValidationFailure('Backup passphrase must be at least 6 characters.'),
      );
    }
    try {
      await _dao.exportEncryptedDatabase(
        destinationPath: destinationPath.trim(),
        passphrase: passphrase,
      );
      return Success(destinationPath.trim());
    } catch (e) {
      return Err(
        DatabaseFailure('Encrypted database export failed: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<void, Failure>> importEncryptedDatabase({
    required String sourcePath,
    required String passphrase,
  }) async {
    if (sourcePath.trim().isEmpty || passphrase.isEmpty) {
      return const Err(
        ValidationFailure('Source file path and passphrase are required.'),
      );
    }
    try {
      await _dao.importEncryptedDatabase(
        sourcePath: sourcePath.trim(),
        passphrase: passphrase,
      );
      return const Success(null);
    } catch (e) {
      return Err(
        DatabaseFailure('Encrypted database import failed: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<String, Failure>> exportLedgerCsv({
    required String destinationPath,
  }) async {
    if (destinationPath.trim().isEmpty) {
      return const Err(ValidationFailure('Destination CSV path is required.'));
    }
    try {
      final path = await _dao.exportLedgerCsv(
        destinationPath: destinationPath.trim(),
      );
      return Success(path);
    } catch (e) {
      return Err(DatabaseFailure('CSV export failed: $e', cause: e));
    }
  }

  @override
  Future<Result<String, Failure>> exportLedgerJson({
    required String destinationPath,
  }) async {
    if (destinationPath.trim().isEmpty) {
      return const Err(ValidationFailure('Destination JSON path is required.'));
    }
    try {
      final path = await _dao.exportLedgerJson(
        destinationPath: destinationPath.trim(),
      );
      return Success(path);
    } catch (e) {
      return Err(DatabaseFailure('JSON export failed: $e', cause: e));
    }
  }
}
