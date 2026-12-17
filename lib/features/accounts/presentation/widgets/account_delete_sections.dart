import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_deletion.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';

enum CashSettleMethod { transferToAccount, zeroOutAdjustment }

class AccountImpactSummaryBox extends StatelessWidget {
  const AccountImpactSummaryBox({
    super.key,
    required this.account,
    required this.impact,
  });

  final Account account;
  final AccountDeletionImpact impact;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final balText = MoneyFormatter.formatMinorUnits(
      impact.cashBalanceMinor,
      account.currency,
    );

    return LedgerCard(
      variant: LedgerCardVariant.sunken,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Current Balance',
                style: AppTypography.labelSm(color: colors.onSurfaceMuted),
              ),
              Text(
                balText,
                style: AppTypography.titleMd(
                  color: impact.cashBalanceMinor < 0
                      ? colors.loss
                      : colors.onSurface,
                  tabular: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              LedgerBadge(
                label: '${impact.transactionCount} transactions',
                variant: LedgerBadgeVariant.neutral,
                tabular: true,
              ),
              if (impact.openPositionCount > 0)
                LedgerBadge(
                  label: '${impact.openPositionCount} open holdings',
                  variant: LedgerBadgeVariant.warning,
                  tabular: true,
                ),
              if (impact.crossAccountTransferCount > 0)
                LedgerBadge(
                  label: '${impact.crossAccountTransferCount} transfers',
                  variant: LedgerBadgeVariant.neutral,
                  tabular: true,
                ),
              if (impact.recurringStepCount > 0)
                const LedgerBadge(
                  label: 'Used in recurring rules',
                  variant: LedgerBadgeVariant.warning,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class ArchiveBalanceSettleSection extends StatelessWidget {
  const ArchiveBalanceSettleSection({
    super.key,
    required this.account,
    required this.impact,
    required this.candidateTargets,
    required this.settleMethod,
    required this.selectedTargetId,
    required this.fxTable,
    required this.onMethodChanged,
    required this.onTargetChanged,
  });

  final Account account;
  final AccountDeletionImpact impact;
  final List<AccountWithBalance> candidateTargets;
  final CashSettleMethod settleMethod;
  final String? selectedTargetId;
  final FxRateTable fxTable;
  final ValueChanged<CashSettleMethod> onMethodChanged;
  final ValueChanged<String?> onTargetChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    if (impact.hasOpenHoldings) {
      return _NoticeBanner(
        color: colors.warning,
        containerColor: colors.warningContainer,
        textColor: colors.onWarningContainer,
        icon: Icons.warning_amber_rounded,
        message:
            'This account still holds ${impact.openPositionCount} open investment position(s). Sell or move all units first so assets are not orphaned.',
      );
    }

    if (!impact.hasCashBalance) {
      return _NoticeBanner(
        color: colors.primary,
        containerColor: colors.primaryContainer,
        textColor: colors.onPrimaryContainer,
        icon: Icons.info_outline,
        message:
            'Balance is 0. Archiving hides this account from active forms while keeping all past history and reports accurate.',
      );
    }

    final isPositive = impact.cashBalanceMinor > 0;
    final canTransfer = isPositive && candidateTargets.isNotEmpty;
    AccountWithBalance? targetItem;
    if (selectedTargetId != null) {
      for (final c in candidateTargets) {
        if (c.account.id == selectedTargetId) {
          targetItem = c;
          break;
        }
      }
    }

    String? fxPreview;
    if (canTransfer &&
        settleMethod == CashSettleMethod.transferToAccount &&
        targetItem != null &&
        targetItem.account.currency != account.currency) {
      final conv = fxTable.convertMinor(
        amountMinor: impact.cashBalanceMinor,
        fromCurrency: account.currency,
        toCurrency: targetItem.account.currency,
      );
      fxPreview = conv.missingRate
          ? 'No cached FX rate for ${account.currency} -> ${targetItem.account.currency}. Sync FX rates or use Zero Out.'
          : 'Credits ${MoneyFormatter.formatMinorUnits(conv.amountMinor, targetItem.account.currency)} using cached FX rate.';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Settle Remaining Cash (${MoneyFormatter.formatMinorUnits(impact.cashBalanceMinor, account.currency)})',
          style: AppTypography.labelLg(color: colors.onSurface),
        ),
        const SizedBox(height: AppSpacing.xs),
        if (canTransfer)
          _SettleChoiceRow(
            selected: settleMethod == CashSettleMethod.transferToAccount,
            title: 'Transfer balance to another account',
            onTap: () => onMethodChanged(CashSettleMethod.transferToAccount),
          ),
        if (canTransfer && settleMethod == CashSettleMethod.transferToAccount) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: DropdownButtonFormField<String>(
              initialValue: targetItem?.account.id,
              decoration: const InputDecoration(
                labelText: 'Destination Account',
                isDense: true,
              ),
              items: candidateTargets
                  .map(
                    (c) => DropdownMenuItem<String>(
                      value: c.account.id,
                      child: Text(
                        '${c.account.name} (${c.account.currency})',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(growable: false),
              onChanged: onTargetChanged,
            ),
          ),
          if (fxPreview != null)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                fxPreview,
                style: AppTypography.labelSm(color: colors.onSurfaceMuted),
              ),
            ),
        ],
        _SettleChoiceRow(
          selected: settleMethod == CashSettleMethod.zeroOutAdjustment,
          title: 'Zero out balance via reconciliation adjustment',
          onTap: () => onMethodChanged(CashSettleMethod.zeroOutAdjustment),
        ),
      ],
    );
  }
}

