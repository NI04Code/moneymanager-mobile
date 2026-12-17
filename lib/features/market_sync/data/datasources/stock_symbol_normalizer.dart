import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';

/// Shared symbol helpers across official stock APIs and Yahoo Finance fallback.
abstract final class StockSymbolNormalizer {
  /// Returns trimmed uppercase external identifier if configured, otherwise [asset.ticker].
  static String rawSymbol(Asset asset) {
    final ext = asset.externalId?.trim();
    if (ext != null && ext.isNotEmpty) {
      return ext.toUpperCase();
    }
    return asset.ticker.trim().toUpperCase();
  }

  /// True when [asset] belongs to the Indonesia Stock Exchange (`.JK` suffix or
  /// `IDR`-denominated stock/ETF).
  static bool isIndonesianExchangeAsset(Asset asset) {
    final symbol = rawSymbol(asset);
    if (symbol.endsWith('.JK')) return true;
    return asset.currency.trim().toUpperCase() == 'IDR' &&
        (asset.assetClass == AssetClass.stock ||
            asset.assetClass == AssetClass.etf);
  }

  /// Resolves a ticker for Yahoo Finance, appending `.JK` for bare `IDR` stocks/ETFs
  /// (e.g., `AADI` -> `AADI.JK`, `BBCA` -> `BBCA.JK`).
  static String resolveYahooSymbol(Asset asset) {
    final symbol = rawSymbol(asset);
    if (asset.currency.trim().toUpperCase() == 'IDR' &&
        (asset.assetClass == AssetClass.stock ||
            asset.assetClass == AssetClass.etf) &&
        !symbol.contains('.') &&
        !symbol.contains('=') &&
        !symbol.contains('^')) {
      return '$symbol.JK';
    }
    return symbol;
  }

  /// Resolves a ticker for EODHD (`/api/eod/{SYMBOL}`), appending `.JK` for `IDR`
  /// stocks/ETFs and `.US` when a non-IDR stock/ETF omits an exchange suffix.
  static String resolveEodhdSymbol(Asset asset) {
    final symbol = rawSymbol(asset);
    if (symbol.contains('.')) return symbol;
    if (isIndonesianExchangeAsset(asset)) return '$symbol.JK';
    if (asset.assetClass == AssetClass.stock ||
        asset.assetClass == AssetClass.etf) {
      return '$symbol.US';
    }
    return symbol;
  }
}
