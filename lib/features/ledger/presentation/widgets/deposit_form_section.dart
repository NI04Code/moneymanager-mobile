import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/split_template.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';

class DepositFormSection extends ConsumerStatefulWidget {
  const DepositFormSection({
    super.key,
    required this.accounts,
    required this.categories,
    required this.templates,
    required this.onSubmitted,
    required this.onError,
  });

  final List<Account> accounts;
  final List<Category> categories;
  final List<SplitTemplate> templates;
  final VoidCallback onSubmitted;
  final ValueChanged<String> onError;

  @override
  ConsumerState<DepositFormSection> createState() => _DepositFormSectionState();
}

class _DepositFormSectionState extends ConsumerState<DepositFormSection> {
  String? _accountId;
  String? _templateId;
  final _totalCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final List<({String? categoryId, TextEditingController amountCtrl})> _splits =
      [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _accountId = widget.accounts.isNotEmpty ? widget.accounts.first.id : null;
    _splits.add((
      categoryId:
          widget.categories.isNotEmpty ? widget.categories.first.id : null,
      amountCtrl: TextEditingController(),
    ),);
  }

  @override
  void dispose() {
    _totalCtrl.dispose();
    _descCtrl.dispose();
    for (final s in _splits) {
      s.amountCtrl.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountDropdownField(
          label: 'Destination Account',
          value: _accountId,
          accounts: widget.accounts,
          onChanged: (v) => setState(() => _accountId = v),
        ),
        const SizedBox(height: 10),
        if (widget.templates.isNotEmpty) ...[
          DropdownButtonFormField<String?>(
            initialValue: _templateId,
            decoration: const InputDecoration(
              labelText: 'Payday Split Template (Optional)',
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Manual Category Splits'),
              ),
              ...widget.templates.map(
                (t) => DropdownMenuItem<String?>(value: t.id, child: Text(t.name)),
              ),
            ],
            onChanged: (v) => setState(() => _templateId = v),
          ),
          const SizedBox(height: 10),
        ],
        if (_templateId != null)
          DecimalInputField(
            controller: _totalCtrl,
            label: 'Total Deposit Amount',
          )
        else ...[
          ..._splits.asMap().entries.map((entry) {
            final idx = entry.key;
            final row = entry.value;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: CategoryDropdownField(
                      label: 'Category',
                      value: row.categoryId,
                      categories: widget.categories,
                      onChanged: (v) => setState(() {
                        _splits[idx] =
                            (categoryId: v, amountCtrl: row.amountCtrl);
                      }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: DecimalInputField(
                      controller: row.amountCtrl,
                      label: 'Amount',
                    ),
                  ),
                  if (_splits.length > 1)
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(
                        () => _splits.removeAt(idx).amountCtrl.dispose(),
                      ),
                    ),
                ],
              ),
            );
          }),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('Add Split Line'),
              onPressed: () => setState(() {
                _splits.add((
                  categoryId: widget.categories.isNotEmpty
                      ? widget.categories.first.id
                      : null,
                  amountCtrl: TextEditingController(),
                ),);
              }),
            ),
          ),
        ],
        const SizedBox(height: 10),
        TextField(
          controller: _descCtrl,
          decoration: const InputDecoration(labelText: 'Description'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: const Text('Record Deposit'),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    final accountId = _accountId;
    if (accountId == null) {
      widget.onError('Please select an account.');
      return;
    }
    final account = widget.accounts.firstWhere((a) => a.id == accountId);
    setState(() => _busy = true);
    try {
      final useCase = ref.read(recordDepositUseCaseProvider);
      final now = DateTime.now().toUtc();
      if (_templateId != null) {
        final dec = Decimal.tryParse(_totalCtrl.text.trim());
        if (dec == null || dec <= Decimal.zero) {
          widget.onError('Enter a valid positive total amount.');
          return;
        }
        final res = await useCase.executeFromTemplate(
          accountId: accountId,
          totalAmountMinor: DecimalMath.decimalToMinorUnits(
            dec,
            account.currency,
          ),
          templateId: _templateId!,
          occurredAt: now,
          description: _descCtrl.text.trim(),
        );
        res.fold(
          onSuccess: (_) => widget.onSubmitted(),
          onFailure: (f) => widget.onError(f.message),
        );
        return;
      }

      final allocations = <CategorySplitAllocation>[];
      for (final row in _splits) {
        final dec = Decimal.tryParse(row.amountCtrl.text.trim());
        if (row.categoryId == null || dec == null || dec <= Decimal.zero) {
          widget.onError('All split lines need a category and amount > 0.');
          return;
        }
        allocations.add(
          CategorySplitAllocation(
            categoryId: row.categoryId!,
            amountMinor: DecimalMath.decimalToMinorUnits(dec, account.currency),
          ),
        );
      }
      final res = await useCase.execute(
        RecordDepositCommand(
          accountId: accountId,
          splits: allocations,
          occurredAt: now,
          description: _descCtrl.text.trim(),
        ),
      );
      res.fold(
        onSuccess: (_) => widget.onSubmitted(),
        onFailure: (f) => widget.onError(f.message),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