class _SettleChoiceRow extends StatelessWidget {
  const _SettleChoiceRow({
    required this.selected,
    required this.title,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.regular),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
              size: 18,
              color: selected ? colors.primary : colors.onSurfaceMuted,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                title,
                style: AppTypography.bodySm(color: colors.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DestructiveDeleteSection extends StatelessWidget {
  const DestructiveDeleteSection({
    super.key,
    required this.impact,
    required this.confirmed,
    required this.onConfirmChanged,
  });

  final AccountDeletionImpact impact;
  final bool confirmed;
  final ValueChanged<bool> onConfirmChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final warnings = <String>[
      'Deletes ${impact.transactionCount} transaction(s) recorded on this account.',
      if (impact.positionRowCount > 0 || impact.tradeRecordCount > 0)
        'Deletes ${impact.tradeRecordCount} trade record(s) and ${impact.positionRowCount} position(s).',
      if (impact.crossAccountTransferCount > 0)
        'Removes ${impact.crossAccountTransferCount} paired transfer(s), which updates those other accounts\' balances.',
      if (impact.recurringStepCount > 0)
        'Pauses recurring workflows linked to this account.',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _NoticeBanner(
          color: colors.loss,
          containerColor: colors.lossContainer,
          textColor: colors.onLossContainer,
          icon: Icons.delete_forever_outlined,
          message: warnings.join('\n'),
        ),
        const SizedBox(height: AppSpacing.sm),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          controlAffinity: ListTileControlAffinity.leading,
          value: confirmed,
          onChanged: (v) => onConfirmChanged(v ?? false),
          title: Text(
            'I understand this permanently deletes this account and its history.',
            style: AppTypography.bodySm(color: colors.onSurface),
          ),
        ),
      ],
    );
  }
}

class _NoticeBanner extends StatelessWidget {
  const _NoticeBanner({
    required this.color,
    required this.containerColor,
    required this.textColor,
    required this.icon,
    required this.message,
  });

  final Color color;
  final Color containerColor;
  final Color textColor;
  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(AppRadius.regular),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTypography.bodySm(color: textColor),
            ),
          ),
        ],
      ),
    );
  }
}
