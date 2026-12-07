import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/screens/dashboard_screen.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/sync_status.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/usecases/price_sync_service.dart';

class _MockSyncService extends Mock implements PriceSyncService {}

void main() {
  testWidgets(
      'DashboardScreen renders Net Worth, Cash Flow, and Root Categories using pure domain providers',
      (tester) async {
    final mockSync = _MockSyncService();
    when(() => mockSync.latestSummary)
        .thenReturn(const MarketSyncSummary(state: MarketSyncState.completed));
    when(() => mockSync.statusStream).thenAnswer((_) => const Stream.empty());

    final now = DateTime.utc(2026, 12, 4);
    final rootRollup = CategoryRollup(
      category: Category(
        id: 'cat-inv',
        name: 'Investments',
        categoryType: CategoryType.investment,
        createdAt: now,
        updatedAt: now,
      ),
      baseCurrency: 'IDR',
      uninvestedCashMinor: 1500000,
      uninvestedCashByCurrency: const {'IDR': 1500000},
      totalInvestedMinor: 2000000,
      currentPortfolioValueMinor: 2500000,
      unrealizedPlMinor: 500000,
      unrealizedPlPercent: Decimal.fromInt(25),
      realizedPlMinor: 0,
      totalDividendsMinor: 50000,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          rootCategoryRollupsProvider
              .overrideWith((_) => Stream.value([rootRollup])),
          monthlyCashFlowProvider.overrideWith(
            (_) => Stream.value(
              const CashFlowSummary(
                baseCurrency: 'IDR',
                totalInflowMinor: 5000000,
                totalOutflowMinor: 1200000,
              ),
            ),
          ),
          priceSyncServiceProvider.overrideWithValue(mockSync),
        ],
        child: const MaterialApp(home: DashboardScreen()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Net Worth (IDR)'), findsOneWidget);
    expect(find.text('Rp 4,000,000'), findsNWidgets(2));
    expect(find.text('Investments'), findsNWidgets(2));
    expect(find.text('Synced'), findsOneWidget);
  });
}
