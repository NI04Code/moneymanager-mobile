import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/categories/domain/repositories/category_repository.dart';
import 'package:moneymanager_mobile/features/categories/presentation/screens/category_explorer_screen.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';

class _MockCategoryRepo extends Mock implements CategoryRepository {}

void main() {
  testWidgets('creating a category via dialog does not throw on dispose',
      (tester) async {
    final mockRepo = _MockCategoryRepo();
    final now = DateTime.utc(2026, 12, 7);
    final created = Category(
      id: 'cat-1',
      name: 'Food',
      categoryType: CategoryType.expense,
      createdAt: now,
      updatedAt: now,
    );

    when(
      () => mockRepo.createCategory(
        parentId: any(named: 'parentId'),
        name: any(named: 'name'),
        rootCategoryType: any(named: 'rootCategoryType'),
        icon: any(named: 'icon'),
        colorHex: any(named: 'colorHex'),
        sortOrder: any(named: 'sortOrder'),
        monthlyBudgetCapMinor: any(named: 'monthlyBudgetCapMinor'),
      ),
    ).thenAnswer((_) async => Success(created));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          categoryRepositoryProvider.overrideWithValue(mockRepo),
          rootCategoryRollupsProvider
              .overrideWith((_) => Stream.value(const <CategoryRollup>[])),
          monthlyCashFlowProvider.overrideWith(
            (_) => Stream.value(
              const CashFlowSummary(
                baseCurrency: 'IDR',
                totalInflowMinor: 0,
                totalOutflowMinor: 0,
              ),
            ),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const CategoryExplorerScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.create_new_folder_outlined));
    await tester.pumpAndSettle();

    expect(find.text('New Daily Category'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<CategoryType>), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'Food');
    await tester.tap(find.text('Create'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    expect(find.text('New Daily Category'), findsNothing);
    verify(
      () => mockRepo.createCategory(
        parentId: null,
        name: 'Food',
        rootCategoryType: CategoryType.expense,
        monthlyBudgetCapMinor: null,
      ),
    ).called(1);

    // Switch to Investments tab and verify creating category auto-assigns investment type.
    await tester.tap(find.text('Investments').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.create_new_folder_outlined));
    await tester.pumpAndSettle();

    expect(find.text('New Investment Category'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'US Stocks');
    await tester.tap(find.text('Create'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();

    verify(
      () => mockRepo.createCategory(
        parentId: null,
        name: 'US Stocks',
        rootCategoryType: CategoryType.investment,
        monthlyBudgetCapMinor: null,
      ),
    ).called(1);
  });
}
