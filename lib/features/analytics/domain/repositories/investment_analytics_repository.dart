import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';

/// Segregated analytics contract querying strictly `account_type = 'investment'`
/// and `category_type = 'investment'` records.
abstract interface class InvestmentAnalyticsRepository {
  Stream<InvestmentAnalyticsSummary> watchInvestmentAnalytics({
    int? monthsBack = 6,
    int? daysBack,
    required String baseCurrency,
  });
}
