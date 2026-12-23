import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';

class TopUpResolutionChoice {
  const TopUpResolutionChoice({
    required this.txType,
    required this.targetAccountId,
    this.fromAccountId,
  });

  final CapturedTxType txType;
  final String targetAccountId;
  final String? fromAccountId;
}

/// Prompts when a pasted/shared alert looks like a wallet/bank top-up so the
/// user explicitly chooses Income/Deposit vs Account Transfer.
Future<TopUpResolutionChoice?> showTopUpChoiceDialog(
  BuildContext context, {
  required ParsedAlertDraft draft,
  required List<Account> accounts,
}) async {
  if (accounts.isEmpty) return null;
  var choiceType = accounts.length >= 2
      ? CapturedTxType.accountTransfer
      : CapturedTxType.deposit;
  var targetAccId = draft.matchedAccountId ?? accounts.first.id;
  var fromAccId = accounts
          .cast<Account?>()
          .firstWhere((a) => a?.id != targetAccId, orElse: () => null)
          ?.id ??
      accounts.first.id;

  return showDialog<TopUpResolutionChoice>(
    context: context,
    builder: (dialogCtx) => StatefulBuilder(
      builder: (dialogCtx, setLocal) {
        final colors = dialogCtx.appColors;
        return AlertDialog(
          title: const Text('Top-Up Alert Detected'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${MoneyFormatter.formatMinorUnits(draft.amountMinor, draft.currency)} — choose whether to record this top-up as Income / Deposit or an Account Transfer:',
                  style: AppTypography.bodySm(color: colors.onSurfaceMuted),
                ),
                const SizedBox(height: AppSpacing.md),
                SegmentedButton<CapturedTxType>(
                  segments: [
                    if (accounts.length >= 2)
                      const ButtonSegment(
                        value: CapturedTxType.accountTransfer,
                        label: Text('Transfer'),
                      ),
                    const ButtonSegment(
                      value: CapturedTxType.deposit,
                      label: Text('Income'),
                    ),
                  ],
                  selected: {choiceType},
                  onSelectionChanged: (next) {
                    if (next.isNotEmpty) {
                      setLocal(() => choiceType = next.first);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                if (choiceType == CapturedTxType.accountTransfer) ...[
                  DropdownButtonFormField<String>(
                    initialValue: fromAccId,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'From Account'),
                    items: accounts
                        .map(
                          (a) => DropdownMenuItem(
                            value: a.id,
                            child: Text('${a.name} (${a.currency})'),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (v) {
                      if (v != null) setLocal(() => fromAccId = v);
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
                DropdownButtonFormField<String>(
                  initialValue: targetAccId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: choiceType == CapturedTxType.accountTransfer
                        ? 'To Account'
                        : 'Account',
                  ),
                  items: accounts
                      .map(
                        (a) => DropdownMenuItem(
                          value: a.id,
                          child: Text('${a.name} (${a.currency})'),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (v) {
                    if (v != null) setLocal(() => targetAccId = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogCtx).pop(
                TopUpResolutionChoice(
                  txType: choiceType,
                  targetAccountId: targetAccId,
                  fromAccountId: choiceType == CapturedTxType.accountTransfer
                      ? fromAccId
                      : null,
                ),
              ),
              child: const Text('Apply'),
            ),
          ],
        );
      },
    ),
  );
}
