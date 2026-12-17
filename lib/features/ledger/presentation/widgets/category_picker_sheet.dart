import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/widgets/hierarchical_picker_sheet.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';

/// Searchable hierarchical bottom sheet for choosing any parent category or
/// nested subcategory while keeping same-named branches distinct.
class CategoryPickerSheet {
  const CategoryPickerSheet._();

  static List<HierarchicalPickerItem> _toItems(List<Category> categories) {
    return categories
        .map(
          (c) => HierarchicalPickerItem(
            id: c.id,
            name: c.name,
            parentId: c.parentId,
            sortOrder: c.sortOrder,
            iconKey: c.icon,
          ),
        )
        .toList(growable: false);
  }

  static Future<String?> show(
    BuildContext context, {
    required String title,
    required List<Category> categories,
    String? selectedCategoryId,
  }) async {
    final res = await HierarchicalPickerSheet.showSingle(
      context,
      title: title,
      items: _toItems(categories),
      selectedId: selectedCategoryId,
    );
    return res?.id;
  }

  static Future<Set<String>?> showMulti(
    BuildContext context, {
    required String title,
    required List<Category> categories,
    Set<String> selectedCategoryIds = const {},
  }) {
    return HierarchicalPickerSheet.showMulti(
      context,
      title: title,
      items: _toItems(categories),
      selectedIds: selectedCategoryIds,
    );
  }
}
