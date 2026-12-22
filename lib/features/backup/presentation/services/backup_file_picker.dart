import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

typedef PickedBackupFile = ({String displayName, String path});

/// Abstraction over native file manager dialogs for choosing encrypted backup
/// save locations and selecting `.db` snapshot files for restore.
abstract interface class BackupFilePicker {
  /// Opens the native save-file UI for [fileName] with [bytes] and returns the
  /// chosen location path/URI string, or `null` if canceled.
  Future<String?> saveEncryptedBackup({
    required String fileName,
    required Uint8List bytes,
  });

  /// Opens the native file explorer to choose a backup `.db` file and returns
  /// its user-facing [displayName] paired with its readable local [path], or
  /// `null` if canceled.
  Future<PickedBackupFile?> pickBackupDatabaseFile();
}

class PlatformBackupFilePicker implements BackupFilePicker {
  const PlatformBackupFilePicker();

  @override
  Future<String?> saveEncryptedBackup({
    required String fileName,
    required Uint8List bytes,
  }) async {
    final uri = await FilePicker.saveFile(
      dialogTitle: 'Save Encrypted Backup',
      fileName: fileName,
      bytes: bytes,
      windowsOptions: const WindowsOptions(
        saveExtensions: ['db'],
        enforceSaveExtension: false,
      ),
    );
    if (uri == null) return null;
    return uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
  }

  @override
  Future<PickedBackupFile?> pickBackupDatabaseFile() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Select Encrypted Backup (.db)',
      type: FileType.any,
    );
    if (picked == null) return null;
    final path = picked.path?.trim();
    if (path == null || path.isEmpty) return null;
    final name = picked.name.trim();
    return (
      displayName: name.isNotEmpty ? name : p.basename(path),
      path: path,
    );
  }
}

final backupFilePickerProvider = Provider<BackupFilePicker>(
  (_) => const PlatformBackupFilePicker(),
);
