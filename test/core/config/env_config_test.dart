import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/config/env_config.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';

void main() {
  tearDown(() => EnvConfig.setTestValues(const {}));

  test('EnvConfig.parseDotEnv extracts only allowed market API keys cleanly', () {
    const raw = '''
# Comment line
STITCH_API_KEY=should_be_ignored
FINNHUB_API_KEY="fh_test_123"
TWELVE_DATA_API_KEY='td_test_456'
export EODHD_API_KEY= eod_test_789
EMPTY_KEY=
''';
    final parsed = EnvConfig.parseDotEnv(raw);
    expect(parsed, {
      'FINNHUB_API_KEY': 'fh_test_123',
      'TWELVE_DATA_API_KEY': 'td_test_456',
      'EODHD_API_KEY': 'eod_test_789',
    });
    expect(parsed.containsKey('STITCH_API_KEY'), isFalse);
  });

  test('EnvConfig.resolveMarketApiKey prioritizes SQLite setting over .env', () {
    EnvConfig.setTestValues({
      'FINNHUB_API_KEY': 'fh_from_env',
      'EODHD_API_KEY': 'eod_from_env',
    });

    expect(
      EnvConfig.resolveMarketApiKey(
        MarketApiSettingKeys.finnhubApiKey,
        savedSetting: '',
      ),
      'fh_from_env',
    );
    expect(
      EnvConfig.resolveMarketApiKey(
        MarketApiSettingKeys.finnhubApiKey,
        savedSetting: 'fh_user_override',
      ),
      'fh_user_override',
    );
    expect(
      EnvConfig.resolveMarketApiKey(
        MarketApiSettingKeys.twelveDataApiKey,
        savedSetting: null,
      ),
      '',
    );
  });

  test('EnvConfig resolves optional Google OAuth client IDs from .env', () {
    final parsed = EnvConfig.parseDotEnv('''
GOOGLE_SERVER_CLIENT_ID=web-123.apps.googleusercontent.com
GOOGLE_IOS_CLIENT_ID=ios-456.apps.googleusercontent.com
''');
    EnvConfig.setTestValues(parsed);

    expect(
      EnvConfig.googleServerClientId,
      'web-123.apps.googleusercontent.com',
    );
    expect(
      EnvConfig.googleIosClientId,
      'ios-456.apps.googleusercontent.com',
    );
  });
}
