enum CategoryType {
  expense('expense'),
  savings('savings'),
  investment('investment');

  const CategoryType(this.dbValue);
  final String dbValue;

  static CategoryType fromDb(String value) {
    return CategoryType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => throw ArgumentError('Unknown CategoryType: $value'),
    );
  }
}

/// Pure-Dart domain entity representing a purpose node ("what money is for")
/// in an infinite nested tree.
class Category {
  const Category({
    required this.id,
    this.parentId,
    required this.name,
    required this.categoryType,
    this.depth = 0,
    this.icon,
    this.colorHex,
    this.isArchived = false,
    this.sortOrder = 0,
    this.monthlyBudgetCapMinor,
    this.budgetCapCurrency = 'IDR',
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String? parentId;
  final String name;
  final CategoryType categoryType;
  final int depth;
  final String? icon;
  final String? colorHex;
  final bool isArchived;
  final int sortOrder;
  final int? monthlyBudgetCapMinor;
  final String budgetCapCurrency;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isRoot => parentId == null;
}
