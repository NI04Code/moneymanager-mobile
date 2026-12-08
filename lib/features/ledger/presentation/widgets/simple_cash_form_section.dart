import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_filter_pill.dart';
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
    this.quickCategories = const [],
    required this.onSubmitted,
    required this.onError,
  });

  final bool isAdjustment;
  final List<Account> accounts;
  final List<Category> categories;
  final List<Category> quickCategories;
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
    _categoryId = widget.categories.isNotEmpty
        ? widget.categories.first.id
        : null;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _descCtrl.dispose();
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LedgerCard(
          variant: LedgerCardVariant.sunken,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                currency,
                style: AppTypography.labelLg(color: colors.onSurfaceMuted),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextField(
                  controller: _amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: AppTypography.headlineLg(color: colors.onSurface)
                      .copyWith(fontFeatures: AppTypography.tabularFeatures),
                  decoration: InputDecoration(
                    hintText: widget.isAdjustment ? '0' : 'Amount',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _accountId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'From Account (Daily)',
                ),
                items: widget.accounts
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(
                          '${a.name} (${a.currency})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (v) => setState(() => _accountId = v),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _categoryId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'To Category'),
                items: widget.categories
                    .map(
                      (c) => DropdownMenuItem(
                        value: c.id,
                        child: Text(
                          '${'  ' * c.depth}${c.name}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (v) => setState(() => _categoryId = v),
              ),
            ),
          ],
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
                    label: cat.name,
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
        TextField(
          controller: _descCtrl,
          decoration: const InputDecoration(
            labelText: 'Optional note (e.g. Kopi Kenangan)',
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            widget.isAdjustment ? 'Reconcile Balance' : 'Record Outflow',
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
                categoryId: _categoryId,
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
