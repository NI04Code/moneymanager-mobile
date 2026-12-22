import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:moneymanager_mobile/core/config/env_config.dart';
import 'package:moneymanager_mobile/features/backup/domain/entities/cloud_backup_state.dart';

/// Restricted Drive scope granting access ONLY to this app's hidden
/// `appDataFolder` container inside the user's Google Drive.
const String driveAppDataScope =
    'https://www.googleapis.com/auth/drive.appdata';

/// Fixed filename kept in `appDataFolder` so each upload overwrites the
/// previous snapshot and only the latest backup is stored remotely.
const String latestCloudBackupFileName = 'moneymanager_latest_backup.db';

/// Thrown when Google Sign-In or Google Drive operations fail cleanly.
class GoogleDriveException implements Exception {
  const GoogleDriveException(
    this.message, {
    this.statusCode,
    this.isCanceled = false,
    this.isAuthRequired = false,
    this.isConfigurationError = false,
    this.cause,
  });

  final String message;
  final int? statusCode;
  final bool isCanceled;
  final bool isAuthRequired;
  final bool isConfigurationError;
  final Object? cause;

  @override
  String toString() => 'GoogleDriveException($message)';
}

/// Narrow authentication gateway abstracting `google_sign_in` v7 for tests.
abstract interface class GoogleAuthGateway {
  Future<CloudAccountInfo?> tryRestoreSession({String? hintEmail});
  Future<CloudAccountInfo> signInAndAuthorize();
  Future<String?> getAccessToken({
    required bool interactiveIfNeeded,
    String? hintEmail,
  });
  Future<void> clearAccessToken(String accessToken);
  Future<void> disconnect();
}

/// Concrete [GoogleAuthGateway] backed by `google_sign_in` 7.x.
///
/// Avoids `attemptLightweightAuthentication()` on Android so the Credential
/// Manager One-Tap bottom sheet never interrupts the user on launch/resume. Once
/// an account email is connected, silent authorization requests are scoped to
/// that saved email directly via Google Play Services `AuthorizationClient`.
class PluginGoogleAuthGateway implements GoogleAuthGateway {
  PluginGoogleAuthGateway({
    GoogleSignIn? googleSignIn,
    String? clientId,
    String? serverClientId,
  })  : _googleSignIn = googleSignIn ?? GoogleSignIn.instance,
        _clientId = clientId ?? EnvConfig.googleIosClientId,
        _serverClientId = serverClientId ?? EnvConfig.googleServerClientId;

  final GoogleSignIn _googleSignIn;
  final String? _clientId;
  final String? _serverClientId;

  Future<void>? _initFuture;
  GoogleSignInAccount? _currentAccount;
  String? _lastKnownEmail;

  Future<void> _ensureInitialized() {
    return _initFuture ??= _googleSignIn.initialize(
      clientId: _clientId,
      serverClientId: _serverClientId,
    );
  }

  CloudAccountInfo _toAccountInfo(GoogleSignInAccount account) {
    return CloudAccountInfo(
      email: account.email,
      displayName: account.displayName,
    );
  }

  Future<String?> _authorizeForEmail(
    String? email, {
    required bool promptIfUnauthorized,
  }) async {
    final trimmed = email?.trim();
    if (_currentAccount != null &&
        (trimmed == null || trimmed.isEmpty || _currentAccount!.email == trimmed)) {
      final authClient = _currentAccount!.authorizationClient;
      var authz = await authClient
          .authorizationForScopes(const <String>[driveAppDataScope]);
      if (authz == null && promptIfUnauthorized) {
        authz = await authClient
            .authorizeScopes(const <String>[driveAppDataScope]);
      }
      return authz?.accessToken;
    }

    if (trimmed == null || trimmed.isEmpty) return null;

    final tokens = await GoogleSignInPlatform.instance
        .clientAuthorizationTokensForScopes(
      ClientAuthorizationTokensForScopesParameters(
        request: AuthorizationRequestDetails(
          scopes: const <String>[driveAppDataScope],
          userId: null,
          email: trimmed,
          promptIfUnauthorized: promptIfUnauthorized,
        ),
      ),
    );
    return tokens?.accessToken;
  }

