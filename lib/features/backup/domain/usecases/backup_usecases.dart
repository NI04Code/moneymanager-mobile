import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/backup_repository.dart';

class ExportEncryptedBackupUseCase {
  const ExportEncryptedBackupUseCase(this._repository);
  final BackupRepository _repository;

  Future<Result<String, Failure>> execute({
    required String destinationPath,
    required String passphrase,
  }) {
    return _repository.exportEncryptedDatabase(
      destinationPath: destinationPath,
      passphrase: passphrase,
    );
  }
}

class ImportEncryptedBackupUseCase {
  const ImportEncryptedBackupUseCase(this._repository);
  final BackupRepository _repository;

  Future<Result<void, Failure>> execute({
    required String sourcePath,
    required String passphrase,
  }) {
    return _repository.importEncryptedDatabase(
      sourcePath: sourcePath,
      passphrase: passphrase,
    );
  }
}

class ExportLedgerCsvUseCase {
  const ExportLedgerCsvUseCase(this._repository);
  final BackupRepository _repository;

  Future<Result<String, Failure>> execute({required String destinationPath}) {
    return _repository.exportLedgerCsv(destinationPath: destinationPath);
  }
}

class ExportLedgerJsonUseCase {
  const ExportLedgerJsonUseCase(this._repository);
  final BackupRepository _repository;

  Future<Result<String, Failure>> execute({required String destinationPath}) {
    return _repository.exportLedgerJson(destinationPath: destinationPath);
  }
}
