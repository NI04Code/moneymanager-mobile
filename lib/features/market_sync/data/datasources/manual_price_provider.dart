import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/price_provider.dart';

/// No-op auto-sync provider for manually priced assets (e.g., Indonesian
/// mutual funds / Reksadana NAVs). Manual updates are persisted directly via
/// [BatchManualPriceUpdateUseCase].
class ManualPriceProvider implements PriceProvider {
  const ManualPriceProvider();

  @override
  PriceSource get source => PriceSource.manual;

  @override
  Future<Result<Map<String, PriceQuote>, Failure>> fetchLatestPrices(
    List<Asset> assets,
  ) async {
    return const Success({});
  }
}
