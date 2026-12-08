/// Impact inspection returned before deleting a non-empty category.
class CategoryDeletionImpact {
  const CategoryDeletionImpact({
    required this.categoryId,
    required this.parentId,
    required this.directChildCount,
    required this.directLedgerEntryCount,
    required this.directPositionCount,
    required this.directTradeRecordCount,
  });

  final String categoryId;
  final String? parentId;
  final int directChildCount;
  final int directLedgerEntryCount;
  final int directPositionCount;
  final int directTradeRecordCount;

  bool get requiresSafeHandling =>
      directChildCount > 0 ||
      directLedgerEntryCount > 0 ||
      directPositionCount > 0 ||
      directTradeRecordCount > 0;

  bool get canMoveToParent => parentId != null;

  bool get canMoveToUncategorized =>
      directPositionCount == 0 && directTradeRecordCount == 0;
}

enum SafeDeleteTarget {
  toParent,
  toUncategorized,
}
