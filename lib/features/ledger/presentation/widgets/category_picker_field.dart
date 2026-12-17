import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/widgets/hierarchical_picker_field.dart';
import 'package:moneymanager_mobile/core/theme/widgets/hierarchical_picker_sheet.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';

/// Form selector field styled with the Minimalist Ledger design system that
/// displays the selected category with its full parent breadcrumb (`Food › Grab`)
/// and opens [HierarchicalPickerSheet] on tap.
class CategoryPickerField extends StatelessWidget {
  const CategoryPickerField({
    super.key,
    required this.label,
    required this.selectedCategoryId,
    required this.categories,
    required this.onSelected,
  });

  final String label;
  final String? selectedCategoryId;
  final List<Category> categories;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return HierarchicalPickerField(
      label: label,
      selectedId: selectedCategoryId,
      items: categories
          .map(
            (c) => HierarchicalPickerItem(
              id: c.id,
              name: c.name,
              parentId: c.parentId,
              sortOrder: c.sortOrder,
              iconKey: c.icon,
            ),
          )
          .toList(growable: false),
      onSelected: (id) {
        if (id != null) onSelected(id);
      },
    );
  }
}
