import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/utils/category_tree_builder.dart';

/// Searchable hierarchical bottom sheet for choosing any parent category or
/// nested subcategory while keeping same-named branches distinct.
class CategoryPickerSheet extends StatefulWidget {
  const CategoryPickerSheet({
    super.key,
    required this.title,
    required this.categories,
    this.selectedCategoryId,
    this.multiSelect = false,
    this.initialSelectedIds = const {},
  });

  final String title;
  final List<Category> categories;
  final String? selectedCategoryId;
  final bool multiSelect;
  final Set<String> initialSelectedIds;

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required List<Category> categories,
    String? selectedCategoryId,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CategoryPickerSheet(
        title: title,
        categories: categories,
        selectedCategoryId: selectedCategoryId,
      ),
    );
  }

  static Future<Set<String>?> showMulti(
    BuildContext context, {
    required String title,
    required List<Category> categories,
    Set<String> selectedCategoryIds = const {},
  }) {
    return showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CategoryPickerSheet(
        title: title,
        categories: categories,
        multiSelect: true,
        initialSelectedIds: selectedCategoryIds,
      ),
    );
  }

  @override
  State<CategoryPickerSheet> createState() => _CategoryPickerSheetState();
}

class _CategoryPickerSheetState extends State<CategoryPickerSheet> {
  final _searchCtrl = TextEditingController();
  final _collapsedRootIds = <String>{};
  late final List<CategoryTreeGroup> _allGroups;
  late final Set<String> _multiSelected = {...widget.initialSelectedIds};

  @override
  void initState() {
    super.initState();
    _allGroups = groupCategoryTrees(widget.categories);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final tokens = _searchCtrl.text
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList(growable: false);

    final visibleGroups = _filterGroups(tokens);
    final isSearching = tokens.isNotEmpty;

    final safePadding = MediaQuery.paddingOf(context);
    final navBottomInset = AppSpacing.sheetNavInset(context);

    return Padding(
      padding: EdgeInsets.only(
        left: safePadding.left,
        right: safePadding.right,
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select ${widget.title}',
                          style: AppTypography.headlineMd(
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          widget.multiSelect
                              ? 'Choose one or more categories to filter records'
                              : 'Choose a parent folder or specific subcategory',
                          style: AppTypography.bodySm(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageMargin,
              ),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search (e.g. food grab or transport)',
                  prefixIcon: Icon(
                    Icons.search,
                    size: 18,
                    color: colors.onSurfaceMuted,
                  ),
                  suffixIcon: isSearching
                      ? IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.clear, size: 16),
                        )
                      : null,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: visibleGroups.isEmpty
                  ? Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.xl,
                        AppSpacing.xl,
                        AppSpacing.xl,
                        AppSpacing.xl + (widget.multiSelect ? 0 : navBottomInset),
                      ),
                      child: Center(
                        child: Text(
                          'No matching categories found.',
                          style: AppTypography.bodySm(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        0,
                        AppSpacing.pageMargin,
                        AppSpacing.xl + (widget.multiSelect ? 0 : navBottomInset),
                      ),
                      itemCount: visibleGroups.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (_, idx) {
                        final group = visibleGroups[idx];
                        final rootId = group.root.category.id;
                        final collapsed =
                            !isSearching && _collapsedRootIds.contains(rootId);
                        final selectedSet = widget.multiSelect
                            ? _multiSelected
                            : {
                                if (widget.selectedCategoryId != null)
                                  widget.selectedCategoryId!,
                              };
                        return _TreeGroupCard(
                          group: group,
                          selectedIds: selectedSet,
                          multiSelect: widget.multiSelect,
                          collapsed: collapsed,
                          onToggleCollapse: group.descendants.isEmpty
                              ? null
                              : () => setState(() {
                                    if (!collapsed) {
                                      _collapsedRootIds.add(rootId);
                                    } else {
                                      _collapsedRootIds.remove(rootId);
                                    }
                                  }),
                          onSelect: (id) {
                            if (widget.multiSelect) {
                              setState(() {
                                if (!_multiSelected.add(id)) {
                                  _multiSelected.remove(id);
                                }
                              });
                            } else {
                              Navigator.pop(context, id);
                            }
                          },
                        );
                      },
                    ),
            ),
            if (widget.multiSelect)
              Container(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.sm,
                  AppSpacing.pageMargin,
                  AppSpacing.md + navBottomInset,
                ),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  border: Border(
                    top: BorderSide(color: colors.outline, width: 1),
                  ),
                ),
                child: Row(
                  children: [
                    TextButton(
                      onPressed: _multiSelected.isEmpty
                          ? null
                          : () => setState(() => _multiSelected.clear()),
                      child: const Text('Clear'),
                    ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () => Navigator.pop(
                        context,
                        Set<String>.unmodifiable(_multiSelected),
                      ),
                      child: Text(
                        _multiSelected.isEmpty
                            ? 'Show All'
                            : 'Apply (${_multiSelected.length})',
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<CategoryTreeGroup> _filterGroups(List<String> tokens) {
    if (tokens.isEmpty) return _allGroups;
    bool matches(CategoryTreeNode node) {
      final haystack = node.fullPath.toLowerCase();
      return tokens.every(haystack.contains);
    }

    final result = <CategoryTreeGroup>[];
    for (final group in _allGroups) {
      final rootMatch = matches(group.root);
      final matchingChildren =
          group.descendants.where(matches).toList(growable: false);
      if (rootMatch || matchingChildren.isNotEmpty) {
        result.add(
          CategoryTreeGroup(
            root: group.root,
            descendants: rootMatch && matchingChildren.isEmpty
                ? group.descendants
                : matchingChildren,
          ),
        );
      }
    }
    return result;
  }
}

class _TreeGroupCard extends StatelessWidget {
  const _TreeGroupCard({
    required this.group,
    required this.selectedIds,
    required this.multiSelect,
    required this.collapsed,
    required this.onToggleCollapse,
    required this.onSelect,
  });

  final CategoryTreeGroup group;
  final Set<String> selectedIds;
  final bool multiSelect;
  final bool collapsed;
  final VoidCallback? onToggleCollapse;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final root = group.root;
    final rootSelected = selectedIds.contains(root.category.id);

    return LedgerCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TreeRowTile(
            node: root,
            isRoot: true,
            selected: rootSelected,
            multiSelect: multiSelect,
            childCount: group.descendants.length,
            collapsed: collapsed,
            onToggleCollapse: onToggleCollapse,
            onTap: () => onSelect(root.category.id),
          ),
          if (!collapsed)
            for (final child in group.descendants) ...[
              Divider(height: 1, thickness: 1, color: colors.outline),
              _TreeRowTile(
                node: child,
                isRoot: false,
                selected: selectedIds.contains(child.category.id),
                multiSelect: multiSelect,
                onTap: () => onSelect(child.category.id),
              ),
            ],
        ],
      ),
    );
  }
}

