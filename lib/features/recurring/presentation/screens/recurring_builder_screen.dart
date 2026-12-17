import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_filter_pill.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_segmented_control.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/utils/category_tree_builder.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/widgets/workflow_step_editor_sheet.dart';

enum _EndCondition { never, untilDate, afterCount }

class RecurringBuilderScreen extends ConsumerStatefulWidget {
  const RecurringBuilderScreen({
    super.key,
    this.existingWorkflow,
  });

  final RecurringWorkflow? existingWorkflow;

  @override
  ConsumerState<RecurringBuilderScreen> createState() =>
      _RecurringBuilderScreenState();
}

class _RecurringBuilderScreenState
    extends ConsumerState<RecurringBuilderScreen> {
  static const List<(int day, String short)> _weekdayButtons = [
    (DateTime.monday, 'M'),
    (DateTime.tuesday, 'T'),
    (DateTime.wednesday, 'W'),
    (DateTime.thursday, 'T'),
    (DateTime.friday, 'F'),
    (DateTime.saturday, 'S'),
    (DateTime.sunday, 'S'),
  ];

  static const List<String> _monthNames = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  final _titleCtrl = TextEditingController();
  final _maxRunsCtrl = TextEditingController(text: '12');

  late RecurrenceFrequency _frequency;
  late int _intervalCount;
  late Set<int> _weekdays;
  late int _dayOfMonth; // 0 = Last day of month, 1..31 = exact day
  late int _monthOfYear;
  late DateTime _startDate;
  DateTime? _endDate;
  late _EndCondition _endCondition;
  late ExecutionBehavior _executionBehavior;
  late List<SaveRecurringWorkflowStepInput> _steps;

  bool _showAddStepTypes = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final ex = widget.existingWorkflow;
    final today = DateTime.now();
    if (ex != null) {
      _titleCtrl.text = ex.title;
      _frequency = ex.frequency;
      _intervalCount = ex.intervalCount;
      _weekdays = ex.weekdays.isEmpty
          ? {ex.startDate.weekday}
          : ex.weekdays.toSet();
      _dayOfMonth = ex.dayOfMonth ?? ex.startDate.day;
      _monthOfYear = ex.monthOfYear ?? ex.startDate.month;
      _startDate = ex.startDate.toLocal();
      _endDate = ex.endDate?.toLocal();
      if (ex.maxOccurrences != null) {
        _endCondition = _EndCondition.afterCount;
        _maxRunsCtrl.text = '${ex.maxOccurrences}';
      } else if (ex.endDate != null) {
        _endCondition = _EndCondition.untilDate;
      } else {
        _endCondition = _EndCondition.never;
      }
      _executionBehavior = ex.executionBehavior;
      _steps = ex.steps
          .map(
            (s) => SaveRecurringWorkflowStepInput(
              stepType: s.stepType,
              amountMode: s.amountMode,
              amountMinor: s.amountMinor,
              percentBps: s.percentBps,
              units: s.units,
              assetBuyBasis: s.assetBuyBasis,
              unitPriceOverride: s.unitPriceOverride,
              feeMinor: s.feeMinor,
              accountId: s.accountId,
              toAccountId: s.toAccountId,
              categoryId: s.categoryId,
              toCategoryId: s.toCategoryId,
              assetId: s.assetId,
              memo: s.memo,
            ),
          )
          .toList();
    } else {
      _frequency = RecurrenceFrequency.monthly;
      _intervalCount = 1;
      _weekdays = {today.weekday};
      _dayOfMonth = today.day;
      _monthOfYear = today.month;
      _startDate = DateTime(today.year, today.month, today.day);
      _executionBehavior = ExecutionBehavior.autoPostSilently;
      _endCondition = _EndCondition.never;
      _steps = [];
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _maxRunsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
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
                      widget.existingWorkflow == null
                          ? 'Workflow Builder'
                          : 'Edit Workflow',
                      style: AppTypography.headlineMd(color: colors.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  FilledButton(
                    onPressed: _busy ? null : _saveRule,
                    child: Text(_busy ? 'Saving...' : 'Save Rule'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                  AppSpacing.pageMargin,
                  AppSpacing.xl + AppSpacing.screenBottomInset(context),
                ),
                children: [
                  Text(
                    '1. Schedule & Trigger',
                    style: AppTypography.labelLg(color: colors.onSurfaceMuted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  LedgerCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _titleCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Workflow Title',
                            hintText: 'e.g. Monthly Payday Automation',
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Recurrence Frequency',
                          style: AppTypography.labelLg(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        LedgerSegmentedControl<RecurrenceFrequency>(
                          options: const [
                            LedgerSegmentOption(
                              value: RecurrenceFrequency.weekly,
                              label: 'Weekly',
                            ),
                            LedgerSegmentOption(
                              value: RecurrenceFrequency.monthly,
                              label: 'Monthly',
                            ),
                            LedgerSegmentOption(
                              value: RecurrenceFrequency.yearly,
                              label: 'Yearly',
                            ),
                          ],
                          selected: _frequency,
                          onChanged: (next) => setState(() {
                            _frequency = next;
                            _intervalCount = 1;
                          }),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _buildFrequencyOptions(colors),
                        const SizedBox(height: AppSpacing.md),
                        RecordDatePickerField(
                          label: 'Start Date',
                          selectedDate: _startDate,
                          onDateSelected: (d) =>
                              setState(() => _startDate = d),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'End / Occurrences',
                          style: AppTypography.labelLg(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        LedgerSegmentedControl<_EndCondition>(
                          options: const [
                            LedgerSegmentOption(
                              value: _EndCondition.never,
                              label: 'Never',
                            ),
                            LedgerSegmentOption(
                              value: _EndCondition.untilDate,
                              label: 'End Date',
                            ),
                            LedgerSegmentOption(
                              value: _EndCondition.afterCount,
                              label: 'Max Runs',
                            ),
                          ],
                          selected: _endCondition,
                          onChanged: (next) => setState(() {
                            _endCondition = next;
                            if (next == _EndCondition.untilDate &&
                                _endDate == null) {
                              _endDate = DateTime(
                                _startDate.year + 1,
                                _startDate.month,
                                _startDate.day,
                              );
                            }
                          }),
                        ),
                        if (_endCondition == _EndCondition.untilDate) ...[
                          const SizedBox(height: AppSpacing.sm),
                          RecordDatePickerField(
                            label: 'End Date',
                            selectedDate: _endDate ?? _startDate,
                            onDateSelected: (d) =>
                                setState(() => _endDate = d),
                          ),
                        ],
                        if (_endCondition == _EndCondition.afterCount) ...[
                          const SizedBox(height: AppSpacing.sm),
                          DecimalInputField(
                            controller: _maxRunsCtrl,
                            label: 'Total Occurrences',
                            allowDecimal: false,
                            hintText: 'e.g. 12',
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Execution Behavior',
                          style: AppTypography.labelLg(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        LedgerSegmentedControl<ExecutionBehavior>(
                          options: const [
                            LedgerSegmentOption(
                              value: ExecutionBehavior.autoPostSilently,
                              label: 'Auto-Post Silently',
                            ),
                            LedgerSegmentOption(
                              value: ExecutionBehavior.askConfirmation,
                              label: 'Ask Confirmation',
                            ),
                          ],
                          selected: _executionBehavior,
                          onChanged: (next) =>
                              setState(() => _executionBehavior = next),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          _executionBehavior == ExecutionBehavior.askConfirmation
                              ? 'Queues as Due so you can review or adjust amounts before posting.'
                              : 'Automatically posts all steps to your ledger on due dates.',
                          style: AppTypography.bodySm(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '2. Action Pipeline (Atomic Batch)',
                          style: AppTypography.labelLg(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                      ),
                      LedgerBadge(
                        label:
                            '${_steps.length} ${_steps.length == 1 ? 'step' : 'steps'}',
                        variant: LedgerBadgeVariant.neutral,
                        tabular: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (_steps.isEmpty)
                    LedgerCard(
                      variant: LedgerCardVariant.sunken,
                      child: Text(
                        'No steps yet. Add one or more actions (Deposit, Withdrawal, Account Transfer, or Recurring Asset Buy) to run together atomically.',
                        style: AppTypography.bodySm(
                          color: colors.onSurfaceMuted,
                        ),
                      ),
                    )
                  else
                    for (var i = 0; i < _steps.length; i++) ...[
                      _PipelineStepCard(
                        index: i,
                        totalCount: _steps.length,
                        step: _steps[i],
                        accountById: accountById,
                        catNames: catNames,
                        assetById: assetById,
                        onEdit: () => _editStep(
                          i,
                          accounts: accounts,
                          categories: categories,
                          assets: assets,
                        ),
                        onMoveUp: i > 0 ? () => _moveStep(i, i - 1) : null,
                        onMoveDown: i < _steps.length - 1
                            ? () => _moveStep(i, i + 1)
                            : null,
                        onDelete: () => setState(() => _steps.removeAt(i)),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                    ],
                  OutlinedButton.icon(
                    onPressed: () => setState(
                      () => _showAddStepTypes = !_showAddStepTypes,
                    ),
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('Add Action Step'),
                  ),
                  if (_showAddStepTypes) ...[
                    const SizedBox(height: AppSpacing.sm),
                    LedgerCard(
                      variant: LedgerCardVariant.sunken,
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Select Step Action Type',
                            style: AppTypography.labelLg(
                              color: colors.onSurfaceMuted,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              for (final entry in const [
                                (WorkflowStepType.deposit, 'Deposit'),
                                (WorkflowStepType.withdrawal, 'Withdrawal'),
                                (
                                  WorkflowStepType.accountTransfer,
                                  'Account Transfer',
                                ),
                                (
                                  WorkflowStepType.assetBuy,
                                  'Recurring Asset Buy',
                                ),
                              ])
                                LedgerFilterPill(
                                  label: entry.$2,
                                  selected: false,
                                  onTap: () => _addStep(
                                    initialType: entry.$1,
                                    accounts: accounts,
                                    categories: categories,
                                    assets: assets,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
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
                  if (widget.existingWorkflow != null) ...[
                    const SizedBox(height: AppSpacing.section),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: colors.loss,
                      ),
                      onPressed: _busy ? null : _deleteRule,
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Delete Workflow'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFrequencyOptions(AppColors colors) {
    switch (_frequency) {
      case RecurrenceFrequency.weekly:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final entry in _weekdayButtons)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.regular),
                        onTap: () => setState(() {
                          if (_weekdays.contains(entry.$1)) {
                            if (_weekdays.length > 1) {
                              _weekdays.remove(entry.$1);
                            }
                          } else {
                            _weekdays.add(entry.$1);
                          }
                        }),
                        child: Container(
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: _weekdays.contains(entry.$1)
                                ? colors.primary
                                : colors.surfaceSunken,
                            borderRadius:
                                BorderRadius.circular(AppRadius.regular),
                            border: Border.all(
                              color: _weekdays.contains(entry.$1)
                                  ? colors.primary
                                  : colors.outline,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            entry.$2,
                            style: AppTypography.labelLg(
                              color: _weekdays.contains(entry.$1)
                                  ? colors.onPrimary
                                  : colors.onSurfaceMuted,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<int>(
              initialValue: _intervalCount,
              decoration: const InputDecoration(labelText: 'Interval'),
              items: [
                for (final n in const [1, 2, 3, 4])
                  DropdownMenuItem(
                    value: n,
                    child: Text(n == 1 ? 'Every 1 week' : 'Every $n weeks'),
                  ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _intervalCount = v);
              },
            ),
          ],
        );

      case RecurrenceFrequency.monthly:
        return Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _dayOfMonth,
                decoration: const InputDecoration(labelText: 'Day of Month'),
                items: [
                  const DropdownMenuItem(
                    value: 0,
                    child: Text('Last day'),
                  ),
                  for (var d = 1; d <= 31; d++)
                    DropdownMenuItem(value: d, child: Text('Day $d')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _dayOfMonth = v);
                },
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: DropdownButtonFormField<int>(
                initialValue: _intervalCount,
                decoration: const InputDecoration(labelText: 'Interval'),
                items: [
                  for (final n in const [1, 2, 3, 6])
                    DropdownMenuItem(
                      value: n,
                      child: Text(
                        n == 1 ? 'Every 1 month' : 'Every $n months',
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _intervalCount = v);
                },
              ),
            ),
          ],
        );

      case RecurrenceFrequency.yearly:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _monthOfYear,
                    decoration: const InputDecoration(labelText: 'Month'),
                    items: [
                      for (var m = 1; m <= 12; m++)
                        DropdownMenuItem(
                          value: m,
                          child: Text(_monthNames[m - 1]),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _monthOfYear = v);
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: _dayOfMonth,
                    decoration: const InputDecoration(labelText: 'Day'),
                    items: [
                      const DropdownMenuItem(
                        value: 0,
                        child: Text('Last day'),
                      ),
                      for (var d = 1; d <= 31; d++)
                        DropdownMenuItem(value: d, child: Text('Day $d')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _dayOfMonth = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<int>(
              initialValue: _intervalCount,
              decoration: const InputDecoration(labelText: 'Interval'),
              items: [
                for (final n in const [1, 2, 3, 5])
                  DropdownMenuItem(
                    value: n,
                    child: Text(n == 1 ? 'Every 1 year' : 'Every $n years'),
                  ),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _intervalCount = v);
              },
            ),
          ],
        );
    }
  }

  Future<void> _addStep({
    required WorkflowStepType initialType,
    required List<Account> accounts,
    required List<Category> categories,
    required List<Asset> assets,
  }) async {
    setState(() => _showAddStepTypes = false);
    final created = await WorkflowStepEditorSheet.show(
      context,
      stepIndex: _steps.length,
      accounts: accounts,
      categories: categories,
      assets: assets,
      initialStepType: initialType,
    );
    if (created != null && mounted) {
      setState(() {
        _steps.add(created);
        _error = null;
      });
    }
  }

  Future<void> _editStep(
    int index, {
    required List<Account> accounts,
    required List<Category> categories,
    required List<Asset> assets,
  }) async {
    final updated = await WorkflowStepEditorSheet.show(
      context,
      stepIndex: index,
      accounts: accounts,
      categories: categories,
      assets: assets,
      initialStep: _steps[index],
    );
    if (updated != null && mounted) {
      setState(() {
        _steps[index] = updated;
        _error = null;
      });
    }
  }

  void _moveStep(int fromIndex, int toIndex) {
    setState(() {
      final item = _steps.removeAt(fromIndex);
      _steps.insert(toIndex, item);
    });
  }

  Future<void> _saveRule() async {
    int? maxRuns;
    DateTime? endDate;
    if (_endCondition == _EndCondition.afterCount) {
      maxRuns = int.tryParse(_maxRunsCtrl.text.trim());
      if (maxRuns == null || maxRuns <= 0) {
        setState(() => _error = 'Enter a valid positive number of max runs.');
        return;
      }
    } else if (_endCondition == _EndCondition.untilDate) {
      endDate = _endDate ?? _startDate;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    final cmd = SaveRecurringWorkflowCommand(
      existingId: widget.existingWorkflow?.id,
      title: _titleCtrl.text.trim(),
      isActive: widget.existingWorkflow?.isActive ?? true,
      frequency: _frequency,
      intervalCount: _intervalCount,
      weekdays: _frequency == RecurrenceFrequency.weekly
          ? _weekdays.toList(growable: false)
          : const [],
      dayOfMonth: _frequency == RecurrenceFrequency.weekly ? null : _dayOfMonth,
      monthOfYear:
          _frequency == RecurrenceFrequency.yearly ? _monthOfYear : null,
      startDate: _startDate,
      endDate: endDate,
      maxOccurrences: maxRuns,
      executionBehavior: _executionBehavior,
      steps: _steps,
    );

    final res = await ref.read(saveRecurringWorkflowUseCaseProvider).execute(cmd);
    if (!mounted) return;
    setState(() => _busy = false);

    res.fold(
      onSuccess: (saved) {
        final nextMsg = saved.nextRunAt == null
            ? 'No future runs scheduled'
            : 'Next: ${DateFormat('MMM d, y').format(saved.nextRunAt!.toLocal())}';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved "${saved.title}" · $nextMsg')),
        );
        Navigator.of(context).pop(saved);
      },
      onFailure: (f) => setState(() => _error = f.message),
    );
  }

  Future<void> _deleteRule() async {
    final wf = widget.existingWorkflow;
    if (wf == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Workflow?'),
        content: Text(
          'Stop future runs for "${wf.title}"? Past posted records remain in your ledger.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    final res =
        await ref.read(recurringRepositoryProvider).deleteWorkflow(wf.id);
    if (!mounted) return;
    setState(() => _busy = false);
    res.fold(
      onSuccess: (_) => Navigator.of(context).pop(),
      onFailure: (f) => setState(() => _error = f.message),
    );
  }
}

class _PipelineStepCard extends StatelessWidget {
  const _PipelineStepCard({
    required this.index,
    required this.totalCount,
    required this.step,
    required this.accountById,
    required this.catNames,
    required this.assetById,
    required this.onEdit,
    this.onMoveUp,
    this.onMoveDown,
    required this.onDelete,
  });

  final int index;
  final int totalCount;
  final SaveRecurringWorkflowStepInput step;
  final Map<String, Account> accountById;
  final Map<String, String> catNames;
  final Map<String, Asset> assetById;
  final VoidCallback onEdit;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final acc = accountById[step.accountId];
    final currency = acc?.currency ?? 'IDR';

    final typeTitle = switch (step.stepType) {
      WorkflowStepType.deposit => 'Deposit',
      WorkflowStepType.withdrawal => 'Withdrawal',
      WorkflowStepType.accountTransfer => 'Account Transfer',
      WorkflowStepType.categoryReallocation => 'Reallocation',
      WorkflowStepType.assetBuy => 'Asset Buy',
    };

    final amountLabel = switch (step.stepType) {
      WorkflowStepType.assetBuy
          when step.assetBuyBasis == AssetBuyBasis.fixedUnits =>
        '${step.units ?? Decimal.zero} units',
      WorkflowStepType.deposit =>
        '+${MoneyFormatter.formatMinorUnits(step.amountMinor, currency)}',
      WorkflowStepType.withdrawal =>
        '-${MoneyFormatter.formatMinorUnits(step.amountMinor, currency)}',
      _ => MoneyFormatter.formatMinorUnits(step.amountMinor, currency),
    };

    final routeLine = switch (step.stepType) {
      WorkflowStepType.deposit => 'Target: ${acc?.name ?? 'Account'}',
      WorkflowStepType.withdrawal =>
        '${acc?.name ?? 'Account'} -> ${catNames[step.categoryId] ?? 'Category'}',
      WorkflowStepType.accountTransfer =>
        '${acc?.name ?? 'From'} -> ${accountById[step.toAccountId]?.name ?? 'To'}',
      WorkflowStepType.categoryReallocation =>
        '${acc?.name ?? 'Account'}: ${catNames[step.categoryId] ?? ''} -> ${catNames[step.toCategoryId] ?? ''}',
      WorkflowStepType.assetBuy =>
        '${assetById[step.assetId]?.ticker ?? 'Asset'} · ${acc?.name ?? 'Account'}',
    };

    return LedgerCard(
      onTap: onEdit,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              if (onMoveUp != null)
                InkWell(
                  onTap: onMoveUp,
                  child: Icon(
                    Icons.keyboard_arrow_up,
                    size: 18,
                    color: colors.onSurfaceMuted,
                  ),
                ),
              Icon(
                Icons.drag_indicator,
                size: 18,
                color: colors.outlineStrong,
              ),
              if (onMoveDown != null)
                InkWell(
                  onTap: onMoveDown,
                  child: Icon(
                    Icons.keyboard_arrow_down,
                    size: 18,
                    color: colors.onSurfaceMuted,
                  ),
                ),
            ],
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LedgerBadge(
                      label: 'Step ${index + 1} · $typeTitle',
                      variant: switch (step.stepType) {
                        WorkflowStepType.deposit => LedgerBadgeVariant.gain,
                        WorkflowStepType.withdrawal => LedgerBadgeVariant.loss,
                        _ => LedgerBadgeVariant.primary,
                      },
                    ),
                    const Spacer(),
                    Text(
                      amountLabel,
                      style: AppTypography.bodyMd(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  routeLine,
                  style: AppTypography.bodySm(color: colors.onSurfaceMuted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onDelete,
            icon: Icon(Icons.delete_outline, size: 18, color: colors.loss),
          ),
        ],
      ),
    );
  }
}
