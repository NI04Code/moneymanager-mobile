class SplitTemplateItem {
  const SplitTemplateItem({
    required this.id,
    required this.templateId,
    required this.categoryId,
    required this.allocationBps,
    this.sortOrder = 0,
  });

  final String id;
  final String templateId;
  final String categoryId;

  /// Basis points (`10000` = `100.00%`).
  final int allocationBps;
  final int sortOrder;
}

class SplitTemplate {
  const SplitTemplate({
    required this.id,
    required this.name,
    this.defaultAccountId,
    this.isActive = true,
    required this.items,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? defaultAccountId;
  final bool isActive;
  final List<SplitTemplateItem> items;
  final DateTime createdAt;
  final DateTime updatedAt;
}
