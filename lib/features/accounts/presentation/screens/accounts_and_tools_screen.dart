import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/converted_money_text.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_filter_pill.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/accounts/presentation/widgets/account_asset_dialogs.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';
import 'package:moneymanager_mobile/features/settings/presentation/screens/settings_screen.dart';

class AccountsAndToolsScreen extends ConsumerWidget {
  const AccountsAndToolsScreen({super.key});

  static const _supportedCurrencies = ['IDR', 'USD', 'SGD', 'EUR'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final accountsAsync = ref.watch(accountsWithBalancesProvider);
    final filter = ref.watch(accountsFilterProvider);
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
                              'Segregated Containers',
                              style: AppTypography.labelSm(
                                color: colors.onSurfaceMuted,
                              ),
                            ),
                            Text(
                              'Accounts',
                              style: AppTypography.headlineMd(
                                color: colors.onSurface,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Switch base currency',
                        initialValue: baseCurrency,
                        onSelected: (next) =>
                            setBaseCurrencyAndSync(ref, next),
                        itemBuilder: (_) => _supportedCurrencies
                            .map(
                              (c) => PopupMenuItem<String>(
                                value: c,
                                child: Text(c),
                              ),
                            )
                            .toList(growable: false),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceElevated,
                            borderRadius:
                                BorderRadius.circular(AppRadius.full),
                            border: Border.all(color: colors.outline, width: 1),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Base: $baseCurrency',
                                style: AppTypography.labelSm(
                                  color: colors.onSurface,
                                  tabular: true,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Icon(
                                Icons.expand_more,
                                size: 14,
                                color: colors.onSurfaceMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _HeaderIconButton(
                        icon: Icons.add_card_outlined,
                        tooltip: 'Add Account',
                        onTap: () => showCreateAccountDialog(context, ref),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      _HeaderIconButton(
                        icon: Icons.settings_outlined,
                        tooltip: 'Settings',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SettingsScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SingleChildScrollView(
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
                      ],
                    ),
                  ),
                ],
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
                      };
                      if (items.isEmpty) {
                        return LedgerCard(
                          child: Text(
                            'No matching accounts yet. Tap + above to add a Daily or Investment account.',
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
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.regular),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colors.surfaceElevated,
            borderRadius: BorderRadius.circular(AppRadius.regular),
            border: Border.all(color: colors.outline, width: 1),
          ),
          child: Icon(icon, size: 18, color: colors.onSurface),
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
      _balanceCtrl.text = DecimalMath.minorUnitsToDecimal(
        widget.item.cashBalanceMinor,
        widget.item.account.currency,
      ).toString();
    });
  }

  int? _previewDeltaMinor() {
    final dec = Decimal.tryParse(_balanceCtrl.text.trim());
    if (dec == null) return null;
    final actualMinor = DecimalMath.decimalToMinorUnits(
      dec,
      widget.item.account.currency,
    );
    return actualMinor - widget.item.cashBalanceMinor;
  }

  Future<void> _postAdjustment() async {
    final dec = Decimal.tryParse(_balanceCtrl.text.trim());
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      acc.name,
                      style: AppTypography.titleMd(color: colors.onSurface),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    LedgerBadge(
                      label: '${acc.accountType.dbValue.toUpperCase()} · ${acc.currency}',
                      variant: LedgerBadgeVariant.neutral,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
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
                    crossAxisAlignment: CrossAxisAlignment.end,
                    primaryStyle: AppTypography.titleMd(
                      color: colors.onSurface,
                      tabular: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (isInvestment) ...[
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: ConvertedMoneyText(
                    amountMinor: widget.item.cashBalanceMinor,
                    nativeCurrency: acc.currency,
                    baseCurrency: widget.baseCurrency,
                    fxTable: widget.fxTable,
                    prefix: 'Buying Power: ',
                    crossAxisAlignment: CrossAxisAlignment.start,
                    primaryStyle: AppTypography.bodySm(
                      color: colors.onSurfaceMuted,
                      tabular: true,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: ConvertedMoneyText(
                    amountMinor: widget.item.investedAssetsMinor,
                    nativeCurrency: acc.currency,
                    baseCurrency: widget.baseCurrency,
                    fxTable: widget.fxTable,
                    prefix: 'Invested: ',
                    crossAxisAlignment: CrossAxisAlignment.end,
                    primaryStyle: AppTypography.bodySm(
                      color: colors.onSurfaceMuted,
                      tabular: true,
                    ),
                  ),
                ),
              ],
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
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outline, width: 1)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Double-entry verified',
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                ),
                OutlinedButton(
                  onPressed: _expanded
                      ? () => setState(() => _expanded = false)
                      : _openDrawer,
                  child: Text(_expanded ? 'Close' : 'Reconcile'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
