import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/account_icons.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/app_tab_header.dart';
import 'package:moneymanager_mobile/core/theme/widgets/converted_money_text.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_filter_pill.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/theme/widgets/workspace_drawer.dart';
import 'package:moneymanager_mobile/core/utils/currency_input_formatter.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/accounts/presentation/widgets/account_asset_dialogs.dart';
import 'package:moneymanager_mobile/features/accounts/presentation/widgets/account_delete_sheet.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';
import 'package:moneymanager_mobile/features/settings/presentation/screens/settings_screen.dart';

class AccountsAndToolsScreen extends ConsumerWidget {
  const AccountsAndToolsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final filter = ref.watch(accountsFilterProvider);
    final workspace = ref.watch(activeWorkspaceProvider);
    final accountsAsync = filter == AccountsFilter.archived
        ? ref.watch(archivedAccountsWithBalancesProvider)
        : ref.watch(accountsWithBalancesProvider);
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final fxRates =
        ref.watch(allFxRatesProvider).valueOrNull ?? const <FxRate>[];

    final fxTable = FxRateTable(
      fxRates
          .map(
            (r) => (
              base: r.baseCurrency,
              quote: r.quoteCurrency,
              rate: r.rate,
            ),
          )
          .toList(growable: false),
    );

    final hasRootDrawer = WorkspaceDrawerHost.hasHost(context);

