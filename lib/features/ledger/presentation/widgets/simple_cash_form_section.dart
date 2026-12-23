import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_filter_pill.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/utils/category_tree_builder.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/category_picker_field.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';

class SimpleCashFormSection extends ConsumerStatefulWidget {
  const SimpleCashFormSection({
    super.key,
    required this.isAdjustment,
    required this.accounts,
    required this.categories,
    this.quickCategories = const [],
    this.initialTransaction,
    this.initialAccountId,
    this.initialCategoryId,
    this.initialAmountMinor,
    this.initialCurrency,
    this.initialDescription,
    this.initialNote,
    this.initialDate,
    required this.onSubmitted,
    this.onUpdated,
    required this.onError,
  });

  final bool isAdjustment;
  final List<Account> accounts;
  final List<Category> categories;
  final List<Category> quickCategories;
  final LedgerTransaction? initialTransaction;
  final String? initialAccountId;
  final String? initialCategoryId;
  final int? initialAmountMinor;
  final String? initialCurrency;
  final String? initialDescription;
  final String? initialNote;
  final DateTime? initialDate;
  final VoidCallback onSubmitted;
  final ValueChanged<LedgerTransaction>? onUpdated;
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
      _categoryId = primary?.categoryId ??
          (widget.categories.isNotEmpty ? widget.categories.first.id : null);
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
      _categoryId =
          widget.categories.any((c) => c.id == widget.initialCategoryId)
              ? widget.initialCategoryId
              : (widget.categories.isNotEmpty ? widget.categories.first.id : null);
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
    final colors = context.appColors;
    final selectedAccount = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _accountId,
          orElse: () => null,
        );
    final currency = selectedAccount?.currency ?? 'IDR';
    final pathLabels = buildCategoryPathLabels(widget.categories);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeroMoneyInputField(
          controller: _amountCtrl,
          currencyCode: currency,
          hintText: widget.isAdjustment ? '0' : 'Amount',
        ),
        const SizedBox(height: AppSpacing.md),
        AccountDropdownField(
          label: 'From Account (Daily)',
          value: widget.accounts.any((a) => a.id == _accountId)
              ? _accountId
              : null,
          accounts: widget.accounts,
          onChanged: (v) => setState(() => _accountId = v),
        ),
        const SizedBox(height: AppSpacing.md),
        CategoryPickerField(
          label: 'Category',
          selectedCategoryId: _categoryId,
          categories: widget.categories,
          onSelected: (v) => setState(() => _categoryId = v),
        ),
        if (widget.quickCategories.isNotEmpty && !widget.isAdjustment) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Pinned / Recent',
            style: AppTypography.labelSm(color: colors.onSurfaceMuted),
          ),
          const SizedBox(height: AppSpacing.xs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final cat in widget.quickCategories) ...[
                  LedgerFilterPill(
                    label: pathLabels[cat.id] ?? cat.name,
                    selected: _categoryId == cat.id,
                    onTap: () => setState(() => _categoryId = cat.id),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                ],
              ],
            ),
          ),
        ],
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
          titleLabel: widget.isAdjustment
              ? 'Title (e.g. Monthly Reconcile)'
              : 'Title (e.g. Kopi Kenangan)',
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            widget.initialTransaction != null
                ? 'Save Changes'
                : (widget.isAdjustment ? 'Reconcile Balance' : 'Record Outflow'),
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
    final account = widget.accounts.firstWhere((a) => a.id == _accountId);
    final dec = MoneyFormatter.parseDecimalInput(
      _amountCtrl.text,
      currencyCode: account.currency,
    );
    if (dec == null || (!widget.isAdjustment && dec <= Decimal.zero)) {
      widget.onError('Enter a valid amount.');
      return;
    }
    final minor = DecimalMath.decimalToMinorUnits(dec, account.currency);
    final initial = widget.initialTransaction;
    final occurredAt = initial == null
        ? normalizePickedDateToUtc(_selectedDate)
        : _selectedDate.toUtc();

    final memo = normalizeOptionalMemo(_memoCtrl.text);
    setState(() => _busy = true);
    try {
      if (initial != null && !widget.isAdjustment) {
        final res = await ref.read(updateTransactionUseCaseProvider).execute(
              UpdateWithdrawalCommand(
                transactionId: initial.id,
                accountId: _accountId!,
                lines: [
                  CategorySplitAllocation(
                    categoryId: _categoryId!,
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
      } else if (widget.isAdjustment) {
        final res = await ref
            .read(recordBalanceAdjustmentUseCaseProvider)
            .execute(
              RecordBalanceAdjustmentCommand(
                accountId: _accountId!,
                categoryId: _categoryId,
                actualBalanceMinor: minor,
                occurredAt: occurredAt,
                description: _descCtrl.text.trim(),
                note: memo,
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
