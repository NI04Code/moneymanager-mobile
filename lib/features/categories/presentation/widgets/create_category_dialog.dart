import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';

Future<void> showCreateCategoryDialog(
  BuildContext context,
  WidgetRef ref, {
  Category? parentCategory,
}) async {
  final nameController = TextEditingController();
  var selectedType = parentCategory?.categoryType ?? CategoryType.expense;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(
          parentCategory == null
              ? 'New Root Category'
              : 'New Subcategory in ${parentCategory.name}',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Category Name'),
              autofocus: true,
            ),
            if (parentCategory == null) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<CategoryType>(
                initialValue: selectedType,
                decoration: const InputDecoration(labelText: 'Type'),
                items: CategoryType.values
                    .map(
                      (t) => DropdownMenuItem(
                        value: t,
                        child: Text(t.dbValue),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (v) {
                  if (v != null) setState(() => selectedType = v);
                },
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final res = await ref
                  .read(categoryRepositoryProvider)
                  .createCategory(
                    parentId: parentCategory?.id,
                    name: nameController.text,
                    rootCategoryType:
                        parentCategory == null ? selectedType : null,
                  );
              if (!dialogContext.mounted) return;
              res.fold(
                onSuccess: (_) => Navigator.pop(dialogContext),
                onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(f.message)),
                ),
              );
            },
            child: const Text('Create'),
          ),
        ],
      ),
    ),
  );
}
