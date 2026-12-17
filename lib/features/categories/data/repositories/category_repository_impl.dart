import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/categories/data/datasources/category_dao.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_deletion.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_ledger_item.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/categories/domain/repositories/category_repository.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';

class CategoryRepositoryImpl implements CategoryRepository {
  CategoryRepositoryImpl(this._dao, this._ids);

  final CategoryDao _dao;
  final IdGenerator _ids;

  @override
  Stream<List<Category>> watchAllCategories({bool includeArchived = false}) {
    return _dao
        .watchAllCategories(includeArchived: includeArchived)
        .map((rows) => rows.map(_mapRow).toList(growable: false));
  }

  @override
  Future<Result<Category?, Failure>> getById(String id) async {
    try {
      final row = await _dao.getById(id);
      return Success(row == null ? null : _mapRow(row));
    } catch (e) {
      return Err(DatabaseFailure('Failed to load category: $e', cause: e));
    }
  }

  @override
  Future<Result<Category, Failure>> createCategory({
    String? parentId,
    required String name,
    CategoryType? rootCategoryType,
    String? icon,
    String? colorHex,
    int sortOrder = 0,
    int? monthlyBudgetCapMinor,
    String budgetCapCurrency = 'IDR',
  }) async {
    final trimmedName = name.trim();
    final normalizedCapCur = budgetCapCurrency.trim().toUpperCase();
    if (trimmedName.isEmpty) {
      return const Err(ValidationFailure('Category name cannot be empty.'));
    }
    if (monthlyBudgetCapMinor != null && monthlyBudgetCapMinor < 0) {
      return const Err(
        ValidationFailure('Monthly budget cap cannot be negative.'),
      );
    }

    try {
      final CategoryType effectiveType;
      final int depth;

      if (parentId == null) {
        if (rootCategoryType == null) {
          return const Err(
            CategoryHierarchyFailure(
              'Root categories must specify a category_type.',
            ),
          );
        }
        effectiveType = rootCategoryType;
        depth = 0;
      } else {
        final parent = await _dao.getById(parentId);
        if (parent == null) {
          return Err(
            NotFoundFailure('Parent category "$parentId" not found.'),
          );
        }
        effectiveType = CategoryType.fromDb(parent.categoryType);
        if (rootCategoryType != null && rootCategoryType != effectiveType) {
          return Err(
            CategoryHierarchyFailure(
              'Child category must inherit parent type (${effectiveType.dbValue}).',
            ),
          );
        }
        depth = parent.depth + 1;
      }

      if (monthlyBudgetCapMinor != null &&
          (parentId != null || effectiveType != CategoryType.expense)) {
        return const Err(
          ValidationFailure(
            'Only top-level expense categories can have a monthly budget cap.',
          ),
        );
      }

      final now = DateTime.now().toUtc();
      final id = _ids.nextId();
      await _dao.insertCategory(
        CategoriesCompanion.insert(
          id: id,
          parentId: Value(parentId),
          name: trimmedName,
          categoryType: effectiveType.dbValue,
          depth: Value(depth),
          icon: Value(icon),
          colorHex: Value(colorHex),
          sortOrder: Value(sortOrder),
          monthlyBudgetCapMinor: Value(monthlyBudgetCapMinor),
          budgetCapCurrency: Value(normalizedCapCur),
          createdAt: now,
          updatedAt: now,
        ),
      );
      final inserted = await _dao.getById(id);
      return Success(_mapRow(inserted!));
    } catch (e) {
      return Err(DatabaseFailure('Failed to create category: $e', cause: e));
    }
  }

