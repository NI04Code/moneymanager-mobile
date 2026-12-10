import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';

/// A flattened node in a category hierarchy with its precomputed ancestor path
/// and relative visual [depth].
final class CategoryTreeNode {
  const CategoryTreeNode({
    required this.category,
    required this.depth,
    required this.ancestors,
    required this.hasChildren,
  });

  final Category category;
  final int depth;
  final List<Category> ancestors;
  final bool hasChildren;

  String get parentPath => ancestors.map((c) => c.name).join(' › ');

  String get fullPath =>
      ancestors.isEmpty ? category.name : '$parentPath › ${category.name}';
}

/// Top-level visual folder and all of its DFS-ordered descendants.
final class CategoryTreeGroup {
  const CategoryTreeGroup({
    required this.root,
    required this.descendants,
  });

  final CategoryTreeNode root;
  final List<CategoryTreeNode> descendants;
}

int _compareSiblings(Category a, Category b) {
  final byOrder = a.sortOrder.compareTo(b.sortOrder);
  if (byOrder != 0) return byOrder;
  return a.name.toLowerCase().compareTo(b.name.toLowerCase());
}

/// Groups [categories] into DFS pre-order trees so every subcategory sits
/// directly beneath its parent folder regardless of DB query ordering.
List<CategoryTreeGroup> groupCategoryTrees(List<Category> categories) {
  if (categories.isEmpty) return const [];

  final byId = <String, Category>{for (final c in categories) c.id: c};
  final childrenByParent = <String?, List<Category>>{};

  for (final cat in categories) {
    final parentKey =
        (cat.parentId != null && byId.containsKey(cat.parentId))
            ? cat.parentId
            : null;
    childrenByParent.putIfAbsent(parentKey, () => []).add(cat);
  }

  for (final list in childrenByParent.values) {
    list.sort(_compareSiblings);
  }

  final roots = childrenByParent[null] ?? const <Category>[];
  final visited = <String>{};
  final groups = <CategoryTreeGroup>[];

  void collectDescendants(
    Category parent,
    int depth,
    List<Category> ancestors,
    List<CategoryTreeNode> sink,
  ) {
    final children = childrenByParent[parent.id] ?? const <Category>[];
    for (final child in children) {
      if (!visited.add(child.id)) continue;
      final grandChildren = childrenByParent[child.id] ?? const <Category>[];
      final nextAncestors = [...ancestors, parent];
      sink.add(
        CategoryTreeNode(
          category: child,
          depth: depth,
          ancestors: nextAncestors,
          hasChildren: grandChildren.isNotEmpty,
        ),
      );
      collectDescendants(child, depth + 1, nextAncestors, sink);
    }
  }

  for (final root in roots) {
    if (!visited.add(root.id)) continue;
    final children = childrenByParent[root.id] ?? const <Category>[];
    final descendants = <CategoryTreeNode>[];
    collectDescendants(root, 1, const [], descendants);
    groups.add(
      CategoryTreeGroup(
        root: CategoryTreeNode(
          category: root,
          depth: 0,
          ancestors: const [],
          hasChildren: children.isNotEmpty,
        ),
        descendants: descendants,
      ),
    );
  }

  return groups;
}

/// Flattens [categories] in DFS hierarchy order.
List<CategoryTreeNode> flattenCategoryTree(List<Category> categories) {
  final groups = groupCategoryTrees(categories);
  return [
    for (final g in groups) ...[
      g.root,
      ...g.descendants,
    ],
  ];
}

/// Maps each category ID in [categories] to its full breadcrumb path
/// (`Parent › Child` by default, or custom [separator] such as ` / `)
/// so duplicate leaf names stay distinguishable.
Map<String, String> buildCategoryPathLabels(
  List<Category> categories, {
  String separator = ' › ',
}) {
  final nodes = flattenCategoryTree(categories);
  return {
    for (final n in nodes)
      n.category.id: n.ancestors.isEmpty
          ? n.category.name
          : '${n.ancestors.map((c) => c.name).join(separator)}$separator${n.category.name}',
  };
}

/// Formats [categoryId] with `/` separators and collapses deep middle folders
/// into `root/.../parent/category` when the chain exceeds 3 segments.
String formatCompactCategoryBreadcrumb(
  String categoryId,
  Map<String, Category> byId,
) {
  final chain = <Category>[];
  final visited = <String>{};
  var cursor = byId[categoryId];
  while (cursor != null && visited.add(cursor.id)) {
    chain.add(cursor);
    cursor = cursor.parentId == null ? null : byId[cursor.parentId!];
  }
  if (chain.isEmpty) return categoryId;
  final ordered = chain.reversed.toList(growable: false);
  if (ordered.length <= 3) {
    return ordered.map((c) => c.name).join('/');
  }
  return '${ordered.first.name}/.../${ordered[ordered.length - 2].name}/${ordered.last.name}';
}

/// Expands [selectedIds] to include each selected category and all of its
/// recursive descendants from [categories].
Set<String> expandCategorySubtrees(
  Set<String> selectedIds,
  List<Category> categories,
) {
  if (selectedIds.isEmpty) return const {};
  final childrenByParent = <String, List<String>>{};
  for (final cat in categories) {
    final parentId = cat.parentId;
    if (parentId != null) {
      childrenByParent.putIfAbsent(parentId, () => []).add(cat.id);
    }
  }
  final expanded = <String>{};
  final queue = [...selectedIds];
  while (queue.isNotEmpty) {
    final id = queue.removeLast();
    if (!expanded.add(id)) continue;
    final children = childrenByParent[id];
    if (children != null) {
      queue.addAll(children);
    }
  }
  return expanded;
}