    return Scaffold(
      drawer: hasRootDrawer
          ? null
          : WorkspaceDrawer(
              selectedWorkspace: workspace,
              onSelectWorkspace: (next) => switchWorkspace(ref, next),
            ),
      body: Builder(
        builder: (drawerCtx) => SafeArea(
          bottom: false,
          child: Column(
            children: [
              AppTabHeader(
                title: 'Accounts',
                baseCurrency: baseCurrency,
                workspaceLabel: workspace.label,
                onOpenWorkspaceDrawer: () =>
                    WorkspaceDrawerHost.open(drawerCtx),
                onSelectCurrency: (next) => setBaseCurrencyAndSync(ref, next),
                onOpenSettings: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsScreen(),
                  ),
                ),
              actions: [
                AppHeaderIconButton(
                  icon: Icons.add_card_outlined,
                  tooltip: 'Add Account',
                  onTap: () => showCreateAccountDialog(context, ref),
                ),
              ],
              bottom: SizedBox(
                height: 54,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        LedgerFilterPill(
                          label: 'All',
                          selected: filter == AccountsFilter.all,
                          onTap: () => ref
                              .read(accountsFilterProvider.notifier)
                              .state = AccountsFilter.all,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        LedgerFilterPill(
                          label: 'Daily Accounts',
                          selected: filter == AccountsFilter.daily,
                          onTap: () => ref
                              .read(accountsFilterProvider.notifier)
                              .state = AccountsFilter.daily,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        LedgerFilterPill(
                          label: 'Investment Accounts',
                          selected: filter == AccountsFilter.investment,
                          onTap: () => ref
                              .read(accountsFilterProvider.notifier)
                              .state = AccountsFilter.investment,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        LedgerFilterPill(
                          label: 'Archived',
                          selected: filter == AccountsFilter.archived,
                          onTap: () => ref
                              .read(accountsFilterProvider.notifier)
                              .state = AccountsFilter.archived,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                  AppSpacing.pageMargin,
                  AppSpacing.xl,
                ),
                children: [
                  accountsAsync.when(
                    skipLoadingOnReload: true,
                    loading: () => const Center(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.xl),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                    error: (e, _) => LedgerCard(
                      child: Text(
                        'Error loading accounts: $e',
                        style: AppTypography.bodySm(color: colors.loss),
                      ),
                    ),
                    data: (allItems) {
                      final items = switch (filter) {
                        AccountsFilter.all => allItems,
                        AccountsFilter.daily => allItems
                            .where(
                              (e) => e.account.accountType == AccountType.daily,
                            )
                            .toList(growable: false),
                        AccountsFilter.investment => allItems
                            .where(
                              (e) =>
                                  e.account.accountType ==
                                  AccountType.investment,
                            )
                            .toList(growable: false),
                        AccountsFilter.archived => allItems,
                      };
                      if (items.isEmpty) {
                        return LedgerCard(
                          child: Text(
                            filter == AccountsFilter.archived
                                ? 'No archived accounts.'
                                : 'No matching accounts yet. Tap + above to add a Daily or Investment account.',
                            style: AppTypography.bodySm(
                              color: colors.onSurfaceMuted,
                            ),
                          ),
                        );
                      }

                      final grouped = <AccountType, List<AccountWithBalance>>{};
                      for (final item in items) {
                        grouped
                            .putIfAbsent(item.account.accountType, () => [])
                            .add(item);
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: grouped.entries.map((entry) {
                          final type = entry.key;
                          final groupItems = entry.value;
                          final groupLabel = type == AccountType.daily
                              ? 'Daily Accounts'
                              : 'Investment Accounts';
                          final sectionTotalBase = groupItems.fold<int>(0, (
                            acc,
                            item,
                          ) {
                            final rawMinor = type == AccountType.investment
                                ? item.totalValueMinor
                                : item.cashBalanceMinor;
                            return acc +
                                fxTable
                                    .convertMinor(
                                      amountMinor: rawMinor,
                                      fromCurrency: item.account.currency,
                                      toCurrency: baseCurrency,
                                    )
                                    .amountMinor;
                          });

                          return Padding(
                            padding: const EdgeInsets.only(
                              bottom: AppSpacing.section,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.xs,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        groupLabel,
                                        style: AppTypography.labelLg(
                                          color: colors.onSurfaceMuted,
                                        ),
                                      ),
                                      MoneyText(
                                        MoneyFormatter.formatMinorUnits(
                                          sectionTotalBase,
                                          baseCurrency,
                                        ),
                                        style: AppTypography.titleMd(
                                          color: colors.onSurface,
                                          tabular: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                for (var i = 0; i < groupItems.length; i++) ...[
                                  if (i > 0)
                                    const SizedBox(height: AppSpacing.sm),
                                  _AccountReconcileCard(
                                    item: groupItems[i],
                                    baseCurrency: baseCurrency,
                                    fxTable: fxTable,
                                  ),
                                ],
                              ],
                            ),
                          );
                        }).toList(growable: false),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _AccountReconcileCard extends ConsumerStatefulWidget {
  const _AccountReconcileCard({
    required this.item,
    required this.baseCurrency,
    required this.fxTable,
  });

  final AccountWithBalance item;
  final String baseCurrency;
  final FxRateTable fxTable;

  @override
  ConsumerState<_AccountReconcileCard> createState() =>
      _AccountReconcileCardState();
}

class _AccountReconcileCardState extends ConsumerState<_AccountReconcileCard> {
  bool _expanded = false;
  bool _busy = false;
  final _balanceCtrl = TextEditingController();

  @override
  void dispose() {
    _balanceCtrl.dispose();
    super.dispose();
  }

  void _openDrawer() {
    setState(() {
      _expanded = true;
      _balanceCtrl.text = MoneyFormatter.formatEditableMinorUnits(
        widget.item.cashBalanceMinor,
        widget.item.account.currency,
      );
    });
  }

  int? _previewDeltaMinor() {
    final dec = MoneyFormatter.parseDecimalInput(
      _balanceCtrl.text,
      currencyCode: widget.item.account.currency,
    );
    if (dec == null) return null;
    final actualMinor = DecimalMath.decimalToMinorUnits(
      dec,
      widget.item.account.currency,
    );
    return actualMinor - widget.item.cashBalanceMinor;
  }

  Future<void> _postAdjustment() async {
    final dec = MoneyFormatter.parseDecimalInput(
      _balanceCtrl.text,
      currencyCode: widget.item.account.currency,
    );
    if (dec == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid verified balance.')),
      );
      return;
    }
    final actualMinor = DecimalMath.decimalToMinorUnits(
      dec,
      widget.item.account.currency,
    );
    setState(() => _busy = true);
    try {
      final res =
          await ref.read(recordBalanceAdjustmentUseCaseProvider).execute(
                RecordBalanceAdjustmentCommand(
                  accountId: widget.item.account.id,
                  categoryId: null,
                  actualBalanceMinor: actualMinor,
                  occurredAt: DateTime.now().toUtc(),
                  description: 'Account reconciliation',
                ),
              );
      if (!mounted) return;
      res.fold(
        onSuccess: (tx) {
          setState(() => _expanded = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                tx == null
                    ? 'Balance already matches.'
                    : 'Reconciliation adjustment posted.',
              ),
            ),
          );
        },
        onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(f.message)),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final acc = widget.item.account;
    final isInvestment = acc.accountType == AccountType.investment;
    final delta = _expanded ? _previewDeltaMinor() : null;

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Icon(
                          resolveAccountSubtypeIcon(acc.subtype.dbValue),
                          size: 16,
                          color: colors.onSurfaceMuted,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            acc.name,
                            style: AppTypography.titleMd(color: colors.onSurface),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        LedgerBadge(
                          label: acc.currency,
                          variant: LedgerBadgeVariant.neutral,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      acc.subtype.label,
                      style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isInvestment ? 'Total Value' : 'Cash Balance',
                      style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                    ),
                    ConvertedMoneyText(
                      amountMinor: isInvestment
                          ? widget.item.totalValueMinor
                          : widget.item.cashBalanceMinor,
                      nativeCurrency: acc.currency,
                      baseCurrency: widget.baseCurrency,
                      fxTable: widget.fxTable,
                      shrinkToFit: true,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      primaryStyle: AppTypography.titleMd(
                        color: colors.onSurface,
                        tabular: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (isInvestment) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: colors.outline, width: 1),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AccountMetricRow(
                    label: 'Buying Power',
                    amountMinor: widget.item.cashBalanceMinor,
                    nativeCurrency: acc.currency,
                    baseCurrency: widget.baseCurrency,
                    fxTable: widget.fxTable,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  _AccountMetricRow(
                    label: 'Invested',
                    amountMinor: widget.item.investedCostBasisMinor,
                    nativeCurrency: acc.currency,
                    baseCurrency: widget.baseCurrency,
                    fxTable: widget.fxTable,
                  ),
                ],
              ),
            ),
          ],
          if (_expanded) ...[
            const SizedBox(height: AppSpacing.md),
            LedgerCard(
              variant: LedgerCardVariant.sunken,
              borderRadius: AppRadius.regular,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _balanceCtrl,
                    onChanged: (_) => setState(() {}),
                    inputFormatters: <TextInputFormatter>[
                      CurrencyAmountInputFormatter(currencyCode: acc.currency),
                    ],
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: AppTypography.bodySm(
                      color: colors.onSurface,
                      tabular: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Real-World Cash Balance (${acc.currency})',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Balance Adjustment Preview:',
                        style: AppTypography.labelSm(
                          color: colors.onSurfaceMuted,
                        ),
                      ),
                      if (delta != null)
                        LedgerBadge(
                          label: MoneyFormatter.formatMinorUnits(
                            delta,
                            acc.currency,
                            showPlusSign: true,
                          ),
                          variant: delta > 0
                              ? LedgerBadgeVariant.gain
                              : (delta < 0
                                  ? LedgerBadgeVariant.loss
                                  : LedgerBadgeVariant.neutral),
                          tabular: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() => _expanded = false),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      FilledButton(
                        onPressed: _busy ? null : _postAdjustment,
                        child: Text(_busy ? 'Posting...' : 'Post Adjustment'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              if (acc.isArchived)
                const LedgerBadge(
                  label: 'Archived',
                  variant: LedgerBadgeVariant.neutral,
                ),
              const Spacer(),
              IconButton(
                tooltip: 'Edit Account',
                visualDensity: VisualDensity.compact,
                onPressed: () => showEditAccountDialog(
                  context,
                  ref,
                  account: acc,
                ),
                icon: Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: colors.onSurfaceMuted,
                ),
              ),
              IconButton(
                tooltip: acc.isArchived
                    ? 'Delete Permanently'
                    : 'Close / Delete Account',
                visualDensity: VisualDensity.compact,
                onPressed: () => showAccountDeleteSheet(
                  context,
                  ref,
                  item: widget.item,
                ),
                icon: Icon(
                  acc.isArchived
                      ? Icons.delete_forever_outlined
                      : Icons.delete_outline,
                  size: 18,
                  color: colors.loss,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              if (acc.isArchived)
                OutlinedButton(
                  onPressed: _restoreAccount,
                  child: const Text('Restore'),
                )
              else
                OutlinedButton(
                  onPressed: _expanded
                      ? () => setState(() => _expanded = false)
                      : _openDrawer,
                  child: Text(_expanded ? 'Close' : 'Reconcile'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _restoreAccount() async {
    final res = await ref
        .read(accountRepositoryProvider)
        .setArchived(id: widget.item.account.id, isArchived: false);
    if (!mounted) return;
    res.fold(
      onSuccess: (_) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Restored "${widget.item.account.name}".')),
      ),
      onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message)),
      ),
    );
  }
}

class _AccountMetricRow extends StatelessWidget {
  const _AccountMetricRow({
    required this.label,
    required this.amountMinor,
    required this.nativeCurrency,
    required this.baseCurrency,
    required this.fxTable,
  });

  final String label;
  final int amountMinor;
  final String nativeCurrency;
  final String baseCurrency;
  final FxRateTable fxTable;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySm(color: colors.onSurfaceMuted),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: ConvertedMoneyText(
            amountMinor: amountMinor,
            nativeCurrency: nativeCurrency,
            baseCurrency: baseCurrency,
            fxTable: fxTable,
            shrinkToFit: true,
            crossAxisAlignment: CrossAxisAlignment.end,
            primaryStyle: AppTypography.bodySm(
              color: colors.onSurface,
              fontWeight: FontWeight.w500,
              tabular: true,
            ),
          ),
        ),
      ],
    );
  }
}
