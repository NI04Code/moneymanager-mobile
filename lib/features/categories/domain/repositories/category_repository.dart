import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_deletion.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_ledger_item.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';

/// Domain contract for managing the infinite nested category tree and
/// executing `WITH RECURSIVE` financial rollups.
abstract interface class CategoryRepository {
  Stream<List<Category>> watchAllCategories({bool includeArchived = false});

  Future<Result<Category?, Failure>> getById(String id);

  Future<Result<Category, Failure>> createCategory({
    String? parentId,
    required String name,
    CategoryType? rootCategoryType,
    String? icon,
    String? colorHex,
    int sortOrder = 0,
    int? monthlyBudgetCapMinor,
    String budgetCapCurrency = 'IDR',
  });

  Future<Result<Category, Failure>> updateCategory({
    required String id,
    String? name,
    String? parentId,
    bool updateParent = false,
    String? icon,
    String? colorHex,
    int? sortOrder,
    bool? isArchived,
    int? monthlyBudgetCapMinor,
    String? budgetCapCurrency,
    bool clearMonthlyBudgetCap = false,
  });

  /// Moves [categoryId] under [newParentId] (or makes it a root when null),
  /// validating against cycles and category_type mismatches.
  Future<Result<void, Failure>> moveCategory({
    required String categoryId,
    String? newParentId,
  });

  Future<Result<CategoryDeletionImpact, Failure>> getDeletionImpact(
    String categoryId,
  );

  /// Atomically deletes [categoryId]. If non-empty and [target] is null, returns
  /// a [ValidationFailure] so callers prompt with [getDeletionImpact].
  Future<Result<void, Failure>> safeDeleteCategory({
    required String categoryId,
    SafeDeleteTarget? target,
  });

  Stream<List<CategoryLedgerItem>> watchAggregatedFolderLedger(
    String categoryId, {
    int limit = 100,
  });

  Stream<List<Category>> watchFrequentExpenseCategories({int limit = 6});

  Stream<CategoryRollup> watchCategoryRollup(
    String categoryId, {
    required String baseCurrency,
  });

  Stream<List<CategoryRollup>> watchRootCategoryRollups({
    required String baseCurrency,
    String? accountId,
    DateTime? monthStart,
    bool includeArchived = false,
  });

  Stream<List<CategoryRollup>> watchChildCategoryRollups(
    String parentId, {
    required String baseCurrency,
    bool includeArchived = false,
  });
}
