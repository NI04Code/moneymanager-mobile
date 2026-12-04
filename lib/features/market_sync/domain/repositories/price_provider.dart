import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';

/// Pluggable market price quote returned by a [PriceProvider].
class PriceQuote {
  const PriceQuote({
    required this.assetId,
    required this.price,
    required this.currency,
    required this.quotedAt,
  });

  final String assetId;
  final Decimal price;
  final String currency;
  final DateTime quotedAt;
}

/// Abstract contract for market price providers (Yahoo Finance, CoinGecko,
/// Manual override, or test mocks).
abstract interface class PriceProvider {
  PriceSource get source;

  Future<Result<Map<String, PriceQuote>, Failure>> fetchLatestPrices(
    List<Asset> assets,
  );
}

/// Abstract contract for FX rate providers (e.g., Frankfurter API).
abstract interface class FxProvider {
  Future<Result<Map<String, Decimal>, Failure>> fetchRates({
    required String baseCurrency,
    required Set<String> quoteCurrencies,
  });
}