  @override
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
  }) async {
    if (name != null && name.trim().isEmpty) {
      return const Err(ValidationFailure('Category name cannot be empty.'));
    }
    if (monthlyBudgetCapMinor != null && monthlyBudgetCapMinor < 0) {
      return const Err(
        ValidationFailure('Monthly budget cap cannot be negative.'),
      );
    }
    try {
      return await _dao.attachedDatabase.transaction(() async {
        final existing = await _dao.getById(id);
        if (existing == null) {
          return Err(NotFoundFailure('Category "$id" not found.'));
        }
        final effectiveParentId = updateParent ? parentId : existing.parentId;
        if (monthlyBudgetCapMinor != null &&
            (effectiveParentId != null ||
                CategoryType.fromDb(existing.categoryType) !=
                    CategoryType.expense)) {
          return const Err(
            ValidationFailure(
              'Only top-level expense categories can have a monthly budget cap.',
            ),
          );
        }

        final demotingToChild =
            updateParent && parentId != existing.parentId && parentId != null;
        final shouldClearCap = clearMonthlyBudgetCap || demotingToChild;
        final now = DateTime.now().toUtc();

        if (updateParent && parentId != existing.parentId) {
          var newDepth = 0;
          if (parentId != null) {
            final newParent = await _dao.getById(parentId);
            if (newParent == null) {
              return Err(
                NotFoundFailure('Target parent "$parentId" not found.'),
              );
            }
            if (newParent.categoryType != existing.categoryType) {
              return const Err(
                CategoryHierarchyFailure(
                  'Cannot move category under a parent of a different category_type.',
                ),
              );
            }
            if (await _dao.wouldCreateCycle(
              categoryId: id,
              newParentId: parentId,
            )) {
              return const Err(
                CategoryHierarchyFailure(
                  'Cannot move a category into itself or one of its descendants.',
                ),
              );
            }
            newDepth = newParent.depth + 1;
          }
          await _dao.moveCategorySubtree(
            categoryId: id,
            newParentId: parentId,
            newDepth: newDepth,
            updatedAt: now,
            clearMonthlyBudgetCap: demotingToChild,
          );
        }

        await _dao.updateCategoryById(
          id,
          CategoriesCompanion(
            name: name == null ? const Value.absent() : Value(name.trim()),
            icon: icon == null ? const Value.absent() : Value(icon),
            colorHex: colorHex == null ? const Value.absent() : Value(colorHex),
            sortOrder:
                sortOrder == null ? const Value.absent() : Value(sortOrder),
            isArchived:
                isArchived == null ? const Value.absent() : Value(isArchived),
            monthlyBudgetCapMinor: shouldClearCap
                ? const Value(null)
                : (monthlyBudgetCapMinor == null
                    ? const Value.absent()
                    : Value(monthlyBudgetCapMinor)),
            budgetCapCurrency: budgetCapCurrency == null
                ? const Value.absent()
                : Value(budgetCapCurrency.trim().toUpperCase()),
            updatedAt: Value(now),
          ),
        );
        final updated = await _dao.getById(id);
        return Success(_mapRow(updated!));
      });
    } catch (e) {
      return Err(DatabaseFailure('Failed to update category: $e', cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> moveCategory({
    required String categoryId,
    String? newParentId,
  }) async {
    try {
      return await _dao.attachedDatabase.transaction(() async {
        final target = await _dao.getById(categoryId);
        if (target == null) {
          return Err(NotFoundFailure('Category "$categoryId" not found.'));
        }

        var newDepth = 0;
        if (newParentId != null) {
          final newParent = await _dao.getById(newParentId);
          if (newParent == null) {
            return Err(
              NotFoundFailure('Target parent "$newParentId" not found.'),
            );
          }
          if (newParent.categoryType != target.categoryType) {
            return const Err(
              CategoryHierarchyFailure(
                'Cannot move category under a parent of a different category_type.',
              ),
            );
          }
          final createsCycle = await _dao.wouldCreateCycle(
            categoryId: categoryId,
            newParentId: newParentId,
          );
          if (createsCycle) {
            return const Err(
              CategoryHierarchyFailure(
                'Cannot move a category into itself or one of its descendants.',
              ),
            );
          }
          newDepth = newParent.depth + 1;
        }

        final now = DateTime.now().toUtc();
        await _dao.moveCategorySubtree(
          categoryId: categoryId,
          newParentId: newParentId,
          newDepth: newDepth,
          updatedAt: now,
          clearMonthlyBudgetCap: newParentId != null,
        );
        return const Success(null);
      });
    } catch (e) {
      return Err(DatabaseFailure('Failed to move category: $e', cause: e));
    }
  }

  @override
  Future<Result<CategoryDeletionImpact, Failure>> getDeletionImpact(
    String categoryId,
  ) async {
    try {
      final existing = await _dao.getById(categoryId);
      if (existing == null) {
        return Err(NotFoundFailure('Category "$categoryId" not found.'));
      }
      final counts = await _dao.getDeletionCounts(categoryId);
      return Success(
        CategoryDeletionImpact(
          categoryId: categoryId,
          parentId: existing.parentId,
          directChildCount: counts.children,
          directLedgerEntryCount: counts.ledgerEntries,
          directPositionCount: counts.positions,
          directTradeRecordCount: counts.trades,
        ),
      );
    } catch (e) {
      return Err(
        DatabaseFailure('Failed to inspect category deletion impact: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<void, Failure>> safeDeleteCategory({
    required String categoryId,
    SafeDeleteTarget? target,
  }) async {
    try {
      return await _dao.attachedDatabase.transaction(() async {
        final existing = await _dao.getById(categoryId);
        if (existing == null) {
          return Err(NotFoundFailure('Category "$categoryId" not found.'));
        }
        final counts = await _dao.getDeletionCounts(categoryId);
        final hasDependents = counts.children > 0 ||
            counts.ledgerEntries > 0 ||
            counts.positions > 0 ||
            counts.trades > 0;

        if (hasDependents && target == null) {
          return const Err(
            ValidationFailure(
              'Category has child folders or records. Choose how to reassign them before deleting.',
            ),
          );
        }

        final effectiveTarget = target ?? SafeDeleteTarget.toUncategorized;
        if (effectiveTarget == SafeDeleteTarget.toParent &&
            existing.parentId == null) {
          return const Err(
            ValidationFailure(
              'Root categories have no parent folder; move records to Uncategorized instead.',
            ),
          );
        }
        if (effectiveTarget == SafeDeleteTarget.toUncategorized &&
            (counts.positions > 0 || counts.trades > 0)) {
          return const Err(
            CategoryHierarchyFailure(
              'Investment folders with holdings must be moved to a parent investment category, not Uncategorized.',
            ),
          );
        }

        final int targetChildDepth;
        if (effectiveTarget == SafeDeleteTarget.toParent) {
          final parent = await _dao.getById(existing.parentId!);
          targetChildDepth = (parent?.depth ?? 0) + 1;
        } else {
          targetChildDepth = 0;
        }

        await _dao.executeSafeDelete(
          categoryId: categoryId,
          targetParentId: effectiveTarget == SafeDeleteTarget.toParent
              ? existing.parentId
              : null,
          targetChildDepth: targetChildDepth,
          toUncategorized: effectiveTarget == SafeDeleteTarget.toUncategorized,
          now: DateTime.now().toUtc(),
        );
        return const Success(null);
      });
    } catch (e) {
      return Err(DatabaseFailure('Failed to delete category: $e', cause: e));
    }
  }

  @override
  Stream<List<CategoryLedgerItem>> watchAggregatedFolderLedger(
    String categoryId, {
    int limit = 100,
  }) {
    return _dao
        .watchAggregatedFolderLedgerRows(categoryId, limit: limit)
        .map((rows) {
      return rows.map((r) {
        final entryCatId = r.read<String?>('entry_category_id');
        return CategoryLedgerItem(
          transactionId: r.read<String>('entry_transaction_id'),
          txType: TransactionType.fromDb(r.read<String>('tx_type')),
          occurredAt: DateTime.fromMillisecondsSinceEpoch(
            r.read<int>('tx_occurred_at'),
            isUtc: true,
          ),
          description: r.read<String>('tx_description'),
          accountId: r.read<String>('entry_account_id'),
          accountName: r.read<String>('account_name'),
          categoryName: r.read<String>('category_name'),
          isDescendant: entryCatId != null && entryCatId != categoryId,
          entry: LedgerEntry(
            id: r.read<String>('entry_id'),
            transactionId: r.read<String>('entry_transaction_id'),
            accountId: r.read<String>('entry_account_id'),
            categoryId: entryCatId,
            entryRole: LedgerEntryRole.fromDb(r.read<String>('entry_role')),
            amountMinor: r.read<int>('entry_amount_minor'),
            currency: r.read<String>('entry_currency'),
            fxRateToBase:
                Decimal.parse(r.read<String>('entry_fx_rate_to_base')),
            memo: r.read<String?>('entry_memo'),
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              r.read<int>('entry_created_at'),
              isUtc: true,
            ),
          ),
        );
      }).toList(growable: false);
    });
  }

  @override
  Stream<List<Category>> watchFrequentExpenseCategories({int limit = 6}) {
    return _dao
        .watchFrequentExpenseCategories(limit: limit)
        .map((rows) => rows.map(_mapRow).toList(growable: false));
  }

  @override
  Stream<CategoryRollup> watchCategoryRollup(
    String categoryId, {
    required String baseCurrency,
  }) {
    return _dao.watchRollupChanges().asyncMap((_) async {
      final list = await _computeRollups(
        categoryId: categoryId,
        baseCurrency: baseCurrency,
        includeArchived: true,
      );
      if (list.isEmpty) {
        throw StateError('Category "$categoryId" not found.');
      }
      return list.first;
    });
  }

  @override
  Stream<List<CategoryRollup>> watchRootCategoryRollups({
    required String baseCurrency,
    String? accountId,
    DateTime? monthStart,
    bool includeArchived = false,
  }) {
    return _dao.watchRollupChanges().asyncMap((_) {
      return _computeRollups(
        rootsOnly: true,
        accountId: accountId,
        monthStart: monthStart,
        baseCurrency: baseCurrency,
        includeArchived: includeArchived,
      );
    });
  }

  @override
  Stream<List<CategoryRollup>> watchChildCategoryRollups(
    String parentId, {
    required String baseCurrency,
    bool includeArchived = false,
  }) {
    return _dao.watchRollupChanges().asyncMap((_) {
      return _computeRollups(
        parentId: parentId,
        baseCurrency: baseCurrency,
        includeArchived: includeArchived,
      );
    });
  }

  Future<List<CategoryRollup>> _computeRollups({
    String? categoryId,
    String? parentId,
    String? accountId,
    DateTime? monthStart,
    bool rootsOnly = false,
    required String baseCurrency,
    required bool includeArchived,
  }) async {
    final normalizedBase = baseCurrency.trim().toUpperCase();

    final targets = await _dao.fetchTargets(
      categoryId: categoryId,
      parentId: parentId,
      rootsOnly: rootsOnly,
      includeArchived: includeArchived,
    );
    if (targets.isEmpty) return const [];

    final cashRows = await _dao.fetchRecursiveCashTotals(
      categoryId: categoryId,
      parentId: parentId,
      accountId: accountId,
      rootsOnly: rootsOnly,
      includeArchived: includeArchived,
    );
    final linkedCashRows = await _dao.fetchLinkedAccountCashTotals(
      categoryId: categoryId,
      parentId: parentId,
      accountId: accountId,
      rootsOnly: rootsOnly,
      includeArchived: includeArchived,
    );
    final positionRows = await _dao.fetchRecursivePositions(
      categoryId: categoryId,
      parentId: parentId,
      accountId: accountId,
      rootsOnly: rootsOnly,
      includeArchived: includeArchived,
    );
    final refDate = monthStart ?? DateTime.now();
    final effectiveMonthStart =
        DateTime(refDate.year, refDate.month, 1).toUtc();
    final nextMonthStart =
        DateTime(refDate.year, refDate.month + 1, 1).toUtc();
    final spentRows = await _dao.fetchRecursiveMonthlyOutflows(
      from: effectiveMonthStart,
      to: nextMonthStart,
      categoryId: categoryId,
      parentId: parentId,
      accountId: accountId,
      rootsOnly: rootsOnly,
      includeArchived: includeArchived,
    );
    final fxRows = await _dao.fetchAllFxRates();
    final fxTable = FxRateTable(
      fxRows
          .map(
            (r) => (
              base: r.baseCurrency,
              quote: r.quoteCurrency,
              rate: r.rate,
            ),
          )
          .toList(growable: false),
    );

    final cashByTarget = <String, Map<String, int>>{};
    for (final row in cashRows) {
      final bucket = cashByTarget.putIfAbsent(row.targetId, () => {});
      bucket[row.currency] = (bucket[row.currency] ?? 0) + row.cashMinor;
    }

    final linkedCashByTarget = <String, Map<String, int>>{};
    for (final row in linkedCashRows) {
      final bucket = linkedCashByTarget.putIfAbsent(row.targetId, () => {});
      bucket[row.currency] = (bucket[row.currency] ?? 0) + row.cashMinor;
    }

    final positionsByTarget = <String, List<RawCategoryPositionRow>>{};
    for (final row in positionRows) {
      positionsByTarget.putIfAbsent(row.targetId, () => []).add(row);
    }

    final spentByTarget = <String, Map<String, int>>{};
    for (final row in spentRows) {
      final bucket = spentByTarget.putIfAbsent(row.targetId, () => {});
      bucket[row.currency] = (bucket[row.currency] ?? 0) + row.cashMinor;
    }

    return targets.map((catRow) {
      var nativeCash = cashByTarget[catRow.id] ?? const <String, int>{};
      var cashBaseMinor = 0;
      var missingFx = false;

      for (final entry in nativeCash.entries) {
        final converted = fxTable.convertMinor(
          amountMinor: entry.value,
          fromCurrency: entry.key,
          toCurrency: normalizedBase,
        );
        cashBaseMinor += converted.amountMinor;
        missingFx = missingFx || converted.missingRate;
      }

      // Under Account-level Buying Power pooling, inflows/transfers have
      // `category_id = NULL`, so category-tagged cash totals on investment
      // buckets can be negative (-costBasis). Fall back to distinct linked
      // investment accounts' buying power when no category-allocated cash >= 0.
      if (catRow.categoryType == 'investment' && cashBaseMinor < 0) {
        final linked = linkedCashByTarget[catRow.id] ?? const <String, int>{};
        nativeCash = linked;
        cashBaseMinor = 0;
        for (final entry in linked.entries) {
          final converted = fxTable.convertMinor(
            amountMinor: entry.value,
            fromCurrency: entry.key,
            toCurrency: normalizedBase,
          );
          cashBaseMinor += converted.amountMinor;
          missingFx = missingFx || converted.missingRate;
        }
      }

      var totalInvestedBase = 0;
      var totalMarketValueBase = 0;
      var realizedPlBase = 0;
      var dividendsBase = 0;

      final positions =
          positionsByTarget[catRow.id] ?? const <RawCategoryPositionRow>[];
      final hasOpenPositions = positions.any(
        (p) => p.unitsHeld > Decimal.zero || p.totalCostBasisMinor > 0,
      );
      for (final pos in positions) {
        final costConv = fxTable.convertMinor(
          amountMinor: pos.totalCostBasisMinor,
          fromCurrency: pos.positionCurrency,
          toCurrency: normalizedBase,
        );
        totalInvestedBase += costConv.amountMinor;
        missingFx = missingFx || costConv.missingRate;

        final realizedConv = fxTable.convertMinor(
          amountMinor: pos.realizedPlMinor,
          fromCurrency: pos.positionCurrency,
          toCurrency: normalizedBase,
        );
        realizedPlBase += realizedConv.amountMinor;
        missingFx = missingFx || realizedConv.missingRate;

        final divConv = fxTable.convertMinor(
          amountMinor: pos.totalDividendsMinor,
          fromCurrency: pos.positionCurrency,
          toCurrency: normalizedBase,
        );
        dividendsBase += divConv.amountMinor;
        missingFx = missingFx || divConv.missingRate;

        if (pos.unitsHeld > Decimal.zero && pos.lastPrice > Decimal.zero) {
          final majorInAssetCurrency = pos.unitsHeld * pos.lastPrice;
          final assetToBaseRate = fxTable.resolveRate(
            fromCurrency: pos.assetCurrency,
            toCurrency: normalizedBase,
          );
          if (assetToBaseRate == null) {
            missingFx = true;
          } else {
            totalMarketValueBase += DecimalMath.decimalToMinorUnits(
              majorInAssetCurrency * assetToBaseRate,
              normalizedBase,
            );
          }
        }
      }

      final unrealizedPlBase = totalMarketValueBase - totalInvestedBase;
      var unrealizedPct = DecimalMath.computeReturnPercent(
        profitLossMinor: unrealizedPlBase,
        costBasisMinor: totalInvestedBase,
      );
      if (totalInvestedBase == 0 && hasOpenPositions) {
        // When display-currency FX is not cached yet, compute exact native P/L %
        // if all open positions in the folder share a single currency.
        final nativeCurrencies = {
          for (final p in positions)
            if (p.unitsHeld > Decimal.zero && p.totalCostBasisMinor > 0)
              p.positionCurrency.trim().toUpperCase(),
        };
        if (nativeCurrencies.length == 1) {
          var nativeCost = 0;
          var nativeMarket = 0;
          var nativeResolvable = true;
          for (final pos in positions) {
            if (pos.unitsHeld <= Decimal.zero &&
                pos.totalCostBasisMinor <= 0) {
              continue;
            }
            nativeCost += pos.totalCostBasisMinor;
            if (pos.unitsHeld > Decimal.zero && pos.lastPrice > Decimal.zero) {
              final rateToPos = fxTable.resolveRate(
                fromCurrency: pos.assetCurrency,
                toCurrency: pos.positionCurrency,
              );
              if (rateToPos == null) {
                nativeResolvable = false;
                break;
              }
              nativeMarket += DecimalMath.decimalToMinorUnits(
                (pos.unitsHeld * pos.lastPrice) * rateToPos,
                pos.positionCurrency,
              );
            }
          }
          if (nativeResolvable && nativeCost > 0) {
            unrealizedPct = DecimalMath.computeReturnPercent(
              profitLossMinor: nativeMarket - nativeCost,
              costBasisMinor: nativeCost,
            );
          }
        }
      }

      final spentMap = spentByTarget[catRow.id] ?? const <String, int>{};
      var spentThisMonthBase = 0;
      for (final entry in spentMap.entries) {
        final conv = fxTable.convertMinor(
          amountMinor: entry.value,
          fromCurrency: entry.key,
          toCurrency: normalizedBase,
        );
        spentThisMonthBase += conv.amountMinor;
        missingFx = missingFx || conv.missingRate;
      }

      int? effectiveCap;
      if (catRow.parentId == null &&
          catRow.categoryType == 'expense' &&
          catRow.monthlyBudgetCapMinor != null) {
        final conv = fxTable.convertMinor(
          amountMinor: catRow.monthlyBudgetCapMinor!,
          fromCurrency: catRow.budgetCapCurrency,
          toCurrency: normalizedBase,
        );
        if (conv.missingRate) {
          missingFx = true;
        } else {
          effectiveCap = conv.amountMinor;
        }
      }

      return CategoryRollup(
        category: _mapRow(catRow),
        baseCurrency: normalizedBase,
        uninvestedCashMinor: cashBaseMinor,
        uninvestedCashByCurrency: Map.unmodifiable(nativeCash),
        totalInvestedMinor: totalInvestedBase,
        currentPortfolioValueMinor: totalMarketValueBase,
        unrealizedPlMinor: unrealizedPlBase,
        unrealizedPlPercent: unrealizedPct,
        realizedPlMinor: realizedPlBase,
        totalDividendsMinor: dividendsBase,
        spentThisMonthMinor: spentThisMonthBase,
        effectiveMonthlyBudgetCapMinor: effectiveCap,
        hasMissingFxRate: missingFx,
        hasOpenPositions: hasOpenPositions,
      );
    }).toList(growable: false);
  }

  Category _mapRow(CategoryRow row) {
    return Category(
      id: row.id,
      parentId: row.parentId,
      name: row.name,
      categoryType: CategoryType.fromDb(row.categoryType),
      depth: row.depth,
      icon: row.icon,
      colorHex: row.colorHex,
      isArchived: row.isArchived,
      sortOrder: row.sortOrder,
      monthlyBudgetCapMinor: row.monthlyBudgetCapMinor,
      budgetCapCurrency: row.budgetCapCurrency,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
