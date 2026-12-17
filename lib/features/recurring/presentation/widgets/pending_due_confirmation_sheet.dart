import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/utils/category_tree_builder.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/domain/utils/recurrence_schedule.dart';

/// Modal confirmation sheet for reviewing and adjusting due recurring batches
/// before posting all steps atomically (`Approve & Post All Steps` / `Skip`).
class PendingDueConfirmationSheet extends ConsumerStatefulWidget {
  const PendingDueConfirmationSheet({
    super.key,
    required this.dueWorkflows,
  });

  final List<RecurringWorkflow> dueWorkflows;

  static Future<void> show(
    BuildContext context, {
    required List<RecurringWorkflow> dueWorkflows,
  }) {
    if (dueWorkflows.isEmpty) return Future.value();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => PendingDueConfirmationSheet(dueWorkflows: dueWorkflows),
    );
  }

  @override
  ConsumerState<PendingDueConfirmationSheet> createState() =>
      _PendingDueConfirmationSheetState();
}

class _PendingDueConfirmationSheetState
    extends ConsumerState<PendingDueConfirmationSheet> {
  int _index = 0;
  bool _busy = false;
  String? _error;
  final Map<String, TextEditingController> _amountCtrls = {};

  RecurringWorkflow get _current =>
      widget.dueWorkflows[_index.clamp(0, widget.dueWorkflows.length - 1)];

  @override
  void initState() {
    super.initState();
    _initControllersForCurrent();
  }

  @override
  void dispose() {
    for (final c in _amountCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _initControllersForCurrent() {
    for (final c in _amountCtrls.values) {
      c.dispose();
    }
    _amountCtrls.clear();

    final accounts =
        ref.read(accountsWithBalancesProvider).valueOrNull ??
            const <AccountWithBalance>[];
    final byAccount = {for (final a in accounts) a.account.id: a.account};
    final resolved = RecurrenceSchedule.resolveStepAmountsMinor(_current.steps);

    for (final step in _current.steps) {
      final isFixedUnits = step.stepType == WorkflowStepType.assetBuy &&
          step.assetBuyBasis == AssetBuyBasis.fixedUnits;
      if (isFixedUnits) {
        _amountCtrls[step.id] = TextEditingController(
          text: (step.units ?? Decimal.zero).toString(),
        );
      } else {
        final currency = byAccount[step.accountId]?.currency ?? 'IDR';
        final minor = resolved[step.id] ?? step.amountMinor;
        _amountCtrls[step.id] = TextEditingController(
          text: MoneyFormatter.formatEditableMinorUnits(minor, currency),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final safePadding = MediaQuery.paddingOf(context);
    final accounts =
        ref.watch(accountsWithBalancesProvider).valueOrNull ??
            const <AccountWithBalance>[];
    final categories =
        ref.watch(allCategoriesProvider).valueOrNull ?? const <Category>[];
    final assets = ref.watch(allAssetsProvider).valueOrNull ?? const <Asset>[];

    final accountById = {for (final a in accounts) a.account.id: a.account};
    final currencyByAccountId = {
      for (final a in accounts) a.account.id: a.account.currency,
    };
    final catNames = buildCategoryPathLabels(categories, separator: ' / ');
    final assetById = {for (final a in assets) a.id: a};

    final rule = _current;
    final dueDate = rule.nextRunAt ?? DateTime.now().toUtc();
    final dueLabel = DateFormat('MMM d').format(dueDate.toLocal());

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.pageMargin + safePadding.left,
        right: AppSpacing.pageMargin + safePadding.right,
        top: AppSpacing.lg,
        bottom: AppSpacing.sheetBottomInset(context) + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          LedgerBadge(
                            label: 'Due · $dueLabel',
                            variant: LedgerBadgeVariant.warning,
                          ),
                          if (widget.dueWorkflows.length > 1)
                            LedgerBadge(
                              label:
                                  '${_index + 1} of ${widget.dueWorkflows.length}',
                              variant: LedgerBadgeVariant.neutral,
                              tabular: true,
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        rule.title,
                        style: AppTypography.headlineMd(color: colors.onSurface),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 18),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Review and adjust any step amount before posting this atomic batch to your ledger.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
            if (rule.lastError != null && rule.lastError!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              LedgerCard(
                variant: LedgerCardVariant.sunken,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  'Last auto-run note: ${rule.lastError!}',
                  style: AppTypography.bodySm(color: colors.warning),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < rule.steps.length; i++) ...[
              _EditableConfirmationStepCard(
                index: i,
                step: rule.steps[i],
                controller: _amountCtrls[rule.steps[i].id]!,
                currency: accountById[rule.steps[i].accountId]?.currency ?? 'IDR',
                subtitle: _stepSubtitle(
                  rule.steps[i],
                  accountById: accountById,
                  catNames: catNames,
                  assetById: assetById,
                ),
                onChanged: (_) {},
              ),
              if (i < rule.steps.length - 1)
                const SizedBox(height: AppSpacing.sm),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              LedgerCard(
                variant: LedgerCardVariant.sunken,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  _error!,
                  style: AppTypography.bodySm(color: colors.loss),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _busy ? null : () => _approve(currencyByAccountId),
              child: Text(
                _busy ? 'Posting...' : 'Approve & Post All Steps',
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            OutlinedButton(
              onPressed: _busy ? null : _skip,
              child: const Text('Skip This Occurrence'),
            ),
          ],
        ),
      ),
    );
  }

  String _stepSubtitle(
    RecurringWorkflowStep s, {
    required Map<String, Account> accountById,
    required Map<String, String> catNames,
    required Map<String, Asset> assetById,
  }) {
    final acc = accountById[s.accountId]?.name ?? s.accountId ?? 'Account';
    final toAcc = accountById[s.toAccountId]?.name ?? s.toAccountId ?? '';
    return switch (s.stepType) {
      WorkflowStepType.deposit => 'Inflow -> $acc',
      WorkflowStepType.withdrawal =>
        '$acc -> ${catNames[s.categoryId] ?? 'Category'}',
      WorkflowStepType.accountTransfer => '$acc -> $toAcc',
      WorkflowStepType.categoryReallocation =>
        '$acc · ${catNames[s.categoryId] ?? ''} -> ${catNames[s.toCategoryId] ?? ''}',
      WorkflowStepType.assetBuy =>
        '${assetById[s.assetId]?.ticker ?? 'Asset'} · $acc',
    };
  }

  Future<void> _approve(Map<String, String> currencyByAccountId) async {
    final overrides = <String, WorkflowStepExecutionOverride>{};
    for (final step in _current.steps) {
      final raw = _amountCtrls[step.id]?.text.trim() ?? '';
      final isFixedUnits = step.stepType == WorkflowStepType.assetBuy &&
          step.assetBuyBasis == AssetBuyBasis.fixedUnits;
      if (isFixedUnits) {
        final u = MoneyFormatter.parseDecimalInput(raw);
        if (u == null || u <= Decimal.zero) {
          setState(
            () => _error =
                'Enter valid units (> 0) for step ${step.sortOrder + 1}.',
          );
          return;
        }
        overrides[step.id] = WorkflowStepExecutionOverride(units: u);
      } else {
        final ccy = currencyByAccountId[step.accountId] ?? 'IDR';
        final d = MoneyFormatter.parseDecimalInput(raw, currencyCode: ccy);
        if (d == null || d <= Decimal.zero) {
          setState(
            () => _error =
                'Enter a valid amount (> 0) for step ${step.sortOrder + 1}.',
          );
          return;
        }
        final minor = DecimalMath.decimalToMinorUnits(d, ccy);
        overrides[step.id] = WorkflowStepExecutionOverride(amountMinor: minor);
      }
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await ref.read(executeRecurringWorkflowUseCaseProvider).execute(
          workflowId: _current.id,
          occurrenceDateUtc: _current.nextRunAt,
          overrides: overrides,
          advanceSchedule: true,
        );
    if (!mounted) return;
    setState(() => _busy = false);

    res.fold(
      onSuccess: (posted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'All ${posted.length} steps posted atomically to your ledger.',
            ),
          ),
        );
        _advanceOrClose();
      },
      onFailure: (f) => setState(() => _error = f.message),
    );
  }

  Future<void> _skip() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final res =
        await ref.read(recurringRepositoryProvider).skipNextOccurrence(_current.id);
    if (!mounted) return;
    setState(() => _busy = false);

    res.fold(
      onSuccess: (updated) {
        final nextStr = updated.nextRunAt == null
            ? 'schedule complete'
            : DateFormat('MMM d, y').format(updated.nextRunAt!.toLocal());
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Skipped occurrence. Next run: $nextStr.')),
        );
        _advanceOrClose();
      },
      onFailure: (f) => setState(() => _error = f.message),
    );
  }

  void _advanceOrClose() {
    if (_index < widget.dueWorkflows.length - 1) {
      setState(() {
        _index++;
        _initControllersForCurrent();
      });
    } else {
      Navigator.pop(context);
    }
  }
}

class _EditableConfirmationStepCard extends StatelessWidget {
  const _EditableConfirmationStepCard({
    required this.index,
    required this.step,
    required this.controller,
    required this.currency,
    required this.subtitle,
    required this.onChanged,
  });

  final int index;
  final RecurringWorkflowStep step;
  final TextEditingController controller;
  final String currency;
  final String subtitle;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isFixedUnits = step.stepType == WorkflowStepType.assetBuy &&
        step.assetBuyBasis == AssetBuyBasis.fixedUnits;
    final stepTitle = switch (step.stepType) {
      WorkflowStepType.deposit => '${index + 1}. Deposit',
      WorkflowStepType.withdrawal => '${index + 1}. Outflow',
      WorkflowStepType.accountTransfer => '${index + 1}. Transfer',
      WorkflowStepType.categoryReallocation => '${index + 1}. Reallocation',
      WorkflowStepType.assetBuy => '${index + 1}. Buy Asset',
    };
    final badgeVariant = switch (step.stepType) {
      WorkflowStepType.deposit => LedgerBadgeVariant.gain,
      WorkflowStepType.withdrawal => LedgerBadgeVariant.loss,
      _ => LedgerBadgeVariant.primary,
    };

    return LedgerCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              LedgerBadge(label: stepTitle, variant: badgeVariant),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  subtitle,
                  style: AppTypography.bodySm(color: colors.onSurfaceMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (step.feeMinor > 0)
                Text(
                  'Fee ${MoneyFormatter.formatMinorUnits(step.feeMinor, currency)}',
                  style: AppTypography.labelSm(
                    color: colors.onSurfaceMuted,
                    tabular: true,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          DecimalInputField(
            controller: controller,
            label: isFixedUnits ? 'Units' : 'Amount',
            currencyPrefix: isFixedUnits ? null : currency,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
