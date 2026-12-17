import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/category_icons.dart';
import 'package:moneymanager_mobile/core/theme/widgets/hierarchical_picker_field.dart';
import 'package:moneymanager_mobile/core/theme/widgets/hierarchical_picker_sheet.dart';
import 'package:moneymanager_mobile/core/utils/currency_input_formatter.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category_deletion.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';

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
  late String _capEditCurrency;
  late String _selectedIcon;
  String? _parentId;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.category.name);
    final capMinor = widget.category.monthlyBudgetCapMinor;
    final capCurrency = widget.category.budgetCapCurrency;
    var displayCapMinor = capMinor;
    _capEditCurrency = widget.baseCurrency;

    if (capMinor != null &&
        capCurrency.toUpperCase() != widget.baseCurrency.toUpperCase()) {
      final conv = ref.read(fxRateTableProvider).convertMinor(
            amountMinor: capMinor,
            fromCurrency: capCurrency,
            toCurrency: widget.baseCurrency,
          );
      if (conv.missingRate) {
        _capEditCurrency = capCurrency;
      } else {
        displayCapMinor = conv.amountMinor;
      }
    }

    _capCtrl = TextEditingController(
      text: displayCapMinor == null
          ? ''
          : MoneyFormatter.formatEditableMinorUnits(
              displayCapMinor,
              _capEditCurrency,
            ),
    );
    _selectedIcon = (widget.category.icon?.trim().isNotEmpty ?? false)
        ? widget.category.icon!.trim()
        : defaultCategoryIconKey;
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
    final excludedIds = _collectExcludedParentIds(
      widget.category.id,
      widget.allCategories,
    );
    final parentCandidates = widget.allCategories
        .where(
          (c) =>
              !excludedIds.contains(c.id) &&
              c.categoryType == widget.category.categoryType,
        )
        .toList(growable: false);
    final effectiveParentId = parentCandidates.any((c) => c.id == _parentId)
        ? _parentId
        : null;

    return AlertDialog(
      title: const Text('Edit Category'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Category Name'),
              autofocus: true,
            ),
            const SizedBox(height: AppSpacing.md),
            CategoryIconSelector(
              selectedKey: _selectedIcon,
              prioritizeInvestment:
                  widget.category.categoryType == CategoryType.investment,
              onSelected: (key) => setState(() => _selectedIcon = key),
            ),
            const SizedBox(height: AppSpacing.md),
            HierarchicalPickerField(
              label: 'Parent Folder',
              selectedId: effectiveParentId,
              allowNullSelection: true,
              nullOptionLabel: 'Top-Level Root',
              nullOptionSubtitle: 'Keep at top level with no parent folder',
              sheetSubtitle:
                  'Choose a parent folder or keep at Top-Level Root',
              items: parentCandidates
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
              onSelected: (v) => setState(() => _parentId = v),
            ),
            if (widget.category.categoryType == CategoryType.expense &&
                _parentId == null) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _capCtrl,
                inputFormatters: <TextInputFormatter>[
                  CurrencyAmountInputFormatter(currencyCode: _capEditCurrency),
                ],
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Soft Monthly Cap ($_capEditCurrency)',
                ),
              ),
            ] else if (widget.category.categoryType == CategoryType.expense &&
                _parentId != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                widget.category.isRoot &&
                        widget.category.monthlyBudgetCapMinor != null
                    ? 'Moving this folder under a parent will clear its monthly budget cap.'
                    : 'Monthly budget caps apply only to top-level folders.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: widget.category.isRoot &&
                              widget.category.monthlyBudgetCapMinor != null
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.onSurfaceVariant,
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
      if (_parentId != null) {
        clearCap = true;
      } else {
        final raw = _capCtrl.text.trim();
        if (raw.isEmpty) {
          clearCap = true;
        } else {
          final dec = MoneyFormatter.parseDecimalInput(
            raw,
            currencyCode: _capEditCurrency,
          );
          if (dec == null || dec < Decimal.zero) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Enter a valid monthly cap.')),
            );
            return;
          }
          capMinor = DecimalMath.decimalToMinorUnits(dec, _capEditCurrency);
        }
      }
    }

    final initialIcon = (widget.category.icon?.trim().isNotEmpty ?? false)
        ? widget.category.icon!.trim()
        : defaultCategoryIconKey;
    final iconToPersist = _selectedIcon != initialIcon ? _selectedIcon : null;

    setState(() => _busy = true);
    try {
      final res = await ref.read(categoryRepositoryProvider).updateCategory(
            id: widget.category.id,
            name: _nameCtrl.text,
            parentId: _parentId,
            updateParent: true,
            icon: iconToPersist,
            monthlyBudgetCapMinor: capMinor,
            budgetCapCurrency: clearCap ? null : _capEditCurrency,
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

  /// Excludes the category itself and its descendants to prevent cycles.
  Set<String> _collectExcludedParentIds(
    String categoryId,
    List<Category> allCategories,
  ) {
    final childrenByParent = <String, List<String>>{};
    for (final c in allCategories) {
      final pId = c.parentId;
      if (pId != null) {
        childrenByParent.putIfAbsent(pId, () => []).add(c.id);
      }
    }
    final excluded = <String>{categoryId};
    final queue = <String>[categoryId];
    while (queue.isNotEmpty) {
      final current = queue.removeLast();
      for (final childId in childrenByParent[current] ?? const <String>[]) {
        if (excluded.add(childId)) {
          queue.add(childId);
        }
      }
    }
    return excluded;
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
