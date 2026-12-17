import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/category_icons.dart';
import 'package:moneymanager_mobile/core/utils/currency_input_formatter.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';

Future<void> showCreateCategoryDialog(
  BuildContext context,
  WidgetRef ref, {
  Category? parentCategory,
  CategoryType? defaultType,
}) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _CreateCategoryDialog(
      parentCategory: parentCategory,
      defaultType: defaultType,
      hostContext: context,
    ),
  );
}

class _CreateCategoryDialog extends ConsumerStatefulWidget {
  const _CreateCategoryDialog({
    required this.parentCategory,
    required this.defaultType,
    required this.hostContext,
  });

  final Category? parentCategory;
  final CategoryType? defaultType;
  final BuildContext hostContext;

  @override
  ConsumerState<_CreateCategoryDialog> createState() =>
      _CreateCategoryDialogState();
}

class _CreateCategoryDialogState extends ConsumerState<_CreateCategoryDialog> {
  final _nameController = TextEditingController();
  final _budgetController = TextEditingController();
  late CategoryType _resolvedType;
  String? _selectedIcon;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final workspace = ref.read(activeWorkspaceProvider);
    _resolvedType = widget.parentCategory?.categoryType ??
        widget.defaultType ??
        (workspace == AppWorkspace.investments
            ? CategoryType.investment
            : CategoryType.expense);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final parent = widget.parentCategory;
    final title = parent != null
        ? 'New Subcategory in ${parent.name}'
        : (_resolvedType == CategoryType.investment
            ? 'New Investment Category'
            : 'New Daily Category');

    return AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Category Name'),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            CategoryIconSelector(
              selectedKey: _selectedIcon ?? defaultCategoryIconKey,
              prioritizeInvestment: _resolvedType == CategoryType.investment,
              onSelected: (key) => setState(() => _selectedIcon = key),
            ),
            if (_resolvedType == CategoryType.expense && parent == null) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _budgetController,
                inputFormatters: <TextInputFormatter>[
                  CurrencyAmountInputFormatter(currencyCode: baseCurrency),
                ],
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Monthly Budget Cap ($baseCurrency, optional)',
                ),
              ),
            ] else if (_resolvedType == CategoryType.expense &&
                parent != null) ...[
              const SizedBox(height: 12),
              Text(
                'Monthly budget caps apply only to top-level folders.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : () => _submit(baseCurrency),
          child: Text(_saving ? 'Creating...' : 'Create'),
        ),
      ],
    );
  }

  Future<void> _submit(String baseCurrency) async {
    int? capMinor;
    final rawCap = _budgetController.text.trim();
    if (_resolvedType == CategoryType.expense &&
        widget.parentCategory == null &&
        rawCap.isNotEmpty) {
      final parsed = MoneyFormatter.parseDecimalInput(
        rawCap,
        currencyCode: baseCurrency,
      );
      if (parsed == null || parsed < Decimal.zero) {
        if (widget.hostContext.mounted) {
          ScaffoldMessenger.of(widget.hostContext).showSnackBar(
            const SnackBar(
              content: Text('Enter a valid non-negative budget cap.'),
            ),
          );
        }
        return;
      }
      capMinor = DecimalMath.decimalToMinorUnits(parsed, baseCurrency);
    }

    setState(() => _saving = true);
    try {
      final res = await ref.read(categoryRepositoryProvider).createCategory(
            parentId: widget.parentCategory?.id,
            name: _nameController.text,
            rootCategoryType:
                widget.parentCategory == null ? _resolvedType : null,
            icon: _selectedIcon,
            monthlyBudgetCapMinor: capMinor,
            budgetCapCurrency: baseCurrency,
          );
      if (!mounted) return;
      res.fold(
        onSuccess: (_) => Navigator.pop(context),
        onFailure: (f) {
          if (widget.hostContext.mounted) {
            ScaffoldMessenger.of(widget.hostContext).showSnackBar(
              SnackBar(content: Text(f.message)),
            );
          }
        },
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
