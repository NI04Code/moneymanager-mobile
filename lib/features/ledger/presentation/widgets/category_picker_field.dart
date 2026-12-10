import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/utils/category_tree_builder.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/category_picker_sheet.dart';

/// Form selector field styled with the Minimalist Ledger design system that
/// displays the selected category with its full parent breadcrumb (`Food › Grab`)
/// and opens [CategoryPickerSheet] on tap.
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
    final colors = context.appColors;
    final nodes = flattenCategoryTree(categories);
    final selectedNode = nodes.cast<CategoryTreeNode?>().firstWhere(
          (n) => n?.category.id == selectedCategoryId,
          orElse: () => null,
        );
    final hasParent =
        selectedNode != null && selectedNode.ancestors.isNotEmpty;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.regular),
      onTap: categories.isEmpty
          ? null
          : () async {
              final picked = await CategoryPickerSheet.show(
                context,
                title: label,
                categories: categories,
                selectedCategoryId: selectedCategoryId,
              );
              if (picked != null) {
                onSelected(picked);
              }
            },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: Icon(
            Icons.unfold_more,
            size: 18,
            color: colors.onSurfaceMuted,
          ),
        ),
        child: selectedNode == null
            ? Text(
                'Select category',
                style: AppTypography.bodyMd(color: colors.onSurfaceMuted),
                overflow: TextOverflow.ellipsis,
              )
            : Row(
                children: [
                  Icon(
                    hasParent
                        ? Icons.subdirectory_arrow_right
                        : Icons.folder_outlined,
                    size: 16,
                    color: colors.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: hasParent
                        ? Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: '${selectedNode.parentPath} › ',
                                  style: AppTypography.bodySm(
                                    color: colors.onSurfaceMuted,
                                  ),
                                ),
                                TextSpan(
                                  text: selectedNode.category.name,
                                  style: AppTypography.bodyMd(
                                    color: colors.onSurface,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          )
                        : Text(
                            selectedNode.category.name,
                            style: AppTypography.bodyMd(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                ],
              ),
      ),
    );
  }
}
