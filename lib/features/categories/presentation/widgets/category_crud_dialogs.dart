import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_deletion.dart';

Future<void> showEditCategoryDialog(
  BuildContext context,
  WidgetRef ref, {
  required Category category,
  required List<Category> allCategories,
  required String baseCurrency,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _EditCategoryDialog(
      category: category,
      allCategories: allCategories,
      baseCurrency: baseCurrency,
    ),
  );
}

class _EditCategoryDialog extends ConsumerStatefulWidget {
  const _EditCategoryDialog({
    required this.category,
    required this.allCategories,
    required this.baseCurrency,
  });

  final Category category;
  final List<Category> allCategories;
  final String baseCurrency;

  @override
  ConsumerState<_EditCategoryDialog> createState() =>
      _EditCategoryDialogState();
}

class _EditCategoryDialogState extends ConsumerState<_EditCategoryDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _capCtrl;
  String? _parentId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.category.name);
    final capMinor = widget.category.monthlyBudgetCapMinor;
    _capCtrl = TextEditingController(
      text: capMinor == null
          ? ''
          : DecimalMath.minorUnitsToDecimal(capMinor, widget.baseCurrency)
              .toString(),
    );
    _parentId = widget.category.parentId;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _capCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parentCandidates = widget.allCategories
        .where(
          (c) =>
              c.id != widget.category.id &&
              c.categoryType == widget.category.categoryType,
        )
        .toList(growable: false);

    return AlertDialog(
      title: const Text('Edit Category'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Category Name'),
              autofocus: true,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String?>(
              initialValue: parentCandidates.any((c) => c.id == _parentId)
                  ? _parentId
                  : null,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Parent Folder'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Top-Level Root'),
                ),
                ...parentCandidates.map(
                  (c) => DropdownMenuItem<String?>(
                    value: c.id,
                    child: Text(
                      '${'  ' * c.depth}${c.name}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (v) => setState(() => _parentId = v),
            ),
            if (widget.category.categoryType == CategoryType.expense) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _capCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Soft Monthly Cap (${widget.baseCurrency})',
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('Save'),
        ),
      ],
    );
  }

  Future<void> _save() async {
    int? capMinor;
    var clearCap = false;
    if (widget.category.categoryType == CategoryType.expense) {
      final raw = _capCtrl.text.trim();
      if (raw.isEmpty) {
        clearCap = true;
      } else {
        final dec = Decimal.tryParse(raw);
        if (dec == null || dec < Decimal.zero) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Enter a valid monthly cap.')),
          );
          return;
        }
        capMinor = DecimalMath.decimalToMinorUnits(dec, widget.baseCurrency);
      }
    }

    setState(() => _busy = true);
    try {
      final res = await ref.read(categoryRepositoryProvider).updateCategory(
            id: widget.category.id,
            name: _nameCtrl.text,
            parentId: _parentId,
            updateParent: true,
            monthlyBudgetCapMinor: capMinor,
            clearMonthlyBudgetCap: clearCap,
          );
      if (!mounted) return;
      res.fold(
        onSuccess: (_) => Navigator.pop(context),
        onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(f.message)),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

/// Inspects dependencies and prompts safe reassignment before deleting.
/// Returns `true` if category was deleted.
Future<bool> showSafeDeleteCategoryDialog(
  BuildContext context,
  WidgetRef ref, {
  required Category category,
}) async {
  final impactRes =
      await ref.read(categoryRepositoryProvider).getDeletionImpact(category.id);
  if (!context.mounted) return false;

  final impact = impactRes.valueOrNull;
  if (impact == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          impactRes.failureOrNull?.message ?? 'Failed to inspect category.',
        ),
      ),
    );
    return false;
  }

  if (!impact.requiresSafeHandling) {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Delete "${category.name}"?'),
        content: const Text('This folder has no transactions or subcategories.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return false;
    final res = await ref
        .read(categoryRepositoryProvider)
        .safeDeleteCategory(categoryId: category.id);
    if (!context.mounted) return false;
    return res.fold(
      onSuccess: (_) => true,
      onFailure: (f) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(f.message)),
        );
        return false;
      },
    );
  }

  final chosenTarget = await showDialog<SafeDeleteTarget>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      title: Text('Safe Delete "${category.name}"'),
      content: Text(
        'This category has ${impact.directChildCount} subcategories, '
        '${impact.directLedgerEntryCount} ledger entries, and '
        '${impact.directPositionCount} holdings.\n\n'
        'Choose how to preserve records atomically before deleting:',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogCtx),
          child: const Text('Cancel'),
        ),
        if (impact.canMoveToUncategorized)
          OutlinedButton(
            onPressed: () =>
                Navigator.pop(dialogCtx, SafeDeleteTarget.toUncategorized),
            child: const Text('Move to Uncategorized & Delete'),
          ),
        if (impact.canMoveToParent)
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogCtx, SafeDeleteTarget.toParent),
            child: const Text('Move to Parent & Delete'),
          ),
      ],
    ),
  );
  if (chosenTarget == null || !context.mounted) return false;

  final res = await ref.read(categoryRepositoryProvider).safeDeleteCategory(
        categoryId: category.id,
        target: chosenTarget,
      );
  if (!context.mounted) return false;
  return res.fold(
    onSuccess: (_) => true,
    onFailure: (f) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message)),
      );
      return false;
    },
  );
}
