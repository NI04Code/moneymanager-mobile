import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';

class SimpleCashFormSection extends ConsumerStatefulWidget {
  const SimpleCashFormSection({
    super.key,
    required this.isAdjustment,
    required this.accounts,
    required this.categories,
    required this.onSubmitted,
    required this.onError,
  });

  final bool isAdjustment;
  final List<Account> accounts;
  final List<Category> categories;
  final VoidCallback onSubmitted;
  final ValueChanged<String> onError;

  @override
  ConsumerState<SimpleCashFormSection> createState() =>
      _SimpleCashFormSectionState();
}

class _SimpleCashFormSectionState extends ConsumerState<SimpleCashFormSection> {
  String? _accountId;
  String? _categoryId;
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _accountId = widget.accounts.isNotEmpty ? widget.accounts.first.id : null;
    _categoryId =
        widget.categories.isNotEmpty ? widget.categories.first.id : null;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          initialValue: _accountId,
          decoration: const InputDecoration(labelText: 'Account'),
          items: widget.accounts
              .map(
                (a) => DropdownMenuItem(
                  value: a.id,
                  child: Text('${a.name} (${a.currency})'),
                ),
              )
              .toList(growable: false),
          onChanged: (v) => setState(() => _accountId = v),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _categoryId,
          decoration: const InputDecoration(labelText: 'Category'),
          items: widget.categories
              .map(
                (c) => DropdownMenuItem(value: c.id, child: Text(c.name)),
              )
              .toList(growable: false),
          onChanged: (v) => setState(() => _categoryId = v),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _amountCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: widget.isAdjustment
                ? 'Actual Verified Balance'
                : 'Withdrawal Amount',
          ),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _descCtrl,
          decoration: const InputDecoration(labelText: 'Description'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            widget.isAdjustment ? 'Reconcile Balance' : 'Record Withdrawal',
          ),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (_accountId == null || _categoryId == null) {
      widget.onError('Select both account and category.');
      return;
    }
    final dec = Decimal.tryParse(_amountCtrl.text.trim());
    if (dec == null || (!widget.isAdjustment && dec <= Decimal.zero)) {
      widget.onError('Enter a valid amount.');
      return;
    }
    final account = widget.accounts.firstWhere((a) => a.id == _accountId);
    final minor = DecimalMath.decimalToMinorUnits(dec, account.currency);
    final now = DateTime.now().toUtc();

    setState(() => _busy = true);
    try {
      if (widget.isAdjustment) {
        final res = await ref
            .read(recordBalanceAdjustmentUseCaseProvider)
            .execute(
              RecordBalanceAdjustmentCommand(
                accountId: _accountId!,
                categoryId: _categoryId!,
                actualBalanceMinor: minor,
                occurredAt: now,
                description: _descCtrl.text.trim(),
              ),
            );
        res.fold(
          onSuccess: (_) => widget.onSubmitted(),
          onFailure: (f) => widget.onError(f.message),
        );
      } else {
        final res = await ref.read(recordWithdrawalUseCaseProvider).execute(
              RecordWithdrawalCommand(
                accountId: _accountId!,
                lines: [
                  CategorySplitAllocation(
                    categoryId: _categoryId!,
                    amountMinor: minor,
                  ),
                ],
                occurredAt: now,
                description: _descCtrl.text.trim(),
              ),
            );
        res.fold(
          onSuccess: (_) => widget.onSubmitted(),
          onFailure: (f) => widget.onError(f.message),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
