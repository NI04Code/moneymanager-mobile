import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';

/// Account-only Inflow form (`category_id IS NULL`) used in both Daily and
/// Investment workspaces.
class DepositFormSection extends ConsumerStatefulWidget {
  const DepositFormSection({
    super.key,
    required this.accounts,
    required this.submitLabel,
    required this.onSubmitted,
    required this.onError,
  });

  final List<Account> accounts;
  final String submitLabel;
  final VoidCallback onSubmitted;
  final ValueChanged<String> onError;

  @override
  ConsumerState<DepositFormSection> createState() => _DepositFormSectionState();
}

class _DepositFormSectionState extends ConsumerState<DepositFormSection> {
  String? _accountId;
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _accountId = widget.accounts.isNotEmpty ? widget.accounts.first.id : null;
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
                  decoration: const InputDecoration(
                    hintText: 'Amount',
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
        DropdownButtonFormField<String>(
          initialValue: _accountId,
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
        TextField(
          controller: _descCtrl,
          decoration: const InputDecoration(
            labelText: 'Source Note (e.g. Salary / Bonus)',
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(widget.submitLabel),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (_accountId == null) {
      widget.onError('Select a destination account.');
      return;
    }
    final amountDec = Decimal.tryParse(_amountCtrl.text.trim());
    if (amountDec == null || amountDec <= Decimal.zero) {
      widget.onError('Enter a valid positive amount.');
      return;
    }

    final acc = widget.accounts.firstWhere((a) => a.id == _accountId);
    final minor = DecimalMath.decimalToMinorUnits(amountDec, acc.currency);

    setState(() => _busy = true);
    try {
      final res = await ref.read(recordDepositUseCaseProvider).execute(
            RecordDepositCommand(
              accountId: _accountId!,
              amountMinor: minor,
              occurredAt: DateTime.now().toUtc(),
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
