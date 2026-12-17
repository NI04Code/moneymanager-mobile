import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/theme/app_theme.dart';
import 'package:moneymanager_mobile/core/theme/widgets/workspace_drawer.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/categories/domain/repositories/category_repository.dart';
import 'package:moneymanager_mobile/features/categories/presentation/screens/category_explorer_screen.dart';
import 'package:moneymanager_mobile/features/categories/presentation/widgets/category_crud_dialogs.dart';
import 'package:moneymanager_mobile/features/categories/presentation/widgets/create_category_dialog.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';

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
        budgetCapCurrency: any(named: 'budgetCapCurrency'),
      ),
    ).thenAnswer((_) async => Success(created));

    final monthStart = DateTime.utc(now.year, now.month, 1);
    final liveNow = DateTime.now().toUtc();
    final currentMonthStart = DateTime.utc(liveNow.year, liveNow.month, 1);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          categoryRepositoryProvider.overrideWithValue(mockRepo),
          rootCategoryRollupsProvider
              .overrideWith((_) => Stream.value(const <CategoryRollup>[])),
          dailyCashFlowPeriodFamily(
            (
              monthStart: currentMonthStart,
              accountId: null,
            ),
          ).overrideWith(
            (_) => Stream.value(
              DailyCashFlowSummary(
                baseCurrency: 'IDR',
                monthStart: monthStart,
                carriedOverMinor: 0,
                monthlyInflowMinor: 0,
                monthlyOutflowMinor: 0,
                availableDailyCashMinor: 0,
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
        budgetCapCurrency: 'IDR',
      ),
    ).called(1);

    // Switch to Investments workspace via hamburger drawer and verify creating category auto-assigns investment type.
    await tester.tap(find.byTooltip('Workspaces'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(WorkspaceDrawer),
        matching: find.text('Investments'),
      ),
    );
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
        budgetCapCurrency: 'IDR',
      ),
    ).called(1);
  });

  testWidgets('creating a subcategory hides monthly budget cap input',
      (tester) async {
    final mockRepo = _MockCategoryRepo();
    final now = DateTime.utc(2026, 12, 7);
    final parent = Category(
      id: 'cat-food',
      name: 'Food',
      categoryType: CategoryType.expense,
      createdAt: now,
      updatedAt: now,
    );
    final child = Category(
      id: 'cat-grab',
      parentId: parent.id,
      name: 'Grab',
      categoryType: CategoryType.expense,
      depth: 1,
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
        budgetCapCurrency: any(named: 'budgetCapCurrency'),
      ),
    ).thenAnswer((_) async => Success(child));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          categoryRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => FilledButton(
                onPressed: () => showCreateCategoryDialog(
                  context,
                  ref,
                  parentCategory: parent,
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('New Subcategory in Food'), findsOneWidget);
    expect(find.text('Monthly Budget Cap (IDR, optional)'), findsNothing);
    expect(
      find.text('Monthly budget caps apply only to top-level folders.'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField).first, 'Grab');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    verify(
      () => mockRepo.createCategory(
        parentId: parent.id,
        name: 'Grab',
        rootCategoryType: null,
        monthlyBudgetCapMinor: null,
        budgetCapCurrency: 'IDR',
      ),
    ).called(1);
  });

  testWidgets(
      'edit category dialog enforces root-only budget caps on promote and demote',
      (tester) async {
    final mockRepo = _MockCategoryRepo();
    final now = DateTime.utc(2026, 12, 7);
    final food = Category(
      id: 'cat-food',
      name: 'Food',
      categoryType: CategoryType.expense,
      monthlyBudgetCapMinor: 1000000,
      budgetCapCurrency: 'IDR',
      createdAt: now,
      updatedAt: now,
    );
    final living = Category(
      id: 'cat-living',
      name: 'Living',
      categoryType: CategoryType.expense,
      createdAt: now,
      updatedAt: now,
    );
    final grab = Category(
      id: 'cat-grab',
      parentId: food.id,
      name: 'Grab',
      categoryType: CategoryType.expense,
      depth: 1,
      createdAt: now,
      updatedAt: now,
    );

    when(
      () => mockRepo.updateCategory(
        id: any(named: 'id'),
        name: any(named: 'name'),
        parentId: any(named: 'parentId'),
        updateParent: any(named: 'updateParent'),
        icon: any(named: 'icon'),
        colorHex: any(named: 'colorHex'),
        sortOrder: any(named: 'sortOrder'),
        isArchived: any(named: 'isArchived'),
        monthlyBudgetCapMinor: any(named: 'monthlyBudgetCapMinor'),
        budgetCapCurrency: any(named: 'budgetCapCurrency'),
        clearMonthlyBudgetCap: any(named: 'clearMonthlyBudgetCap'),
      ),
    ).thenAnswer((_) async => Success(food));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          fxRateTableProvider.overrideWithValue(FxRateTable(const [])),
          categoryRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => Column(
                children: [
                  FilledButton(
                    onPressed: () => showEditCategoryDialog(
                      context,
                      ref,
                      category: grab,
                      allCategories: [food, living, grab],
                      baseCurrency: 'IDR',
                    ),
                    child: const Text('Edit Child'),
                  ),
                  FilledButton(
                    onPressed: () => showEditCategoryDialog(
                      context,
                      ref,
                      category: food,
                      allCategories: [food, living, grab],
                      baseCurrency: 'IDR',
                    ),
                    child: const Text('Edit Capped Root'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Editing child hides cap field; promoting to Top-Level Root reveals it.
    await tester.tap(find.text('Edit Child'));
    await tester.pumpAndSettle();
    expect(find.text('Soft Monthly Cap (IDR)'), findsNothing);
    expect(
      find.text('Monthly budget caps apply only to top-level folders.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Food').last);
    await tester.pumpAndSettle();
    expect(find.text('Select Parent Folder'), findsOneWidget);
    await tester.tap(find.text('Top-Level Root').last);
    await tester.pumpAndSettle();

    expect(find.text('Soft Monthly Cap (IDR)'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // 2. Editing capped root shows cap field; demoting under Living warns and clears cap.
    await tester.tap(find.text('Edit Capped Root'));
    await tester.pumpAndSettle();
    expect(find.text('Soft Monthly Cap (IDR)'), findsOneWidget);

    await tester.tap(find.text('Top-Level Root').last);
    await tester.pumpAndSettle();
    expect(find.text('Select Parent Folder'), findsOneWidget);
    // Child "Grab" of "Food" must be excluded to prevent parent cycles.
    expect(find.text('Grab'), findsNothing);

    await tester.enterText(
      find.widgetWithText(TextField, 'Search (e.g. food grab or transport)'),
      'liv',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Living').last);
    await tester.pumpAndSettle();

    expect(find.text('Soft Monthly Cap (IDR)'), findsNothing);
    expect(
      find.text(
        'Moving this folder under a parent will clear its monthly budget cap.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    verify(
      () => mockRepo.updateCategory(
        id: food.id,
        name: 'Food',
        parentId: living.id,
        updateParent: true,
        monthlyBudgetCapMinor: null,
        budgetCapCurrency: null,
        clearMonthlyBudgetCap: true,
      ),
    ).called(1);
  });

  testWidgets(
      'flat CategoryIconSelector saves chosen icon on create and edit dialogs',
      (tester) async {
    final mockRepo = _MockCategoryRepo();
    final now = DateTime.utc(2026, 12, 16);
    final createdFood = Category(
      id: 'cat-food',
      name: 'Food',
      categoryType: CategoryType.expense,
      icon: 'food',
      createdAt: now,
      updatedAt: now,
    );
    final invCategory = Category(
      id: 'cat-inv',
      name: 'Core Portfolio',
      categoryType: CategoryType.investment,
      icon: 'folder',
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
        budgetCapCurrency: any(named: 'budgetCapCurrency'),
      ),
    ).thenAnswer((_) async => Success(createdFood));

    when(
      () => mockRepo.updateCategory(
        id: any(named: 'id'),
        name: any(named: 'name'),
        parentId: any(named: 'parentId'),
        updateParent: any(named: 'updateParent'),
        icon: any(named: 'icon'),
        monthlyBudgetCapMinor: any(named: 'monthlyBudgetCapMinor'),
        budgetCapCurrency: any(named: 'budgetCapCurrency'),
        clearMonthlyBudgetCap: any(named: 'clearMonthlyBudgetCap'),
      ),
    ).thenAnswer((_) async => Success(invCategory));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          baseCurrencyProvider.overrideWith((_) => Stream.value('IDR')),
          fxRateTableProvider.overrideWithValue(FxRateTable(const [])),
          categoryRepositoryProvider.overrideWithValue(mockRepo),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => Column(
                children: [
                  FilledButton(
                    onPressed: () => showCreateCategoryDialog(
                      context,
                      ref,
                      defaultType: CategoryType.expense,
                    ),
                    child: const Text('Open Create'),
                  ),
                  FilledButton(
                    onPressed: () => showEditCategoryDialog(
                      context,
                      ref,
                      category: invCategory,
                      allCategories: [invCategory],
                      baseCurrency: 'IDR',
                    ),
                    child: const Text('Open Edit'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1) Create daily category selecting Food icon.
    await tester.tap(find.text('Open Create'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Category Name'),
      'Dining',
    );
    await tester.tap(find.byIcon(Icons.restaurant_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();

    verify(
      () => mockRepo.createCategory(
        parentId: null,
        name: 'Dining',
        rootCategoryType: CategoryType.expense,
        icon: 'food',
        monthlyBudgetCapMinor: null,
        budgetCapCurrency: 'IDR',
      ),
    ).called(1);

    // 2) Edit investment category switching icon to Portfolio (and verify Gold preset exists).
    await tester.tap(find.text('Open Edit'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Gold'), findsOneWidget);
    expect(find.byIcon(Icons.diamond_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.pie_chart_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    verify(
      () => mockRepo.updateCategory(
        id: invCategory.id,
        name: 'Core Portfolio',
        parentId: null,
        updateParent: true,
        icon: 'portfolio',
        monthlyBudgetCapMinor: null,
        budgetCapCurrency: 'IDR',
        clearMonthlyBudgetCap: false,
      ),
    ).called(1);
  });
}
