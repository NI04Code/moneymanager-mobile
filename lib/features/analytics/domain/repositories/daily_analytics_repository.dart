import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';

/// Segregated analytics contract querying strictly `account_type = 'daily'`
/// and `category_type = 'expense'` records.
abstract interface class DailyAnalyticsRepository {
  Stream<DailyAnalyticsSummary> watchDailyAnalytics({
    int? monthsBack = 6,
    int? daysBack,
    required String baseCurrency,
  });
}
