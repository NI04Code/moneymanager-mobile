import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/features/backup/domain/repositories/backup_repository.dart';
import 'package:moneymanager_mobile/features/backup/presentation/services/backup_file_picker.dart';
import 'package:moneymanager_mobile/features/backup/presentation/widgets/backup_dialogs.dart';

class _MockBackupRepository extends Mock implements BackupRepository {}

class _FakeBackupFilePicker implements BackupFilePicker {
  String? saveReturnValue;
  PickedBackupFile? pickReturnValue;
  String? lastSavedFileName;
  Uint8List? lastSavedBytes;

  @override
  Future<String?> saveEncryptedBackup({
    required String fileName,
    required Uint8List bytes,
  }) async {
    lastSavedFileName = fileName;
    lastSavedBytes = bytes;
    return saveReturnValue;
  }

  @override
  Future<PickedBackupFile?> pickBackupDatabaseFile() async => pickReturnValue;
}

void main() {
  testWidgets(
      'Export and Restore dialogs use file manager picker, clean up temp file, and display copyable recovery key',
      (tester) async {
    final mockRepo = _MockBackupRepository();
    final fakePicker = _FakeBackupFilePicker();
    final inMemoryFiles = <String, Uint8List>{};
    var dbReloadCount = 0;

    String? clipboardContent;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboardContent =
            (call.arguments as Map<dynamic, dynamic>)['text'] as String?;
      }
      return null;
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    const generatedKey = '4K8M-P2Q9-R7T3-V5W6-X9Y2-Z3A4';
    const pickedDisplayName = 'my_backup.db';
    const pickedCachePath =
        '/data/data/com.nishdev.movest/cache/my_backup.db';
    const savedDocPath = '/storage/emulated/0/Documents/my_backup.db';
    final expectedBytes = Uint8List.fromList([1, 2, 3, 4]);
    String? lastStagingPath;

    when(
      () => mockRepo.exportEncryptedDatabase(
        destinationPath: any(named: 'destinationPath'),
        passphrase: any(named: 'passphrase'),
      ),
    ).thenAnswer((inv) async {
      final path = inv.namedArguments[#destinationPath] as String;
      lastStagingPath = path;
      inMemoryFiles[path] = expectedBytes;
      return Success(path);
    });
    when(
      () => mockRepo.importEncryptedDatabase(
        sourcePath: any(named: 'sourcePath'),
        passphrase: any(named: 'passphrase'),
      ),
    ).thenAnswer((_) async => const Success(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          backupRepositoryProvider.overrideWithValue(mockRepo),
          backupFilePickerProvider.overrideWithValue(fakePicker),
          databaseReloadHandlerProvider.overrideWithValue(
            () => dbReloadCount++,
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => Column(
                children: [
                  ElevatedButton(
                    onPressed: () => showEncryptedExportDialog(
                      context,
                      ref,
                      initialFileName: 'ledgerz_backup.db',
                      keyGenerator: () => generatedKey,
                      tempDirectoryProvider: () async =>
                          Directory('/virtual_tmp'),
                      readTempFileBytes: (path) async => inMemoryFiles[path]!,
                      deleteTempFile: (path) async =>
                          inMemoryFiles.remove(path),
                    ),
                    child: const Text('Open Export'),
                  ),
                  ElevatedButton(
                    onPressed: () => showEncryptedImportDialog(context, ref),
                    child: const Text('Open Import'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // 1) Canceling native save dialog keeps user cleanly in Export dialog without showing Recovery Key.
    fakePicker.saveReturnValue = null;
    await tester.tap(find.text('Open Export'));
    await tester.pumpAndSettle();

    expect(find.text('Export Encrypted Backup (.db)'), findsOneWidget);
    expect(find.textContaining('Passphrase'), findsNothing);

    await tester.tap(find.text('Choose Location'));
    await tester.pumpAndSettle();

    expect(fakePicker.lastSavedFileName, 'ledgerz_backup.db');
    expect(fakePicker.lastSavedBytes, expectedBytes);
    expect(inMemoryFiles.containsKey(lastStagingPath), isFalse);
    expect(find.text('Save Backup Recovery Key'), findsNothing);

    // 2) Confirming save location writes bytes and presents copyable Recovery Key.
    fakePicker.saveReturnValue = savedDocPath;
    await tester.tap(find.text('Choose Location'));
    await tester.pumpAndSettle();

    expect(inMemoryFiles.containsKey(lastStagingPath), isFalse);
    expect(find.text('Save Backup Recovery Key'), findsOneWidget);
    expect(find.text(savedDocPath), findsOneWidget);
    expect(find.text(generatedKey), findsOneWidget);

    await tester.tap(find.text('Copy Key'));
    await tester.pumpAndSettle();
    expect(clipboardContent, generatedKey);
    expect(find.text('Copied!'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Save Backup Recovery Key'), findsNothing);

    // 3) Restore displays friendly filename while passing cached filesystem path to repository.
    fakePicker.pickReturnValue = (
      displayName: pickedDisplayName,
      path: pickedCachePath,
    );
    await tester.tap(find.text('Open Import'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.folder_open_outlined));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, pickedDisplayName), findsOneWidget);
    expect(find.widgetWithText(TextField, pickedCachePath), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, 'Recovery Key / Passphrase'),
      '  $generatedKey  ',
    );
    await tester.tap(find.text('Restore'));
    await tester.pumpAndSettle();

    verify(
      () => mockRepo.importEncryptedDatabase(
        sourcePath: pickedCachePath,
        passphrase: generatedKey,
      ),
    ).called(1);
    expect(dbReloadCount, 1);
  });
}
