import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/backup/data/datasources/backup_dao.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/backup_repository.dart';
import 'package:sqlite3/sqlite3.dart' as sq;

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
    } catch (e, st) {
      _logDebugError('exportEncryptedDatabase', e, st);
      return Err(_mapDatabaseError(e, isImport: false));
    }
  }

  @override
  Future<Result<void, Failure>> importEncryptedDatabase({
    required String sourcePath,
    required String passphrase,
  }) async {
    if (sourcePath.trim().isEmpty || passphrase.isEmpty) {
      return const Err(
        ValidationFailure(
          'Select a backup file and enter your recovery key.',
        ),
      );
    }
    try {
      await _dao.importEncryptedDatabase(
        sourcePath: sourcePath.trim(),
        passphrase: passphrase,
      );
      return const Success(null);
    } catch (e, st) {
      _logDebugError('importEncryptedDatabase', e, st);
      return Err(_mapDatabaseError(e, isImport: true));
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
    } catch (e, st) {
      _logDebugError('exportLedgerCsv', e, st);
      return Err(
        DatabaseFailure(
          'Could not export CSV file. Please check storage access and try again.',
          cause: e,
        ),
      );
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
    } catch (e, st) {
      _logDebugError('exportLedgerJson', e, st);
      return Err(
        DatabaseFailure(
          'Could not export JSON file. Please check storage access and try again.',
          cause: e,
        ),
      );
    }
  }

  void _logDebugError(String operation, Object error, StackTrace stackTrace) {
    if (kDebugMode) {
      debugPrint('[BackupRepository] $operation failed: $error\n$stackTrace');
    }
  }

  Failure _mapDatabaseError(Object error, {required bool isImport}) {
    if (error is FileSystemException) {
      final msg = error.message.toLowerCase();
      final osCode = error.osError?.errorCode;
      if (msg.contains('does not exist') ||
          msg.contains('not found') ||
          osCode == 2) {
        return NotFoundFailure(
          isImport
              ? 'Selected backup file does not exist.'
              : 'Selected save folder does not exist.',
          cause: error,
        );
      }
      if (msg.contains('permission') ||
          msg.contains('denied') ||
          osCode == 13) {
        return DatabaseFailure(
          'Storage permission was denied. Please choose another location.',
          cause: error,
        );
      }
      return DatabaseFailure(
        isImport
            ? 'Could not read the selected backup file.'
            : 'Could not write the backup file to that location.',
        cause: error,
      );
    }

    if (error is FormatException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('required')) {
        return ValidationFailure(error.message, cause: error);
      }
      if (msg.contains('key') ||
          msg.contains('schema') ||
          msg.contains('valid')) {
        return DatabaseFailure(
          'Incorrect recovery key or invalid backup file.',
          cause: error,
        );
      }
      return DatabaseFailure('Invalid backup file format.', cause: error);
    }

    if (error is sq.SqliteException) {
      final code = error.resultCode;
      final msg = error.message.toLowerCase();
      if (code == 26 || msg.contains('file is not a database')) {
        return DatabaseFailure(
          'Incorrect recovery key or invalid backup file.',
          cause: error,
        );
      }
      if (code == 14 || msg.contains('unable to open database')) {
        return DatabaseFailure(
          isImport
              ? 'Could not open the selected backup file. Please try choosing it again.'
              : 'Could not create the backup file. Check folder access and try again.',
          cause: error,
        );
      }
      if (code == 13 || msg.contains('disk is full')) {
        return DatabaseFailure(
          'Not enough storage space to complete the backup.',
          cause: error,
        );
      }
    }

    return DatabaseFailure(
      isImport
          ? 'Could not restore the backup. Please verify the file and recovery key.'
          : 'Could not create the encrypted backup. Please try again.',
      cause: error,
    );
  }
}