class _TreeRowTile extends StatelessWidget {
  const _TreeRowTile({
    required this.node,
    required this.isRoot,
    required this.selected,
    required this.multiSelect,
    required this.onTap,
    this.childCount = 0,
    this.collapsed = false,
    this.onToggleCollapse,
  });

  final CategoryTreeNode node;
  final bool isRoot;
  final bool selected;
  final bool multiSelect;
  final VoidCallback onTap;
  final int childCount;
  final bool collapsed;
  final VoidCallback? onToggleCollapse;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final leftIndent = isRoot ? 0.0 : (node.depth - 1) * 14.0;

    return Material(
      color: selected
          ? colors.primaryContainer.withValues(alpha: 0.45)
          : colors.surfaceElevated,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.md + leftIndent,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.md,
          ),
          child: Row(
            children: [
              if (isRoot)
                Icon(
                  Icons.folder_outlined,
                  size: 18,
                  color: selected ? colors.primary : colors.onSurfaceMuted,
                )
              else
                Icon(
                  Icons.subdirectory_arrow_right,
                  size: 16,
                  color: selected ? colors.primary : colors.outlineStrong,
                ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      node.category.name,
                      style: (isRoot
                              ? AppTypography.titleMd(
                                  color: selected
                                      ? colors.primary
                                      : colors.onSurface,
                                )
                              : AppTypography.bodyMd(
                                  color: selected
                                      ? colors.primary
                                      : colors.onSurface,
                                  fontWeight: selected
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                )),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (!isRoot && node.parentPath.isNotEmpty)
                      Text(
                        node.parentPath,
                        style: AppTypography.labelSm(
                          color: colors.onSurfaceMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              if (isRoot && childCount > 0) ...[
                const SizedBox(width: AppSpacing.xs),
                LedgerBadge(
                  label: '$childCount',
                  variant: LedgerBadgeVariant.neutral,
                  tabular: true,
                ),
                if (onToggleCollapse != null)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    onPressed: onToggleCollapse,
                    icon: Icon(
                      collapsed ? Icons.expand_more : Icons.expand_less,
                      size: 18,
                      color: colors.onSurfaceMuted,
                    ),
                  ),
              ],
              const SizedBox(width: AppSpacing.xs),
              Icon(
                multiSelect
                    ? (selected
                        ? Icons.check_box
                        : Icons.check_box_outline_blank)
                    : (selected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked),
                size: 18,
                color: selected ? colors.primary : colors.outlineStrong,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
