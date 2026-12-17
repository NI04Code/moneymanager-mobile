import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/hierarchical_picker_sheet.dart';

/// Shared form selector field that displays the chosen hierarchy node with its
/// parent breadcrumb (`Parent › Child`) and opens [HierarchicalPickerSheet].
class HierarchicalPickerField extends StatelessWidget {
  const HierarchicalPickerField({
    super.key,
    required this.label,
    required this.selectedId,
    required this.items,
    required this.onSelected,
    this.emptyPlaceholder = 'Select category',
    this.sheetSubtitle,
    this.allowNullSelection = false,
    this.nullOptionLabel = 'Top-Level Root',
    this.nullOptionSubtitle = 'Keep at top level with no parent folder',
  });

  final String label;
  final String? selectedId;
  final List<HierarchicalPickerItem> items;
  final ValueChanged<String?> onSelected;
  final String emptyPlaceholder;
  final String? sheetSubtitle;
  final bool allowNullSelection;
  final String nullOptionLabel;
  final String nullOptionSubtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final selectedNode = _findSelectedNode();
    final hasParent =
        selectedNode != null && selectedNode.ancestorNames.isNotEmpty;
    final enabled = items.isNotEmpty || allowNullSelection;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.regular),
      onTap: !enabled
          ? null
          : () async {
              final result = await HierarchicalPickerSheet.showSingle(
                context,
                title: label,
                subtitle: sheetSubtitle,
                items: items,
                selectedId: selectedId,
                allowNullSelection: allowNullSelection,
                nullOptionLabel: nullOptionLabel,
                nullOptionSubtitle: nullOptionSubtitle,
              );
              if (result != null && result.picked) {
                onSelected(result.id);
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
        child: selectedNode != null
            ? Row(
                children: [
                  Icon(
                    resolvePickerItemIcon(
                      selectedNode.item,
                      isChild: hasParent,
                    ),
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
                                  text: selectedNode.item.name,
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
                            selectedNode.item.name,
                            style: AppTypography.bodyMd(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                ],
              )
            : allowNullSelection
                ? Row(
                    children: [
                      Icon(
                        Icons.account_tree_outlined,
                        size: 16,
                        color: colors.primary,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          nullOptionLabel,
                          style: AppTypography.bodyMd(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  )
                : Text(
                    emptyPlaceholder,
                    style: AppTypography.bodyMd(color: colors.onSurfaceMuted),
                    overflow: TextOverflow.ellipsis,
                  ),
      ),
    );
  }

  PickerTreeNode? _findSelectedNode() {
    if (selectedId == null) return null;
    for (final group in groupPickerItems(items)) {
      if (group.root.item.id == selectedId) return group.root;
      for (final d in group.descendants) {
        if (d.item.id == selectedId) return d;
      }
    }
    return null;
  }
}