  @override
  Future<CloudAccountInfo?> tryRestoreSession({String? hintEmail}) async {
    await _ensureInitialized();
    final trimmedHint = hintEmail?.trim();
    if (trimmedHint != null && trimmedHint.isNotEmpty) {
      _lastKnownEmail = trimmedHint;
    }

    if (_currentAccount != null) {
      return _toAccountInfo(_currentAccount!);
    }

    final targetEmail = trimmedHint?.isNotEmpty == true
        ? trimmedHint
        : _lastKnownEmail;
    if (targetEmail == null || targetEmail.isEmpty) {
      return null;
    }

    try {
      final token = await _authorizeForEmail(
        targetEmail,
        promptIfUnauthorized: false,
      );
      if (token != null && token.trim().isNotEmpty) {
        return CloudAccountInfo(email: targetEmail);
      }
      return null;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.uiUnavailable) {
        return null;
      }
      throw _mapSignInException(e);
    }
  }

  @override
  Future<CloudAccountInfo> signInAndAuthorize() async {
    await _ensureInitialized();
    try {
      final account = await _googleSignIn.authenticate(
        scopeHint: const <String>[driveAppDataScope],
      );
      _currentAccount = account;
      _lastKnownEmail = account.email;

      // Ensure Drive appDataFolder scope is authorized right after account pick.
      final existingAuth = await account.authorizationClient
          .authorizationForScopes(const <String>[driveAppDataScope]);
      if (existingAuth == null) {
        await account.authorizationClient
            .authorizeScopes(const <String>[driveAppDataScope]);
      }

      return _toAccountInfo(account);
    } on GoogleSignInException catch (e) {
      throw _mapSignInException(e);
    }
  }

  @override
  Future<String?> getAccessToken({
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async {
    await _ensureInitialized();
    final trimmedHint = hintEmail?.trim();
    if (trimmedHint != null && trimmedHint.isNotEmpty) {
      _lastKnownEmail = trimmedHint;
    }

    final email = _currentAccount?.email ??
        (trimmedHint?.isNotEmpty == true ? trimmedHint : _lastKnownEmail);

    try {
      if (email != null && email.isNotEmpty) {
        final silentToken = await _authorizeForEmail(
          email,
          promptIfUnauthorized: false,
        );
        if (silentToken != null && silentToken.trim().isNotEmpty) {
          return silentToken;
        }
        if (!interactiveIfNeeded) return null;

        final promptedToken = await _authorizeForEmail(
          email,
          promptIfUnauthorized: true,
        );
        if (promptedToken != null && promptedToken.trim().isNotEmpty) {
          return promptedToken;
        }
      }

      if (!interactiveIfNeeded) return null;
      await signInAndAuthorize();
      return await _authorizeForEmail(
        _currentAccount?.email,
        promptIfUnauthorized: true,
      );
    } on GoogleSignInException catch (e) {
      throw _mapSignInException(e);
    }
  }

  @override
  Future<void> clearAccessToken(String accessToken) async {
    await _ensureInitialized();
    final authClient =
        _currentAccount?.authorizationClient ?? _googleSignIn.authorizationClient;
    try {
      await authClient.clearAuthorizationToken(accessToken: accessToken);
    } catch (_) {
      // Safe no-op if platform cache already evicted the token.
    }
  }

  @override
  Future<void> disconnect() async {
    await _ensureInitialized();
    _currentAccount = null;
    _lastKnownEmail = null;
    try {
      await _googleSignIn.disconnect();
    } catch (_) {
      await _googleSignIn.signOut();
    }
  }

  GoogleDriveException _mapSignInException(GoogleSignInException e) {
    if (kDebugMode) {
      debugPrint(
        '[GoogleSignIn] code=${e.code.name} description=${e.description} details=${e.details}',
      );
    }
    final detail = (e.description ?? '').trim();
    switch (e.code) {
      case GoogleSignInExceptionCode.canceled:
        return GoogleDriveException(
          kDebugMode && detail.isNotEmpty
              ? 'Google sign-in was canceled ($detail).'
              : 'Google sign-in was canceled.',
          isCanceled: true,
          cause: e,
        );
      case GoogleSignInExceptionCode.clientConfigurationError:
        return GoogleDriveException(
          'Google Sign-In is not configured for this app yet. Add OAuth Client IDs in Google Cloud Console (and GOOGLE_SERVER_CLIENT_ID / google-services.json).',
          isConfigurationError: true,
          cause: e,
        );
      case GoogleSignInExceptionCode.uiUnavailable:
        return GoogleDriveException(
          'Google Drive sign-in requires user confirmation. Open Settings to reconnect.',
          isAuthRequired: true,
          cause: e,
        );
      default:
        return GoogleDriveException(
          e.description?.trim().isNotEmpty == true
              ? e.description!.trim()
              : 'Google authentication failed (${e.code.name}).',
          cause: e,
        );
    }
  }
}

/// Google Drive REST API v3 client operating strictly inside `appDataFolder`.
class GoogleDriveBackupDataSource {
  GoogleDriveBackupDataSource({
    GoogleAuthGateway? authGateway,
    Dio? dio,
  })  : _authGateway = authGateway ?? PluginGoogleAuthGateway(),
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 20),
                receiveTimeout: const Duration(seconds: 60),
                sendTimeout: const Duration(seconds: 60),
              ),
            );

  final GoogleAuthGateway _authGateway;
  final Dio _dio;

  Future<CloudAccountInfo?> tryRestoreSession({String? hintEmail}) =>
      _authGateway.tryRestoreSession(hintEmail: hintEmail);

  Future<CloudAccountInfo> connectAccount() =>
      _authGateway.signInAndAuthorize();

  Future<void> disconnectAccount() => _authGateway.disconnect();

  Future<RemoteBackupMetadata?> fetchLatestBackupMetadata({
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async {
    final files = await _listAppDataBackups(
      interactiveIfNeeded: interactiveIfNeeded,
      hintEmail: hintEmail,
    );
    if (files.isEmpty) return null;
    return files.first;
  }

  Future<RemoteBackupMetadata> uploadLatestEncryptedBackup({
    required String localEncryptedFilePath,
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async {
    final file = File(localEncryptedFilePath);
    if (!await file.exists()) {
      throw const GoogleDriveException(
        'Encrypted backup file could not be read before upload.',
      );
    }
    final bytes = await file.readAsBytes();

    final existing = await _listAppDataBackups(
      interactiveIfNeeded: interactiveIfNeeded,
      hintEmail: hintEmail,
    );

    final RemoteBackupMetadata uploaded;
    if (existing.isEmpty) {
      uploaded = await _createMultipartBackup(
        bytes,
        interactiveIfNeeded: interactiveIfNeeded,
        hintEmail: hintEmail,
      );
    } else {
      uploaded = await _overwriteMediaBackup(
        existing.first.fileId,
        bytes,
        interactiveIfNeeded: interactiveIfNeeded,
        hintEmail: hintEmail,
      );
      // Clean up any duplicate files if a prior interrupted upload left extras.
      for (final duplicate in existing.skip(1)) {
        try {
          await _deleteFile(
            duplicate.fileId,
            interactiveIfNeeded: false,
            hintEmail: hintEmail,
          );
        } catch (_) {
          // Best-effort duplicate cleanup only.
        }
      }
    }
    return uploaded;
  }

  Future<void> downloadLatestBackup({
    required String fileId,
    required String destinationPath,
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) async {
    final bytes = await _withAuthorizedToken<List<int>>(
      interactiveIfNeeded: interactiveIfNeeded,
      hintEmail: hintEmail,
      operation: (token) async {
        final response = await _dio.get<List<int>>(
          'https://www.googleapis.com/drive/v3/files/$fileId',
          queryParameters: const <String, Object>{'alt': 'media'},
          options: Options(
            responseType: ResponseType.bytes,
            headers: _bearerHeader(token),
          ),
        );
        final data = response.data;
        if (data == null || data.isEmpty) {
          throw const GoogleDriveException(
            'Downloaded cloud backup file is empty.',
          );
        }
        return data;
      },
    );

    final dest = File(destinationPath);
    if (!await dest.parent.exists()) {
      await dest.parent.create(recursive: true);
    }
    await dest.writeAsBytes(bytes, flush: true);
  }

  Future<List<RemoteBackupMetadata>> _listAppDataBackups({
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) {
    return _withAuthorizedToken<List<RemoteBackupMetadata>>(
      interactiveIfNeeded: interactiveIfNeeded,
      hintEmail: hintEmail,
      operation: (token) async {
        final response = await _dio.get<Map<String, dynamic>>(
          'https://www.googleapis.com/drive/v3/files',
          queryParameters: const <String, Object>{
            'spaces': 'appDataFolder',
            'q': "name = '$latestCloudBackupFileName' and trashed = false",
            'orderBy': 'modifiedTime desc',
            'pageSize': 10,
            'fields': 'files(id, name, modifiedTime, size)',
          },
          options: Options(headers: _bearerHeader(token)),
        );
        final rawFiles = response.data?['files'];
        if (rawFiles is! List) return const [];
        return rawFiles
            .whereType<Map<Object?, Object?>>()
            .map((raw) => _parseFileMetadata(Map<String, dynamic>.from(raw)))
            .whereType<RemoteBackupMetadata>()
            .toList(growable: false);
      },
    );
  }

  Future<RemoteBackupMetadata> _createMultipartBackup(
    Uint8List bytes, {
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) {
    const boundary = 'moneymanager_drive_boundary_7f3a';
    final metadataJson = jsonEncode(<String, Object>{
      'name': latestCloudBackupFileName,
      'parents': const <String>['appDataFolder'],
    });
    final builder = BytesBuilder(copy: false)
      ..add(
        utf8.encode(
          '--$boundary\r\n'
          'Content-Type: application/json; charset=UTF-8\r\n\r\n'
          '$metadataJson\r\n'
          '--$boundary\r\n'
          'Content-Type: application/octet-stream\r\n\r\n',
        ),
      )
      ..add(bytes)
      ..add(utf8.encode('\r\n--$boundary--\r\n'));
    final body = builder.takeBytes();

    return _withAuthorizedToken<RemoteBackupMetadata>(
      interactiveIfNeeded: interactiveIfNeeded,
      hintEmail: hintEmail,
      operation: (token) async {
        final response = await _dio.post<Map<String, dynamic>>(
          'https://www.googleapis.com/upload/drive/v3/files',
          queryParameters: const <String, Object>{
            'uploadType': 'multipart',
            'fields': 'id, name, modifiedTime, size',
          },
          data: Stream<List<int>>.fromIterable(<List<int>>[body]),
          options: Options(
            contentType: 'multipart/related; boundary=$boundary',
            headers: <String, Object>{
              ..._bearerHeader(token),
              Headers.contentLengthHeader: body.length,
            },
          ),
        );
        final parsed = response.data == null
            ? null
            : _parseFileMetadata(response.data!);
        if (parsed == null) {
          throw const GoogleDriveException(
            'Google Drive did not return uploaded backup metadata.',
          );
        }
        return parsed;
      },
    );
  }

  Future<RemoteBackupMetadata> _overwriteMediaBackup(
    String fileId,
    Uint8List bytes, {
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) {
    return _withAuthorizedToken<RemoteBackupMetadata>(
      interactiveIfNeeded: interactiveIfNeeded,
      hintEmail: hintEmail,
      operation: (token) async {
        final response = await _dio.patch<Map<String, dynamic>>(
          'https://www.googleapis.com/upload/drive/v3/files/$fileId',
          queryParameters: const <String, Object>{
            'uploadType': 'media',
            'fields': 'id, name, modifiedTime, size',
          },
          data: Stream<List<int>>.fromIterable(<List<int>>[bytes]),
          options: Options(
            contentType: 'application/octet-stream',
            headers: <String, Object>{
              ..._bearerHeader(token),
              Headers.contentLengthHeader: bytes.length,
            },
          ),
        );
        final parsed = response.data == null
            ? null
            : _parseFileMetadata(response.data!);
        if (parsed == null) {
          throw const GoogleDriveException(
            'Google Drive did not return updated backup metadata.',
          );
        }
        return parsed;
      },
    );
  }

  Future<void> _deleteFile(
    String fileId, {
    required bool interactiveIfNeeded,
    String? hintEmail,
  }) {
    return _withAuthorizedToken<void>(
      interactiveIfNeeded: interactiveIfNeeded,
      hintEmail: hintEmail,
      operation: (token) async {
        await _dio.delete<void>(
          'https://www.googleapis.com/drive/v3/files/$fileId',
          options: Options(headers: _bearerHeader(token)),
        );
      },
    );
  }

  Future<T> _withAuthorizedToken<T>({
    required bool interactiveIfNeeded,
    required Future<T> Function(String token) operation,
    String? hintEmail,
  }) async {
    final token = await _authGateway.getAccessToken(
      interactiveIfNeeded: interactiveIfNeeded,
      hintEmail: hintEmail,
    );
    if (token == null || token.trim().isEmpty) {
      throw const GoogleDriveException(
        'Google Drive authorization is required. Reconnect your Google account in Settings.',
        isAuthRequired: true,
      );
    }

    try {
      return await operation(token);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await _authGateway.clearAccessToken(token);
        final refreshedToken = await _authGateway.getAccessToken(
          interactiveIfNeeded: interactiveIfNeeded,
          hintEmail: hintEmail,
        );
        if (refreshedToken != null && refreshedToken.trim().isNotEmpty) {
          try {
            return await operation(refreshedToken);
          } on DioException catch (retryErr) {
            throw _mapDioException(retryErr);
          }
        }
      }
      throw _mapDioException(e);
    }
  }

  Map<String, String> _bearerHeader(String token) =>
      <String, String>{'Authorization': 'Bearer $token'};

  RemoteBackupMetadata? _parseFileMetadata(Map<String, dynamic> map) {
    final id = (map['id'] as String? ?? '').trim();
    if (id.isEmpty) return null;
    final name = (map['name'] as String? ?? latestCloudBackupFileName).trim();
    final modifiedRaw = (map['modifiedTime'] as String? ?? '').trim();
    final modified =
        DateTime.tryParse(modifiedRaw)?.toUtc() ?? DateTime.now().toUtc();
    final sizeRaw = map['size'];
    final sizeBytes = switch (sizeRaw) {
      int v => v,
      String s => int.tryParse(s),
      _ => null,
    };
    return RemoteBackupMetadata(
      fileId: id,
      fileName: name,
      modifiedTimeUtc: modified,
      sizeBytes: sizeBytes,
    );
  }

  GoogleDriveException _mapDioException(DioException e) {
    final status = e.response?.statusCode;
    if (status == 401) {
      return GoogleDriveException(
        'Google Drive authorization expired. Reconnect your Google account in Settings.',
        statusCode: status,
        isAuthRequired: true,
        cause: e,
      );
    }
    if (status == 403) {
      return GoogleDriveException(
        'Google Drive access denied. Verify Google Drive API is enabled and appDataFolder permission is granted.',
        statusCode: status,
        cause: e,
      );
    }
    if (status == 404) {
      return GoogleDriveException(
        'Cloud backup file was not found in Google Drive.',
        statusCode: status,
        cause: e,
      );
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.connectionError) {
      return GoogleDriveException(
        'Unable to reach Google Drive. Check your internet connection and try again.',
        statusCode: status,
        cause: e,
      );
    }
    return GoogleDriveException(
      'Google Drive request failed${status == null ? '' : ' (HTTP $status)'}.',
      statusCode: status,
      cause: e,
    );
  }
}
