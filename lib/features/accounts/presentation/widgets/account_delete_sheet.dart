import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_segmented_control.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_deletion.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/accounts/presentation/widgets/account_delete_sections.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';

enum _AccountDeleteAction { archive, deleteAll }

Future<void> showAccountDeleteSheet(
  BuildContext context,
  WidgetRef ref, {
  required AccountWithBalance item,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _AccountDeleteSheet(account: item.account),
  );
}

class _AccountDeleteSheet extends ConsumerStatefulWidget {
  const _AccountDeleteSheet({required this.account});

  final Account account;

  @override
  ConsumerState<_AccountDeleteSheet> createState() =>
      _AccountDeleteSheetState();
}

class _AccountDeleteSheetState extends ConsumerState<_AccountDeleteSheet> {
  AccountDeletionImpact? _impact;
  String? _loadError;
  late _AccountDeleteAction _action = widget.account.isArchived
      ? _AccountDeleteAction.deleteAll
      : _AccountDeleteAction.archive;
  CashSettleMethod _settleMethod = CashSettleMethod.transferToAccount;
  String? _selectedTargetId;
  bool _confirmedDestructive = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadImpact();
  }

  Future<void> _loadImpact() async {
    final res = await ref
        .read(accountRepositoryProvider)
        .inspectDeletionImpact(widget.account.id);
    if (!mounted) return;
    res.fold(
      onSuccess: (impact) {
        final targets = _candidateTargets();
        setState(() {
          _impact = impact;
          if (impact.cashBalanceMinor <= 0 || targets.isEmpty) {
            _settleMethod = CashSettleMethod.zeroOutAdjustment;
          }
          if (targets.isNotEmpty) {
            _selectedTargetId = targets.first.account.id;
          }
        });
      },
      onFailure: (f) => setState(() => _loadError = f.message),
    );
  }

  List<AccountWithBalance> _candidateTargets() {
    final all = ref.read(accountsWithBalancesProvider).valueOrNull ?? const [];
    final others = all
        .where((e) => e.account.id != widget.account.id && !e.account.isArchived)
        .toList(growable: false);
    others.sort((a, b) {
      final aSameType = a.account.accountType == widget.account.accountType ? 0 : 1;
      final bSameType = b.account.accountType == widget.account.accountType ? 0 : 1;
      if (aSameType != bSameType) return aSameType.compareTo(bSameType);
      final aSameCcy = a.account.currency == widget.account.currency ? 0 : 1;
      final bSameCcy = b.account.currency == widget.account.currency ? 0 : 1;
      if (aSameCcy != bSameCcy) return aSameCcy.compareTo(bSameCcy);
      return a.account.name.compareTo(b.account.name);
    });
    return others;
  }

  FxRateTable _readFxTable() {
    final rates = ref.read(allFxRatesProvider).valueOrNull ?? const <FxRate>[];
    return FxRateTable(
      rates
          .map(
            (r) => (base: r.baseCurrency, quote: r.quoteCurrency, rate: r.rate),
          )
          .toList(growable: false),
    );
  }

  Future<void> _submit() async {
    final impact = _impact;
    if (impact == null || _busy) return;
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (impact.isEmptyAccount) {
        final res = await ref
            .read(accountRepositoryProvider)
            .deleteAccount(id: widget.account.id, deleteHistory: false);
        if (!mounted) return;
        res.fold(
          onSuccess: (paused) {
            Navigator.of(context).pop();
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  paused > 0
                      ? 'Deleted "${widget.account.name}". Paused $paused recurring rule(s).'
                      : 'Deleted "${widget.account.name}".',
                ),
              ),
            );
          },
          onFailure: (f) => messenger.showSnackBar(
            SnackBar(content: Text(f.message)),
          ),
        );
        return;
      }

      if (_action == _AccountDeleteAction.archive) {
        if (impact.hasOpenHoldings) return;
        if (impact.hasCashBalance) {
          final settled = await _settleBalanceBeforeArchive(impact, messenger);
          if (!settled || !mounted) return;
        }
        final res = await ref
            .read(accountRepositoryProvider)
            .archiveAccount(widget.account.id);
        if (!mounted) return;
        res.fold(
          onSuccess: (paused) {
            Navigator.of(context).pop();
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  paused > 0
                      ? 'Archived "${widget.account.name}". Paused $paused recurring rule(s).'
                      : 'Archived "${widget.account.name}". Find or restore it under Archived.',
                ),
              ),
            );
          },
          onFailure: (f) => messenger.showSnackBar(
            SnackBar(content: Text(f.message)),
          ),
        );
        return;
      }

      final res = await ref.read(accountRepositoryProvider).deleteAccount(
            id: widget.account.id,
            deleteHistory: true,
          );
      if (!mounted) return;
      res.fold(
        onSuccess: (paused) {
          Navigator.of(context).pop();
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                paused > 0
                    ? 'Permanently deleted "${widget.account.name}". Paused $paused recurring rule(s).'
                    : 'Permanently deleted "${widget.account.name}" and its history.',
              ),
            ),
          );
        },
        onFailure: (f) => messenger.showSnackBar(
          SnackBar(content: Text(f.message)),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _settleBalanceBeforeArchive(
    AccountDeletionImpact impact,
    ScaffoldMessengerState messenger,
  ) async {
    final targets = _candidateTargets();
    if (_settleMethod == CashSettleMethod.transferToAccount &&
        impact.cashBalanceMinor > 0 &&
        targets.isNotEmpty) {
      final target = targets.firstWhere(
        (e) => e.account.id == _selectedTargetId,
        orElse: () => targets.first,
      );
      var toAmountMinor = impact.cashBalanceMinor;
      if (target.account.currency != widget.account.currency) {
        final conv = _readFxTable().convertMinor(
          amountMinor: impact.cashBalanceMinor,
          fromCurrency: widget.account.currency,
          toCurrency: target.account.currency,
        );
        if (conv.missingRate) {
          messenger.showSnackBar(
            SnackBar(
              content: Text(
                'Missing FX rate for ${widget.account.currency} -> ${target.account.currency}.',
              ),
            ),
          );
          return false;
        }
        toAmountMinor = conv.amountMinor;
      }

      final txRes =
          await ref.read(recordAccountTransferUseCaseProvider).execute(
                RecordAccountTransferCommand(
                  fromAccountId: widget.account.id,
                  toAccountId: target.account.id,
                  fromAmountMinor: impact.cashBalanceMinor,
                  toAmountMinor: toAmountMinor,
                  occurredAt: DateTime.now().toUtc(),
                  description: 'Closing transfer from ${widget.account.name}',
                ),
              );
      if (txRes.isFailure) {
        messenger.showSnackBar(
          SnackBar(content: Text(txRes.failureOrNull!.message)),
        );
        return false;
      }
      return true;
    }

    final adjRes =
        await ref.read(recordBalanceAdjustmentUseCaseProvider).execute(
              RecordBalanceAdjustmentCommand(
                accountId: widget.account.id,
                categoryId: null,
                actualBalanceMinor: 0,
                occurredAt: DateTime.now().toUtc(),
                description: 'Closing balance zero-out',
              ),
            );
    if (adjRes.isFailure) {
      messenger.showSnackBar(
        SnackBar(content: Text(adjRes.failureOrNull!.message)),
      );
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final impact = _impact;
    final targets = _candidateTargets();
    final fxTable = _readFxTable();

    final canSubmit = impact != null &&
        !_busy &&
        (impact.isEmptyAccount ||
            (_action == _AccountDeleteAction.archive &&
                !impact.hasOpenHoldings) ||
            (_action == _AccountDeleteAction.deleteAll &&
                _confirmedDestructive));

    final buttonLabel = impact == null
        ? 'Loading...'
        : impact.isEmptyAccount
            ? 'Delete Account'
            : _action == _AccountDeleteAction.archive
                ? (impact.hasCashBalance
                    ? 'Settle & Archive Account'
                    : 'Archive Account')
                : 'Delete Permanently';

    final isDestructiveBtn = impact != null &&
        (impact.isEmptyAccount || _action == _AccountDeleteAction.deleteAll);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.pageMargin,
        AppSpacing.md,
        AppSpacing.pageMargin,
        AppSpacing.lg + AppSpacing.sheetNavInset(context),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  widget.account.isArchived
                      ? 'Delete "${widget.account.name}"'
                      : 'Close or Delete "${widget.account.name}"',
                  style: AppTypography.headlineMd(color: colors.onSurface),
                ),
              ),
              IconButton(
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (_loadError != null)
            Text(_loadError!, style: AppTypography.bodySm(color: colors.loss))
          else if (impact == null)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            AccountImpactSummaryBox(account: widget.account, impact: impact),
            const SizedBox(height: AppSpacing.md),
            if (impact.isEmptyAccount)
              Text(
                impact.recurringStepCount > 0
                    ? 'No transactions or holdings found. Deleting permanently removes this account and pauses linked recurring rules.'
                    : 'This account has no transactions or holdings and can be safely deleted.',
                style: AppTypography.bodySm(color: colors.onSurfaceMuted),
              )
            else ...[
              if (!widget.account.isArchived) ...[
                LedgerSegmentedControl<_AccountDeleteAction>(
                  options: const [
                    LedgerSegmentOption(
                      value: _AccountDeleteAction.archive,
                      label: 'Archive (Safe)',
                    ),
                    LedgerSegmentOption(
                      value: _AccountDeleteAction.deleteAll,
                      label: 'Delete All',
                    ),
                  ],
                  selected: _action,
                  onChanged: (next) => setState(() => _action = next),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (_action == _AccountDeleteAction.archive)
                ArchiveBalanceSettleSection(
                  account: widget.account,
                  impact: impact,
                  candidateTargets: targets,
                  settleMethod: _settleMethod,
                  selectedTargetId: _selectedTargetId,
                  fxTable: fxTable,
                  onMethodChanged: (m) => setState(() => _settleMethod = m),
                  onTargetChanged: (id) =>
                      setState(() => _selectedTargetId = id),
                )
              else
                DestructiveDeleteSection(
                  impact: impact,
                  confirmed: _confirmedDestructive,
                  onConfirmChanged: (v) =>
                      setState(() => _confirmedDestructive = v),
                ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              style: isDestructiveBtn
                  ? FilledButton.styleFrom(
                      backgroundColor: colors.loss,
                      foregroundColor: colors.onLoss,
                    )
                  : null,
              onPressed: canSubmit ? _submit : null,
              child: Text(_busy ? 'Working...' : buttonLabel),
            ),
          ],
        ],
      ),
    );
  }
}
