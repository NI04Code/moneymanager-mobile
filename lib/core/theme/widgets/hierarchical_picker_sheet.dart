import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/category_icons.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';

/// Pure UI item displayed inside [HierarchicalPickerSheet] and
/// [HierarchicalPickerField].
class HierarchicalPickerItem {
  const HierarchicalPickerItem({
    required this.id,
    required this.name,
    this.parentId,
    this.sortOrder = 0,
    this.iconKey,
  });

  final String id;
  final String name;
  final String? parentId;
  final int sortOrder;
  final String? iconKey;
}

/// Resolves a picker row's icon: roots always use their flat category icon,
/// while child nodes keep a branch arrow unless given a non-default icon.
IconData resolvePickerItemIcon(
  HierarchicalPickerItem item, {
  required bool isChild,
}) {
  final rawKey = item.iconKey?.trim();
  final hasCustom =
      rawKey != null && rawKey.isNotEmpty && rawKey != defaultCategoryIconKey;
  if (!isChild) {
    return resolveCategoryIcon(rawKey);
  }
  return hasCustom
      ? resolveCategoryIcon(rawKey)
      : Icons.subdirectory_arrow_right;
}

class PickerTreeNode {
  const PickerTreeNode({
    required this.item,
    required this.depth,
    required this.ancestorNames,
  });

  final HierarchicalPickerItem item;
  final int depth;
  final List<String> ancestorNames;

  String get parentPath => ancestorNames.join(' › ');
  String get fullPath =>
      ancestorNames.isEmpty ? item.name : '$parentPath › ${item.name}';
}

class PickerTreeGroup {
  const PickerTreeGroup({
    required this.root,
    required this.descendants,
  });

  final PickerTreeNode root;
  final List<PickerTreeNode> descendants;
}

/// Groups [items] in DFS pre-order so branches render directly beneath parents.
List<PickerTreeGroup> groupPickerItems(List<HierarchicalPickerItem> items) {
  if (items.isEmpty) return const [];
  final byId = {for (final item in items) item.id: item};
  final byParent = <String?, List<HierarchicalPickerItem>>{};
  for (final item in items) {
    final pKey =
        (item.parentId != null && byId.containsKey(item.parentId))
            ? item.parentId
            : null;
    byParent.putIfAbsent(pKey, () => []).add(item);
  }
  int compare(HierarchicalPickerItem a, HierarchicalPickerItem b) {
    final c = a.sortOrder.compareTo(b.sortOrder);
    return c != 0 ? c : a.name.toLowerCase().compareTo(b.name.toLowerCase());
  }

  for (final list in byParent.values) {
    list.sort(compare);
  }

  final visited = <String>{};
  final groups = <PickerTreeGroup>[];

  void walk(
    HierarchicalPickerItem parent,
    int depth,
    List<String> ancestors,
    List<PickerTreeNode> sink,
  ) {
    for (final child
        in byParent[parent.id] ?? const <HierarchicalPickerItem>[]) {
      if (!visited.add(child.id)) continue;
      final nextAncestors = [...ancestors, parent.name];
      sink.add(
        PickerTreeNode(item: child, depth: depth, ancestorNames: nextAncestors),
      );
      walk(child, depth + 1, nextAncestors, sink);
    }
  }

  for (final root in byParent[null] ?? const <HierarchicalPickerItem>[]) {
    if (!visited.add(root.id)) continue;
    final descendants = <PickerTreeNode>[];
    walk(root, 1, const [], descendants);
    groups.add(
      PickerTreeGroup(
        root: PickerTreeNode(item: root, depth: 0, ancestorNames: const []),
        descendants: descendants,
      ),
    );
  }
  return groups;
}

/// Searchable hierarchical bottom sheet using Minimalist Ledger cards.
class HierarchicalPickerSheet extends StatefulWidget {
  const HierarchicalPickerSheet({
    super.key,
    required this.title,
    required this.items,
    this.subtitle,
    this.selectedId,
    this.allowNullSelection = false,
    this.nullOptionLabel = 'Top-Level Root',
    this.nullOptionSubtitle = 'Keep at top level with no parent folder',
    this.multiSelect = false,
    this.initialSelectedIds = const {},
  });

  final String title;
  final String? subtitle;
  final List<HierarchicalPickerItem> items;
  final String? selectedId;
  final bool allowNullSelection;
  final String nullOptionLabel;
  final String nullOptionSubtitle;
  final bool multiSelect;
  final Set<String> initialSelectedIds;

  /// Shows single-select sheet. Returns `({bool picked, String? id})` so
  /// callers distinguish dismissing (`null`) from choosing [nullOptionLabel]
  /// (`(picked: true, id: null)`).
  static Future<({bool picked, String? id})?> showSingle(
    BuildContext context, {
    required String title,
    String? subtitle,
    required List<HierarchicalPickerItem> items,
    String? selectedId,
    bool allowNullSelection = false,
    String nullOptionLabel = 'Top-Level Root',
    String nullOptionSubtitle = 'Keep at top level with no parent folder',
  }) {
    return showModalBottomSheet<({bool picked, String? id})>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => HierarchicalPickerSheet(
        title: title,
        subtitle: subtitle,
        items: items,
        selectedId: selectedId,
        allowNullSelection: allowNullSelection,
        nullOptionLabel: nullOptionLabel,
        nullOptionSubtitle: nullOptionSubtitle,
      ),
    );
  }

  static Future<Set<String>?> showMulti(
    BuildContext context, {
    required String title,
    String? subtitle,
    required List<HierarchicalPickerItem> items,
    Set<String> selectedIds = const {},
  }) {
    return showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => HierarchicalPickerSheet(
        title: title,
        subtitle: subtitle,
        items: items,
        multiSelect: true,
        initialSelectedIds: selectedIds,
      ),
    );
  }

  @override
  State<HierarchicalPickerSheet> createState() =>
      _HierarchicalPickerSheetState();
}

