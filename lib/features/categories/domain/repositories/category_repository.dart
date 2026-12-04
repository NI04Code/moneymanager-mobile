import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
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
  });

  Future<Result<Category, Failure>> updateCategory({
    required String id,
    String? name,
    String? icon,
    String? colorHex,
    int? sortOrder,
    bool? isArchived,
  });

  /// Moves [categoryId] under [newParentId] (or makes it a root when null),
  /// validating against cycles and category_type mismatches.
  Future<Result<void, Failure>> moveCategory({
    required String categoryId,
    String? newParentId,
  });

  Stream<CategoryRollup> watchCategoryRollup(
    String categoryId, {
    required String baseCurrency,
  });

  Stream<List<CategoryRollup>> watchRootCategoryRollups({
    required String baseCurrency,
    bool includeArchived = false,
  });

  Stream<List<CategoryRollup>> watchChildCategoryRollups(
    String parentId, {
    required String baseCurrency,
    bool includeArchived = false,
  });
}
