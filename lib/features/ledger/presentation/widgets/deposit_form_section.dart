import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';

/// Account-only Inflow form (`category_id IS NULL`) used in both Daily and
/// Investment workspaces.
class DepositFormSection extends ConsumerStatefulWidget {
  const DepositFormSection({
    super.key,
    required this.accounts,
    required this.submitLabel,
    this.initialTransaction,
    this.initialAccountId,
    this.initialAmountMinor,
    this.initialCurrency,
    this.initialDescription,
    this.initialNote,
    this.initialDate,
    required this.onSubmitted,
    this.onUpdated,
    required this.onError,
  });

  final List<Account> accounts;
  final String submitLabel;
  final LedgerTransaction? initialTransaction;
  final String? initialAccountId;
  final int? initialAmountMinor;
  final String? initialCurrency;
  final String? initialDescription;
  final String? initialNote;
  final DateTime? initialDate;
  final VoidCallback onSubmitted;
  final ValueChanged<LedgerTransaction>? onUpdated;
  final ValueChanged<String> onError;

  @override
  ConsumerState<DepositFormSection> createState() => _DepositFormSectionState();
}

class _DepositFormSectionState extends ConsumerState<DepositFormSection> {
  String? _accountId;
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _memoCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialTransaction;
    if (initial != null) {
      final primary = initial.entries.isNotEmpty ? initial.entries.first : null;
      _accountId = primary?.accountId ??
          (widget.accounts.isNotEmpty ? widget.accounts.first.id : null);
      final totalMinor = initial.entries.fold<int>(
        0,
        (sum, e) => sum + e.amountMinor.abs(),
      );
      if (totalMinor > 0) {
        _amountCtrl.text = MoneyFormatter.formatEditableMinorUnits(
          totalMinor,
          initial.txCurrency,
        );
      }
      _descCtrl.text = initial.description;
      _memoCtrl.text = initial.note ?? '';
      _selectedDate = initial.occurredAt.toLocal();
    } else {
      _accountId = widget.accounts.any((a) => a.id == widget.initialAccountId)
          ? widget.initialAccountId
          : (widget.accounts.isNotEmpty ? widget.accounts.first.id : null);
      if (widget.initialAmountMinor != null && widget.initialAmountMinor! > 0) {
        final cur = widget.initialCurrency ??
            widget.accounts
                .cast<Account?>()
                .firstWhere((a) => a?.id == _accountId, orElse: () => null)
                ?.currency ??
            'IDR';
        _amountCtrl.text = MoneyFormatter.formatEditableMinorUnits(
          widget.initialAmountMinor!,
          cur,
        );
      }
      if (widget.initialDescription != null) {
        _descCtrl.text = widget.initialDescription!;
      }
      if (widget.initialNote != null) {
        _memoCtrl.text = widget.initialNote!;
      }
      if (widget.initialDate != null) {
        _selectedDate = widget.initialDate!.toLocal();
      }
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
    _memoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedAccount = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _accountId,
          orElse: () => null,
        );
    final currency = selectedAccount?.currency ?? 'IDR';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeroMoneyInputField(
          controller: _amountCtrl,
          currencyCode: currency,
          hintText: 'Amount',
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<String>(
          initialValue: widget.accounts.any((a) => a.id == _accountId)
              ? _accountId
              : null,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Destination Account'),
          items: widget.accounts
              .map(
                (a) => DropdownMenuItem(
                  value: a.id,
                  child: Text(
                    '${a.name} (${a.accountType.dbValue})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              )
              .toList(growable: false),
          onChanged: (v) => setState(() => _accountId = v),
        ),
        const SizedBox(height: AppSpacing.md),
        RecordDatePickerField(
          selectedDate: _selectedDate,
          onDateSelected: (d) => setState(() {
            _selectedDate = widget.initialTransaction == null
                ? d
                : DateTime(
                    d.year,
                    d.month,
                    d.day,
                    _selectedDate.hour,
                    _selectedDate.minute,
                    _selectedDate.second,
                  );
          }),
        ),
        const SizedBox(height: AppSpacing.md),
        RecordTitleAndMemoFields(
          titleController: _descCtrl,
          memoController: _memoCtrl,
          titleLabel: 'Title (e.g. Salary / Bonus)',
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            widget.initialTransaction != null
                ? 'Save Changes'
                : widget.submitLabel,
          ),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (_accountId == null) {
      widget.onError('Select a destination account.');
      return;
    }
    final acc = widget.accounts.firstWhere((a) => a.id == _accountId);
    final amountDec = MoneyFormatter.parseDecimalInput(
      _amountCtrl.text,
      currencyCode: acc.currency,
    );
    if (amountDec == null || amountDec <= Decimal.zero) {
      widget.onError('Enter a valid positive amount.');
      return;
    }
    final minor = DecimalMath.decimalToMinorUnits(amountDec, acc.currency);
    final initial = widget.initialTransaction;
    final occurredAt = initial == null
        ? normalizePickedDateToUtc(_selectedDate)
        : _selectedDate.toUtc();

    final memo = normalizeOptionalMemo(_memoCtrl.text);
    setState(() => _busy = true);
    try {
      if (initial != null) {
        final primary =
            initial.entries.isNotEmpty ? initial.entries.first : null;
        final res = await ref.read(updateTransactionUseCaseProvider).execute(
              UpdateDepositCommand(
                transactionId: initial.id,
                accountId: _accountId!,
                amountMinor: primary?.categoryId == null ? minor : null,
                splits: primary?.categoryId == null
                    ? const []
                    : [
                        CategorySplitAllocation(
                          categoryId: primary!.categoryId!,
                          amountMinor: minor,
                        ),
                      ],
                occurredAt: occurredAt,
                description: _descCtrl.text.trim(),
                note: memo,
              ),
            );
        res.fold(
          onSuccess: (updated) {
            widget.onUpdated?.call(updated);
            widget.onSubmitted();
          },
          onFailure: (f) => widget.onError(f.message),
        );
      } else {
        final res = await ref.read(recordDepositUseCaseProvider).execute(
              RecordDepositCommand(
                accountId: _accountId!,
                amountMinor: minor,
                occurredAt: occurredAt,
                description: _descCtrl.text.trim(),
                note: memo,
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
