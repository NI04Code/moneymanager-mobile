import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_rollup.dart';
import 'package:moneymanager_mobile/features/categories/presentation/widgets/category_rollup_header_card.dart';
import 'package:moneymanager_mobile/features/categories/presentation/widgets/create_category_dialog.dart';
import 'package:moneymanager_mobile/features/categories/presentation/widgets/holding_summary_tile.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/root_category_breakdown_list.dart';

class CategoryExplorerScreen extends ConsumerWidget {
  const CategoryExplorerScreen({
    super.key,
    this.categoryId,
  });

  /// When null, displays root categories; otherwise drills into [categoryId].
  final String? categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentId = categoryId;
    if (currentId == null) {
      final rootsAsync = ref.watch(rootCategoryRollupsProvider);
      return Scaffold(
        appBar: AppBar(
          title: const Text('Categories'),
          actions: [
            IconButton(
              icon: const Icon(Icons.create_new_folder_outlined),
              tooltip: 'New Root Category',
              onPressed: () => showCreateCategoryDialog(context, ref),
            ),
          ],
        ),
        body: rootsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (roots) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              RootCategoryBreakdownList(
                rollups: roots,
                onSelectCategory: (rollup) => _openSubfolder(context, rollup),
              ),
            ],
          ),
        ),
      );
    }

    final rollupAsync = ref.watch(categoryRollupFamily(currentId));
    final childrenAsync = ref.watch(childCategoryRollupsFamily(currentId));
    final holdingsAsync = ref.watch(holdingsInSubtreeFamily(currentId));

    return Scaffold(
      appBar: AppBar(
        title: Text(rollupAsync.valueOrNull?.category.name ?? 'Category'),
        actions: [
          IconButton(
            icon: const Icon(Icons.create_new_folder_outlined),
            tooltip: 'Add Subcategory',
            onPressed: () => showCreateCategoryDialog(
              context,
              ref,
              parentCategory: rollupAsync.valueOrNull?.category,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          rollupAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('Error: $e'),
            data: (rollup) => CategoryRollupHeaderCard(rollup: rollup),
          ),
          const SizedBox(height: 16),
          Text('Subcategories', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          childrenAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (e, _) => Text('Error: $e'),
            data: (children) => children.isEmpty
                ? const Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('No subcategories inside this folder.'),
                    ),
                  )
                : RootCategoryBreakdownList(
                    rollups: children,
                    onSelectCategory: (r) => _openSubfolder(context, r),
                  ),
          ),
          const SizedBox(height: 16),
          Text(
            'Option A Holdings (Subtree)',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          holdingsAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (e, _) => Text('Error: $e'),
            data: (holdings) => holdings.isEmpty
                ? const Card(
                    child: Padding(
                      padding: EdgeInsets.all(14),
                      child: Text('No active asset holdings in this subtree.'),
                    ),
                  )
                : Column(
                    children: holdings
                        .map((h) => HoldingSummaryTile(holding: h))
                        .toList(growable: false),
                  ),
          ),
        ],
      ),
    );
  }

  void _openSubfolder(BuildContext context, CategoryRollup rollup) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CategoryExplorerScreen(categoryId: rollup.category.id),
      ),
    );
  }
}
