import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';

class TransferReallocationFormSection extends ConsumerStatefulWidget {
  const TransferReallocationFormSection({
    super.key,
    required this.isReallocation,
    required this.accounts,
    required this.categories,
    required this.onSubmitted,
    required this.onError,
  });

  final bool isReallocation;
  final List<Account> accounts;
  final List<Category> categories;
  final VoidCallback onSubmitted;
  final ValueChanged<String> onError;

  @override
  ConsumerState<TransferReallocationFormSection> createState() =>
      _TransferReallocationFormSectionState();
}

class _TransferReallocationFormSectionState
    extends ConsumerState<TransferReallocationFormSection> {
  String? _fromAccountId;
  String? _toAccountId;
  String? _fromCategoryId;
  String? _toCategoryId;
  final _fromAmountCtrl = TextEditingController();
  final _toAmountCtrl = TextEditingController();
  final _feeCtrl = TextEditingController(text: '0');
  final _descCtrl = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _fromAccountId =
        widget.accounts.isNotEmpty ? widget.accounts.first.id : null;
    _toAccountId = widget.accounts.length > 1
        ? widget.accounts[1].id
        : _fromAccountId;
    _fromCategoryId =
        widget.categories.isNotEmpty ? widget.categories.first.id : null;
    _toCategoryId = widget.categories.length > 1
        ? widget.categories[1].id
        : _fromCategoryId;
  }

  @override
  void dispose() {
    _fromAmountCtrl.dispose();
    _toAmountCtrl.dispose();
    _feeCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  bool get _isCrossCurrency {
    if (widget.isReallocation || _fromAccountId == null || _toAccountId == null) {
      return false;
    }
    final fromAcc = widget.accounts.firstWhere((a) => a.id == _fromAccountId);
    final toAcc = widget.accounts.firstWhere((a) => a.id == _toAccountId);
    return fromAcc.currency != toAcc.currency;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountDropdownField(
          label: widget.isReallocation ? 'Account' : 'From Account',
          value: _fromAccountId,
          accounts: widget.accounts,
          onChanged: (v) => setState(() => _fromAccountId = v),
        ),
        const SizedBox(height: 10),
        if (!widget.isReallocation) ...[
          AccountDropdownField(
            label: 'To Account',
            value: _toAccountId,
            accounts: widget.accounts,
            onChanged: (v) => setState(() => _toAccountId = v),
          ),
          const SizedBox(height: 10),
        ],
        CategoryDropdownField(
          label: widget.isReallocation ? 'From Category' : 'Category',
          value: _fromCategoryId,
          categories: widget.categories,
          onChanged: (v) => setState(() => _fromCategoryId = v),
        ),
        const SizedBox(height: 10),
        if (widget.isReallocation) ...[
          CategoryDropdownField(
            label: 'To Category',
            value: _toCategoryId,
            categories: widget.categories,
            onChanged: (v) => setState(() => _toCategoryId = v),
          ),
          const SizedBox(height: 10),
        ],
        DecimalInputField(
          controller: _fromAmountCtrl,
          label: _isCrossCurrency ? 'Debit Amount' : 'Amount',
        ),
        if (_isCrossCurrency) ...[
          const SizedBox(height: 10),
          DecimalInputField(
            controller: _toAmountCtrl,
            label: 'Credited Amount',
          ),
        ],
        if (!widget.isReallocation) ...[
          const SizedBox(height: 10),
          DecimalInputField(controller: _feeCtrl, label: 'Transfer Fee'),
        ],
        const SizedBox(height: 10),
        TextField(
          controller: _descCtrl,
          decoration: const InputDecoration(labelText: 'Description'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            widget.isReallocation ? 'Reallocate Category' : 'Transfer Cash',
          ),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (_fromAccountId == null || _fromCategoryId == null) {
      widget.onError('Select account and category.');
      return;
    }
    final fromAcc = widget.accounts.firstWhere((a) => a.id == _fromAccountId);
    final fromDec = Decimal.tryParse(_fromAmountCtrl.text.trim());
    if (fromDec == null || fromDec <= Decimal.zero) {
      widget.onError('Enter a valid positive amount.');
      return;
    }
    final fromMinor = DecimalMath.decimalToMinorUnits(
      fromDec,
      fromAcc.currency,
    );
    final now = DateTime.now().toUtc();

    setState(() => _busy = true);
    try {
      if (widget.isReallocation) {
        if (_toCategoryId == null) {
          widget.onError('Select destination category.');
          return;
        }
        final res = await ref
            .read(recordCategoryReallocationUseCaseProvider)
            .execute(
              RecordCategoryReallocationCommand(
                accountId: _fromAccountId!,
                fromCategoryId: _fromCategoryId!,
                toCategoryId: _toCategoryId!,
                amountMinor: fromMinor,
                occurredAt: now,
                description: _descCtrl.text.trim(),
              ),
            );
        res.fold(
          onSuccess: (_) => widget.onSubmitted(),
          onFailure: (f) => widget.onError(f.message),
        );
        return;
      }

      if (_toAccountId == null) {
        widget.onError('Select destination account.');
        return;
      }
      final toAcc = widget.accounts.firstWhere((a) => a.id == _toAccountId);
      final toDec = _isCrossCurrency
          ? Decimal.tryParse(_toAmountCtrl.text.trim())
          : fromDec;
      final feeDec = Decimal.tryParse(_feeCtrl.text.trim()) ?? Decimal.zero;
      if (toDec == null || toDec <= Decimal.zero || feeDec < Decimal.zero) {
        widget.onError('Enter valid destination amount and fee.');
        return;
      }
      final res = await ref.read(recordAccountTransferUseCaseProvider).execute(
            RecordAccountTransferCommand(
              fromAccountId: _fromAccountId!,
              toAccountId: _toAccountId!,
              categoryId: _fromCategoryId!,
              fromAmountMinor: fromMinor,
              toAmountMinor:
                  DecimalMath.decimalToMinorUnits(toDec, toAcc.currency),
              feeMinor:
                  DecimalMath.decimalToMinorUnits(feeDec, fromAcc.currency),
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