class _HierarchicalPickerSheetState extends State<HierarchicalPickerSheet> {
  final _searchCtrl = TextEditingController();
  final _collapsedRootIds = <String>{};
  late final List<PickerTreeGroup> _allGroups = groupPickerItems(widget.items);
  late final Set<String> _multiSelected = {...widget.initialSelectedIds};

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
    final isSearching = tokens.isNotEmpty;
    final visibleGroups = _filterGroups(tokens);
    final showNullOption = widget.allowNullSelection &&
        (!isSearching ||
            tokens.every(
              widget.nullOptionLabel.toLowerCase().contains,
            ));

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
                          widget.subtitle ??
                              (widget.multiSelect
                                  ? 'Choose one or more categories to filter records'
                                  : 'Choose a parent folder or specific subcategory'),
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
              child: (!showNullOption && visibleGroups.isEmpty)
                  ? Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.xl,
                        AppSpacing.xl,
                        AppSpacing.xl,
                        AppSpacing.xl +
                            (widget.multiSelect ? 0 : navBottomInset),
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
                  : ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        0,
                        AppSpacing.pageMargin,
                        AppSpacing.xl +
                            (widget.multiSelect ? 0 : navBottomInset),
                      ),
                      children: [
                        if (showNullOption) ...[
                          LedgerCard(
                            padding: EdgeInsets.zero,
                            child: _TreeRowTile(
                              node: PickerTreeNode(
                                item: HierarchicalPickerItem(
                                  id: '',
                                  name: widget.nullOptionLabel,
                                ),
                                depth: 0,
                                ancestorNames: const [],
                              ),
                              isRoot: true,
                              selected: widget.selectedId == null,
                              multiSelect: false,
                              subtitleOverride: widget.nullOptionSubtitle,
                              leadingIconOverride: Icons.account_tree_outlined,
                              onTap: () => Navigator.pop(
                                context,
                                (picked: true, id: null),
                              ),
                            ),
                          ),
                          if (visibleGroups.isNotEmpty)
                            const SizedBox(height: AppSpacing.sm),
                        ],
                        for (var idx = 0; idx < visibleGroups.length; idx++) ...[
                          if (idx > 0) const SizedBox(height: AppSpacing.sm),
                          _buildGroupCard(visibleGroups[idx], isSearching),
                        ],
                      ],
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

  Widget _buildGroupCard(PickerTreeGroup group, bool isSearching) {
    final rootId = group.root.item.id;
    final collapsed = !isSearching && _collapsedRootIds.contains(rootId);
    final selectedSet = widget.multiSelect
        ? _multiSelected
        : {if (widget.selectedId != null) widget.selectedId!};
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
          Navigator.pop(context, (picked: true, id: id));
        }
      },
    );
  }

  List<PickerTreeGroup> _filterGroups(List<String> tokens) {
    if (tokens.isEmpty) return _allGroups;
    bool matches(PickerTreeNode node) {
      final haystack = node.fullPath.toLowerCase();
      return tokens.every(haystack.contains);
    }

    final result = <PickerTreeGroup>[];
    for (final group in _allGroups) {
      final rootMatch = matches(group.root);
      final matchingChildren =
          group.descendants.where(matches).toList(growable: false);
      if (rootMatch || matchingChildren.isNotEmpty) {
        result.add(
          PickerTreeGroup(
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

  final PickerTreeGroup group;
  final Set<String> selectedIds;
  final bool multiSelect;
  final bool collapsed;
  final VoidCallback? onToggleCollapse;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final root = group.root;

    return LedgerCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _TreeRowTile(
            node: root,
            isRoot: true,
            selected: selectedIds.contains(root.item.id),
            multiSelect: multiSelect,
            childCount: group.descendants.length,
            collapsed: collapsed,
            onToggleCollapse: onToggleCollapse,
            onTap: () => onSelect(root.item.id),
          ),
          if (!collapsed)
            for (final child in group.descendants) ...[
              Divider(height: 1, thickness: 1, color: colors.outline),
              _TreeRowTile(
                node: child,
                isRoot: false,
                selected: selectedIds.contains(child.item.id),
                multiSelect: multiSelect,
                onTap: () => onSelect(child.item.id),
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
    this.subtitleOverride,
    this.leadingIconOverride,
  });

  final PickerTreeNode node;
  final bool isRoot;
  final bool selected;
  final bool multiSelect;
  final VoidCallback onTap;
  final int childCount;
  final bool collapsed;
  final VoidCallback? onToggleCollapse;
  final String? subtitleOverride;
  final IconData? leadingIconOverride;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final leftIndent = isRoot ? 0.0 : (node.depth - 1) * 14.0;
    final subtitle = subtitleOverride ??
        (!isRoot && node.parentPath.isNotEmpty ? node.parentPath : null);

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
              Icon(
                leadingIconOverride ??
                    resolvePickerItemIcon(node.item, isChild: !isRoot),
                size: isRoot ? 18 : 16,
                color: selected
                    ? colors.primary
                    : (isRoot ? colors.onSurfaceMuted : colors.outlineStrong),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      node.item.name,
                      style: isRoot
                          ? AppTypography.titleMd(
                              color:
                                  selected ? colors.primary : colors.onSurface,
                            )
                          : AppTypography.bodyMd(
                              color:
                                  selected ? colors.primary : colors.onSurface,
                              fontWeight:
                                  selected ? FontWeight.w600 : FontWeight.w500,
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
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
