import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// App-level settings key for biometric / device credential App Lock.
abstract final class AppLockSettingsKeys {
  static const String appLockEnabled = 'app_lock_enabled';
}

/// Device lock / biometric authentication contract for UI & tests.
abstract interface class AppLockService {
  Future<bool> isDeviceSupported();
  Future<bool> authenticate({required String reason});
}

/// Concrete [AppLockService] backed by `local_auth` (Face ID, fingerprint, or
/// device PIN / pattern / passcode fallback).
class LocalAuthAppLockService implements AppLockService {
  LocalAuthAppLockService([LocalAuthentication? auth])
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isDeviceSupported() async {
    try {
      final bio = await _auth.canCheckBiometrics;
      if (bio) return true;
      return await _auth.isDeviceSupported();
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on LocalAuthException {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    } on LocalAuthException {
      return false;
    }
  }
}
