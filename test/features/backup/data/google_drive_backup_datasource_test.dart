import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/features/backup/data/datasources/google_drive_backup_datasource.dart';
import 'package:moneymanager_mobile/features/backup/domain/entities/cloud_backup_state.dart';

class _FakeAuthGateway implements GoogleAuthGateway {
  CloudAccountInfo? account = const CloudAccountInfo(email: 'dev@gmail.com');
  String token = 'token_v1';
  int clearCalls = 0;
  int signInCalls = 0;
  String? lastHintEmail;

  @override
  Future<CloudAccountInfo?> tryRestoreSession({String? hintEmail}) async {
    lastHintEmail = hintEmail;
    return account;
  }

  @override
  Future<CloudAccountInfo> signInAndAuthorize() async {
    signInCalls++;
    return account!;
  }

  @override
  Future<String?> getAccessToken({
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async {
    lastHintEmail = hintEmail;
    return token;
  }

  @override
  Future<void> clearAccessToken(String accessToken) async {
    clearCalls++;
    token = 'token_v2';
  }

  @override
  Future<void> disconnect() async => account = null;
}

class _RecordedRequest {
  _RecordedRequest({
    required this.method,
    required this.uri,
    required this.headers,
    required this.bodyBytes,
  });

  final String method;
  final Uri uri;
  final Map<String, dynamic> headers;
  final Uint8List bodyBytes;
}

class _FakeHttpAdapter implements HttpClientAdapter {
  _FakeHttpAdapter(this._handler);

  final Future<ResponseBody> Function(
    _RecordedRequest req,
  ) _handler;

  final List<_RecordedRequest> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final builder = BytesBuilder(copy: false);
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        builder.add(chunk);
      }
    }
    final rec = _RecordedRequest(
      method: options.method,
      uri: options.uri,
      headers: options.headers,
      bodyBytes: builder.takeBytes(),
    );
    requests.add(rec);
    return _handler(rec);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(int statusCode, Map<String, Object?> json) {
  return ResponseBody.fromString(
    jsonEncode(json),
    statusCode,
    headers: const {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  late Directory tempDir;
  late File sampleBackup;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('gdrive_ds_test_');
    sampleBackup = File('${tempDir.path}${Platform.pathSeparator}backup.db');
    await sampleBackup.writeAsBytes(utf8.encode('SQLCIPHER_BINARY_PAYLOAD'));
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('uploads via multipart appDataFolder create when empty, then patches existing file on overwrite', () async {
    var hasRemoteFile = false;
    final auth = _FakeAuthGateway();
    final adapter = _FakeHttpAdapter((req) async {
      if (req.method == 'GET' && req.uri.path == '/drive/v3/files') {
        expect(req.uri.queryParameters['spaces'], 'appDataFolder');
        return _jsonResponse(200, {
          'files': hasRemoteFile
              ? [
                  {
                    'id': 'f_123',
                    'name': latestCloudBackupFileName,
                    'modifiedTime': '2026-12-20T05:00:00Z',
                    'size': '24',
                  },
                ]
              : <Object>[],
        });
      }
      if (req.method == 'POST' && req.uri.path == '/upload/drive/v3/files') {
        hasRemoteFile = true;
        final textBody = utf8.decode(req.bodyBytes, allowMalformed: true);
        expect(textBody, contains('"parents":["appDataFolder"]'));
        expect(textBody, contains('SQLCIPHER_BINARY_PAYLOAD'));
        return _jsonResponse(200, {
          'id': 'f_123',
          'name': latestCloudBackupFileName,
          'modifiedTime': '2026-12-20T05:00:00Z',
          'size': '24',
        });
      }
      if (req.method == 'PATCH' &&
          req.uri.path == '/upload/drive/v3/files/f_123') {
        expect(req.uri.queryParameters['uploadType'], 'media');
        expect(utf8.decode(req.bodyBytes), 'SQLCIPHER_BINARY_PAYLOAD');
        return _jsonResponse(200, {
          'id': 'f_123',
          'name': latestCloudBackupFileName,
          'modifiedTime': '2026-12-20T06:00:00Z',
          'size': '24',
        });
      }
      return _jsonResponse(404, {'error': 'unexpected request'});
    });

    final dio = Dio()..httpClientAdapter = adapter;
    final ds = GoogleDriveBackupDataSource(authGateway: auth, dio: dio);

    final created = await ds.uploadLatestEncryptedBackup(
      localEncryptedFilePath: sampleBackup.path,
      interactiveIfNeeded: true,
    );
    expect(created.fileId, 'f_123');
    expect(adapter.requests.map((r) => r.method).toList(), ['GET', 'POST']);

    final updated = await ds.uploadLatestEncryptedBackup(
      localEncryptedFilePath: sampleBackup.path,
      interactiveIfNeeded: true,
    );
    expect(updated.fileId, 'f_123');
    expect(
      adapter.requests.map((r) => r.method).toList(),
      ['GET', 'POST', 'GET', 'PATCH'],
    );
  });

  test('refreshes expired token on 401 and downloads backup bytes cleanly', () async {
    final auth = _FakeAuthGateway();
    final adapter = _FakeHttpAdapter((req) async {
      if (req.headers['Authorization'] == 'Bearer token_v1') {
        return _jsonResponse(401, {'error': 'expired'});
      }
      expect(req.headers['Authorization'], 'Bearer token_v2');
      return ResponseBody.fromBytes(
        utf8.encode('RESTORED_BYTES'),
        200,
      );
    });

    final dio = Dio()..httpClientAdapter = adapter;
    final ds = GoogleDriveBackupDataSource(authGateway: auth, dio: dio);
    final dest = '${tempDir.path}${Platform.pathSeparator}dl.db';

    await ds.downloadLatestBackup(
      fileId: 'f_123',
      destinationPath: dest,
      interactiveIfNeeded: true,
    );

    expect(auth.clearCalls, 1);
    expect(await File(dest).readAsString(), 'RESTORED_BYTES');
  });

  test('forwards hintEmail to silent session restore and metadata fetch without interactive sign-in', () async {
    final auth = _FakeAuthGateway();
    final adapter = _FakeHttpAdapter((req) async {
      return _jsonResponse(200, {'files': <Object>[]});
    });

    final dio = Dio()..httpClientAdapter = adapter;
    final ds = GoogleDriveBackupDataSource(authGateway: auth, dio: dio);

    final session = await ds.tryRestoreSession(hintEmail: 'dev@gmail.com');
    expect(session?.email, 'dev@gmail.com');
    expect(auth.lastHintEmail, 'dev@gmail.com');

    await ds.fetchLatestBackupMetadata(
      interactiveIfNeeded: false,
      hintEmail: 'dev@gmail.com',
    );
    expect(auth.lastHintEmail, 'dev@gmail.com');
    expect(auth.signInCalls, 0);
  });
}
