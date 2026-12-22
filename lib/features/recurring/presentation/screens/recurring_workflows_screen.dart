import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_segmented_control.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/utils/category_tree_builder.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/domain/utils/recurrence_schedule.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/screens/recurring_builder_screen.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/widgets/clock_tamper_banner.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/widgets/pending_due_confirmation_sheet.dart';
import 'package:rational/rational.dart';

enum _WorkflowStatusFilter { all, active, paused }

class RecurringWorkflowsScreen extends ConsumerStatefulWidget {
  const RecurringWorkflowsScreen({super.key});

  @override
  ConsumerState<RecurringWorkflowsScreen> createState() =>
      _RecurringWorkflowsScreenState();
}

class _RecurringWorkflowsScreenState
    extends ConsumerState<RecurringWorkflowsScreen> {
  _WorkflowStatusFilter _filter = _WorkflowStatusFilter.all;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final workflowsAsync = ref.watch(recurringWorkflowsProvider);
    final dueList = ref.watch(pendingDueWorkflowsProvider);
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final fxTable = ref.watch(fxRateTableProvider);
    final accounts = ref
            .watch(accountsWithBalancesProvider)
            .valueOrNull
            ?.map((e) => e.account)
            .toList(growable: false) ??
        const <Account>[];
    final categories =
        ref.watch(allCategoriesProvider).valueOrNull ?? const <Category>[];
    final assets = ref.watch(allAssetsProvider).valueOrNull ?? const <Asset>[];

    final accountById = {for (final a in accounts) a.id: a};
    final catNames = buildCategoryPathLabels(categories, separator: ' / ');
    final assetById = {for (final a in assets) a.id: a};

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageMargin,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(
                  bottom: BorderSide(color: colors.outline, width: 1),
                ),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(AppRadius.regular),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.arrow_back,
                        size: 20,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Scheduled Records',
                      style: AppTypography.headlineMd(color: colors.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (dueList.isNotEmpty)
                    InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.full),
                      onTap: () => PendingDueConfirmationSheet.show(
                        context,
                        dueWorkflows: dueList,
                      ),
                      child: LedgerBadge(
                        label: '${dueList.length} Due',
                        variant: LedgerBadgeVariant.warning,
                        tabular: true,
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: workflowsAsync.when(
                skipLoadingOnReload: true,
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (err, _) => Center(
                  child: Text('Error loading recurring workflows: $err'),
                ),
                data: (allRules) {
                  final activeRules = allRules
                      .where((r) => r.isActive)
                      .toList(growable: false);
                  final pausedRules = allRules
                      .where((r) => !r.isActive)
                      .toList(growable: false);
                  final statusFiltered = switch (_filter) {
                    _WorkflowStatusFilter.all => allRules,
                    _WorkflowStatusFilter.active => activeRules,
                    _WorkflowStatusFilter.paused => pausedRules,
                  };
                  final normalizedQuery = _searchQuery.trim().toLowerCase();
                  final filtered = normalizedQuery.isEmpty
                      ? statusFiltered
                      : statusFiltered
                          .where(
                            (r) => r.title
                                .toLowerCase()
                                .contains(normalizedQuery),
                          )
                          .toList(growable: false);

                  final summary = _computeMonthlySummary(
                    activeRules: activeRules,
                    baseCurrency: baseCurrency,
                    fxTable: fxTable,
                    accountById: accountById,
                  );

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.lg,
                      AppSpacing.pageMargin,
                      AppSpacing.xl,
                    ),
                    children: [
                      const TrustedClockBannerConsumer(),
                      _RecurringSummaryCard(
                        baseCurrency: baseCurrency,
                        monthlyOutflowMinor: summary.monthlyOutflowMinor,
                        monthlyInflowMinor: summary.monthlyInflowMinor,
                        next7DaysCount: summary.next7DaysCount,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      LedgerSegmentedControl<_WorkflowStatusFilter>(
                        options: [
                          LedgerSegmentOption(
                            value: _WorkflowStatusFilter.all,
                            label: 'All (${allRules.length})',
                          ),
                          LedgerSegmentOption(
                            value: _WorkflowStatusFilter.active,
                            label: 'Active (${activeRules.length})',
                          ),
                          LedgerSegmentOption(
                            value: _WorkflowStatusFilter.paused,
                            label: 'Paused (${pausedRules.length})',
                          ),
                        ],
                        selected: _filter,
                        onChanged: (next) => setState(() => _filter = next),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextField(
                        controller: _searchCtrl,
                        onChanged: (val) => setState(() => _searchQuery = val),
                        decoration: InputDecoration(
                          hintText: 'Search recurring records...',
                          isDense: true,
                          prefixIcon: const Icon(Icons.search, size: 18),
                          suffixIcon: _searchQuery.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(Icons.close, size: 18),
                                  onPressed: () {
                                    _searchCtrl.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (filtered.isEmpty)
                        LedgerCard(
                          variant: LedgerCardVariant.sunken,
                          child: Text(
                            allRules.isEmpty
                                ? 'No recurring records scheduled yet. Tap "Schedule Recurring Record" below to automate bills, payday splits, or investments.'
                                : normalizedQuery.isNotEmpty
                                    ? 'No recurring records match "$_searchQuery".'
                                    : 'No workflows match this filter.',
                            style: AppTypography.bodySm(
                              color: colors.onSurfaceMuted,
                            ),
                          ),
                        )
                      else
                        for (final rule in filtered) ...[
                          _WorkflowRuleCard(
                            rule: rule,
                            accountById: accountById,
                            onToggleActive: (active) => ref
                                .read(recurringRepositoryProvider)
                                .setWorkflowActive(
                                  workflowId: rule.id,
                                  isActive: active,
                                ),
                            onTap: () => _openPreviewSheet(
                              rule: rule,
                              accountById: accountById,
                              catNames: catNames,
                              assetById: assetById,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                    ],
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.all(AppSpacing.pageMargin),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                border: Border(
                  top: BorderSide(color: colors.outline, width: 1),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const RecurringBuilderScreen(),
                      ),
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Schedule Recurring Record'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  ({int monthlyInflowMinor, int monthlyOutflowMinor, int next7DaysCount})
      _computeMonthlySummary({
    required List<RecurringWorkflow> activeRules,
    required String baseCurrency,
    required FxRateTable fxTable,
    required Map<String, Account> accountById,
  }) {
    var inflow = 0;
    var outflow = 0;
    var next7 = 0;
    final nowUtc = RecurrenceSchedule.normalizeUtcDate(DateTime.now());
    final in7Days = nowUtc.add(const Duration(days: 7));

    for (final rule in activeRules) {
      if (rule.nextRunAt != null && !rule.nextRunAt!.isAfter(in7Days)) {
        next7++;
      }

      final Rational multiplier = switch (rule.frequency) {
        RecurrenceFrequency.weekly => Rational.fromInt(
            (rule.weekdays.isEmpty ? 1 : rule.weekdays.length) * 52,
            12 * rule.intervalCount,
          ),
        RecurrenceFrequency.monthly =>
          Rational.fromInt(1, rule.intervalCount),
        RecurrenceFrequency.yearly =>
          Rational.fromInt(1, 12 * rule.intervalCount),
      };

      final resolved = RecurrenceSchedule.resolveStepAmountsMinor(rule.steps);
      for (final step in rule.steps) {
        if (step.stepType != WorkflowStepType.deposit &&
            step.stepType != WorkflowStepType.withdrawal) {
          continue;
        }
        final rawMinor = resolved[step.id] ?? step.amountMinor;
        final srcCurrency =
            accountById[step.accountId]?.currency ?? baseCurrency;
        final convMinor = fxTable
            .convertMinor(
              amountMinor: rawMinor,
              fromCurrency: srcCurrency,
              toCurrency: baseCurrency,
            )
            .amountMinor;
        final monthlyScaled =
            (Rational.fromInt(convMinor) * multiplier).round().toInt();
        if (step.stepType == WorkflowStepType.deposit) {
          inflow += monthlyScaled;
        } else {
          outflow += monthlyScaled;
        }
      }
    }

    return (
      monthlyInflowMinor: inflow,
      monthlyOutflowMinor: outflow,
      next7DaysCount: next7,
    );
  }

  Future<void> _openPreviewSheet({
    required RecurringWorkflow rule,
    required Map<String, Account> accountById,
    required Map<String, String> catNames,
    required Map<String, Asset> assetById,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetCtx) => _WorkflowPreviewSheet(
        rule: rule,
        accountById: accountById,
        catNames: catNames,
        assetById: assetById,
        onEdit: () {
          Navigator.pop(sheetCtx);
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => RecurringBuilderScreen(existingWorkflow: rule),
            ),
          );
        },
        onRunNow: () async {
          final res = await ref
              .read(executeRecurringWorkflowUseCaseProvider)
              .execute(workflowId: rule.id, advanceSchedule: true);
          if (!mounted) return;
          res.fold(
            onSuccess: (posted) {
              Navigator.pop(sheetCtx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Workflow executed — all ${posted.length} steps posted to ledger.',
                  ),
                ),
              );
            },
            onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(f.message)),
            ),
          );
        },
      ),
    );
  }
}

class _RecurringSummaryCard extends StatelessWidget {
  const _RecurringSummaryCard({
    required this.baseCurrency,
    required this.monthlyOutflowMinor,
    required this.monthlyInflowMinor,
    required this.next7DaysCount,
  });

  final String baseCurrency;
  final int monthlyOutflowMinor;
  final int monthlyInflowMinor;
  final int next7DaysCount;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return LedgerCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly Outflow',
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                ),
                const SizedBox(height: 2),
                MoneyText(
                  MoneyFormatter.formatMinorUnits(
                    -monthlyOutflowMinor,
                    baseCurrency,
                  ),
                  style: AppTypography.titleMd(
                    color: colors.loss,
                    tabular: true,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Monthly Inflow',
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                ),
                const SizedBox(height: 2),
                MoneyText(
                  MoneyFormatter.formatMinorUnits(
                    monthlyInflowMinor,
                    baseCurrency,
                    showPlusSign: true,
                  ),
                  style: AppTypography.titleMd(
                    color: colors.gain,
                    tabular: true,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Next 7 Days',
                style: AppTypography.labelSm(color: colors.onSurfaceMuted),
              ),
              const SizedBox(height: 2),
              Text(
                '$next7DaysCount ${next7DaysCount == 1 ? 'Rule' : 'Rules'}',
                style: AppTypography.titleMd(
                  color: colors.onSurface,
                  tabular: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WorkflowRuleCard extends StatelessWidget {
  const _WorkflowRuleCard({
    required this.rule,
    required this.accountById,
    required this.onToggleActive,
    required this.onTap,
  });

  final RecurringWorkflow rule;
  final Map<String, Account> accountById;
  final ValueChanged<bool> onToggleActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final scheduleLabel = RecurrenceSchedule.formatScheduleSummary(rule);
    final stepSummary = _stepSummaryText();
    final nextLabel = rule.nextRunAt == null
        ? 'Completed'
        : (rule.isActive
            ? 'Next: ${DateFormat('MMM d, y').format(rule.nextRunAt!.toLocal())}'
            : 'Paused · ${DateFormat('MMM d, y').format(rule.nextRunAt!.toLocal())}');

    return LedgerCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rule.title,
                      style: AppTypography.titleMd(color: colors.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      scheduleLabel,
                      style: AppTypography.bodySm(
                        color: colors.onSurfaceMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: rule.isActive,
                onChanged: onToggleActive,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              LedgerBadge(
                label: stepSummary,
                variant: LedgerBadgeVariant.neutral,
                tabular: true,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  nextLabel,
                  style: AppTypography.labelSm(
                    color: rule.lastError != null
                        ? colors.loss
                        : colors.onSurfaceMuted,
                    tabular: true,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                'View workflow',
                style: AppTypography.labelSm(color: colors.primary),
              ),
              Icon(
                Icons.chevron_right,
                size: 16,
                color: colors.primary,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _stepSummaryText() {
    if (rule.steps.length != 1) {
      return '${rule.steps.length} steps';
    }
    final s = rule.steps.single;
    final ccy = accountById[s.accountId]?.currency ?? 'IDR';
    return switch (s.stepType) {
      WorkflowStepType.assetBuy when s.assetBuyBasis == AssetBuyBasis.fixedUnits =>
        '1 step · ${s.units ?? Decimal.zero} units',
      WorkflowStepType.withdrawal =>
        '1 step · -${MoneyFormatter.formatMinorUnits(s.amountMinor, ccy)}',
      WorkflowStepType.deposit =>
        '1 step · +${MoneyFormatter.formatMinorUnits(s.amountMinor, ccy)}',
      _ => '1 step · ${MoneyFormatter.formatMinorUnits(s.amountMinor, ccy)}',
    };
  }
}

class _WorkflowPreviewSheet extends StatefulWidget {
  const _WorkflowPreviewSheet({
    required this.rule,
    required this.accountById,
    required this.catNames,
    required this.assetById,
    required this.onEdit,
    required this.onRunNow,
  });

  final RecurringWorkflow rule;
  final Map<String, Account> accountById;
  final Map<String, String> catNames;
  final Map<String, Asset> assetById;
  final VoidCallback onEdit;
  final Future<void> Function() onRunNow;

  @override
  State<_WorkflowPreviewSheet> createState() => _WorkflowPreviewSheetState();
}

class _WorkflowPreviewSheetState extends State<_WorkflowPreviewSheet> {
  bool _running = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final safePadding = MediaQuery.paddingOf(context);
    final rule = widget.rule;
    final resolved = RecurrenceSchedule.resolveStepAmountsMinor(rule.steps);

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
                      Text(
                        RecurrenceSchedule.formatScheduleSummary(rule),
                        style: AppTypography.labelSm(
                          color: colors.onSurfaceMuted,
                        ),
                      ),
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
            const SizedBox(height: AppSpacing.md),
            for (var i = 0; i < rule.steps.length; i++) ...[
              _buildStepPreviewRow(i, rule.steps[i], resolved),
              if (i < rule.steps.length - 1)
                const SizedBox(height: AppSpacing.xs),
            ],
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _running ? null : widget.onEdit,
                    child: const Text('Edit Workflow'),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    onPressed: _running
                        ? null
                        : () async {
                            setState(() => _running = true);
                            await widget.onRunNow();
                            if (mounted) setState(() => _running = false);
                          },
                    child: Text(_running ? 'Running...' : 'Run Now'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepPreviewRow(
    int index,
    RecurringWorkflowStep step,
    Map<String, int> resolvedAmounts,
  ) {
    final colors = context.appColors;
    final acc = widget.accountById[step.accountId];
    final ccy = acc?.currency ?? 'IDR';
    final minor = resolvedAmounts[step.id] ?? step.amountMinor;

    final (badgeText, variant, detailText) = switch (step.stepType) {
      WorkflowStepType.deposit => (
          '${index + 1}. Deposit',
          LedgerBadgeVariant.gain,
          '+${MoneyFormatter.formatMinorUnits(minor, ccy)} -> ${acc?.name ?? 'Account'}',
        ),
      WorkflowStepType.withdrawal => (
          '${index + 1}. Outflow',
          LedgerBadgeVariant.loss,
          '-${MoneyFormatter.formatMinorUnits(minor, ccy)} · ${acc?.name ?? ''} -> ${widget.catNames[step.categoryId] ?? ''}',
        ),
      WorkflowStepType.accountTransfer => (
          '${index + 1}. Transfer',
          LedgerBadgeVariant.primary,
          '${MoneyFormatter.formatMinorUnits(minor, ccy)} -> ${widget.accountById[step.toAccountId]?.name ?? ''}',
        ),
      WorkflowStepType.categoryReallocation => (
          '${index + 1}. Reallocate',
          LedgerBadgeVariant.primary,
          '${MoneyFormatter.formatMinorUnits(minor, ccy)} · ${widget.catNames[step.categoryId] ?? ''} -> ${widget.catNames[step.toCategoryId] ?? ''}',
        ),
      WorkflowStepType.assetBuy => (
          '${index + 1}. Buy Asset',
          LedgerBadgeVariant.primary,
          step.assetBuyBasis == AssetBuyBasis.fixedUnits
              ? '${widget.assetById[step.assetId]?.ticker ?? 'Asset'} · ${step.units ?? Decimal.zero} units'
              : '${widget.assetById[step.assetId]?.ticker ?? 'Asset'} · ${MoneyFormatter.formatMinorUnits(minor, ccy)}',
        ),
    };

    return LedgerCard(
      variant: LedgerCardVariant.sunken,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          LedgerBadge(label: badgeText, variant: variant),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              detailText,
              style: AppTypography.bodySm(color: colors.onSurface),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
