import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';

/// Environment key resolver supporting compile-time `--dart-define` /
/// `--dart-define-from-file=.env` and debug-only `.env` fallback.
abstract final class EnvConfig {
  static const String finnhubEnvKey = 'FINNHUB_API_KEY';
  static const String twelveDataEnvKey = 'TWELVE_DATA_API_KEY';
  static const String eodhdEnvKey = 'EODHD_API_KEY';
  static const String googleServerClientIdEnvKey = 'GOOGLE_SERVER_CLIENT_ID';
  static const String googleIosClientIdEnvKey = 'GOOGLE_IOS_CLIENT_ID';

  static const Set<String> _allowedMarketKeys = {
    finnhubEnvKey,
    twelveDataEnvKey,
    eodhdEnvKey,
    googleServerClientIdEnvKey,
    googleIosClientIdEnvKey,
  };

  static const String _defineFinnhub =
      String.fromEnvironment(finnhubEnvKey);
  static const String _defineTwelveData =
      String.fromEnvironment(twelveDataEnvKey);
  static const String _defineEodhd = String.fromEnvironment(eodhdEnvKey);
  static const String _defineGoogleServerClientId =
      String.fromEnvironment(googleServerClientIdEnvKey);
  static const String _defineGoogleIosClientId =
      String.fromEnvironment(googleIosClientIdEnvKey);

  static Map<String, String> _assetValues = const {};

  /// Loads supported market API keys from `.env` in debug builds only so
  /// release binaries never depend on bundled `.env` assets.
  static Future<void> load({AssetBundle? bundle}) async {
    if (!kDebugMode) {
      _assetValues = const {};
      return;
    }
    try {
      final raw = await (bundle ?? rootBundle).loadString('.env');
      _assetValues = parseDotEnv(raw);
    } catch (_) {
      _assetValues = const {};
    }
  }

  /// Replaces in-memory `.env` asset values (primarily for tests).
  static void setTestValues(Map<String, String> values) {
    _assetValues = Map.unmodifiable(values);
  }

  /// Parses `.env` lines into a map limited to known market API keys.
  static Map<String, String> parseDotEnv(String raw) {
    final result = <String, String>{};
    for (final rawLine in raw.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      final normalized =
          line.startsWith('export ') ? line.substring(7).trim() : line;
      final eqIdx = normalized.indexOf('=');
      if (eqIdx <= 0) continue;

      final key = normalized.substring(0, eqIdx).trim();
      if (!_allowedMarketKeys.contains(key)) continue;

      var val = normalized.substring(eqIdx + 1).trim();
      if (val.length >= 2 &&
          ((val.startsWith('"') && val.endsWith('"')) ||
              (val.startsWith("'") && val.endsWith("'")))) {
        val = val.substring(1, val.length - 1);
      }
      if (val.isNotEmpty) {
        result[key] = val;
      }
    }
    return Map.unmodifiable(result);
  }

  /// Returns the `.env` / `--dart-define` value for [settingKey], or `''`.
  static String envValueForSetting(String settingKey) {
    final (envName, defineVal) = switch (settingKey) {
      MarketApiSettingKeys.finnhubApiKey => (finnhubEnvKey, _defineFinnhub),
      MarketApiSettingKeys.twelveDataApiKey => (
          twelveDataEnvKey,
          _defineTwelveData,
        ),
      MarketApiSettingKeys.eodhdApiKey => (eodhdEnvKey, _defineEodhd),
      _ => ('', ''),
    };
    if (defineVal.trim().isNotEmpty) return defineVal.trim();
    return (_assetValues[envName] ?? '').trim();
  }

  /// Resolves the active API key with SQLite Settings taking precedence over `.env`.
  static String resolveMarketApiKey(
    String settingKey, {
    String? savedSetting,
  }) {
    final saved = (savedSetting ?? '').trim();
    if (saved.isNotEmpty) return saved;
    return envValueForSetting(settingKey);
  }

  /// Optional Web OAuth client ID passed as `serverClientId` to `GoogleSignIn`.
  static String? get googleServerClientId {
    final val = _defineGoogleServerClientId.trim().isNotEmpty
        ? _defineGoogleServerClientId.trim()
        : (_assetValues[googleServerClientIdEnvKey] ?? '').trim();
    return val.isEmpty ? null : val;
  }

  /// Optional iOS OAuth client ID passed as `clientId` to `GoogleSignIn`.
  static String? get googleIosClientId {
    final val = _defineGoogleIosClientId.trim().isNotEmpty
        ? _defineGoogleIosClientId.trim()
        : (_assetValues[googleIosClientIdEnvKey] ?? '').trim();
    return val.isEmpty ? null : val;
  }
}
