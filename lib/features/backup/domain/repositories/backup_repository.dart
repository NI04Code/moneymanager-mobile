import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';

/// Contract for encrypted local SQLite backup export/import and CSV export.
abstract interface class BackupRepository {
  Future<Result<String, Failure>> exportEncryptedDatabase({
    required String destinationPath,
    required String passphrase,
  });

  Future<Result<void, Failure>> importEncryptedDatabase({
    required String sourcePath,
    required String passphrase,
  });

  Future<Result<String, Failure>> exportLedgerCsv({
    required String destinationPath,
  });

  Future<Result<String, Failure>> exportLedgerJson({
    required String destinationPath,
  });
}
