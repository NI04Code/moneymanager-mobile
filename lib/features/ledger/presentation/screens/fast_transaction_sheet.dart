import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_segmented_control.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/deposit_form_section.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/investment_trade_form_section.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/simple_cash_form_section.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/transfer_reallocation_form_section.dart';

enum _RecordTab { primaryAction, inflow, move }

class FastTransactionSheet extends ConsumerStatefulWidget {
  const FastTransactionSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const FastTransactionSheet(),
    );
  }

  @override
  ConsumerState<FastTransactionSheet> createState() =>
      _FastTransactionSheetState();
}

class _FastTransactionSheetState extends ConsumerState<FastTransactionSheet> {
  _RecordTab _tab = _RecordTab.primaryAction;
  InvestmentEntryMode _tradeMode = InvestmentEntryMode.buy;
  String? _errorText;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final scope = ref.watch(dashboardScopeProvider);
    final isInvestmentMode = scope == DashboardScope.investments;

    final allAccounts = ref
            .watch(accountsWithBalancesProvider)
            .valueOrNull
            ?.map((e) => e.account)
            .toList(growable: false) ??
        const <Account>[];
    final dailyAccounts = allAccounts
        .where((a) => a.accountType == AccountType.daily)
        .toList(growable: false);
    final invAccounts = allAccounts
        .where((a) => a.accountType == AccountType.investment)
        .toList(growable: false);

    final categories =
        ref.watch(allCategoriesProvider).valueOrNull ?? const <Category>[];
    final expenseCategories = categories
        .where((c) => c.categoryType == CategoryType.expense)
        .toList(growable: false);
    final investmentCategories = categories
        .where((c) => c.categoryType == CategoryType.investment)
        .toList(growable: false);
    final frequentExpenses =
        ref.watch(frequentExpenseCategoriesProvider).valueOrNull ??
            const <Category>[];
    final assets =
        ref.watch(allAssetsProvider).valueOrNull ?? const <Asset>[];

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.pageMargin,
        right: AppSpacing.pageMargin,
        top: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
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
                        isInvestmentMode ? 'Record Investment' : 'Record Entry',
                        style: AppTypography.headlineMd(color: colors.onSurface),
                      ),
                      const SizedBox(height: 2),
                      LedgerBadge(
                        label: isInvestmentMode
                            ? 'Mode: Investment'
                            : 'Mode: Daily',
                        variant: LedgerBadgeVariant.neutral,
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
            LedgerSegmentedControl<_RecordTab>(
              options: [
                LedgerSegmentOption(
                  value: _RecordTab.primaryAction,
                  label: isInvestmentMode ? 'Trade' : 'Outflow',
                ),
                const LedgerSegmentOption(
                  value: _RecordTab.inflow,
                  label: 'Inflow',
                ),
                const LedgerSegmentOption(
                  value: _RecordTab.move,
                  label: 'Move',
                ),
              ],
              selected: _tab,
              onChanged: (next) => setState(() {
                _tab = next;
                _errorText = null;
              }),
            ),
            if (isInvestmentMode && _tab == _RecordTab.primaryAction) ...[
              const SizedBox(height: AppSpacing.sm),
              LedgerSegmentedControl<InvestmentEntryMode>(
                options: const [
                  LedgerSegmentOption(
                    value: InvestmentEntryMode.buy,
                    label: 'Buy',
                  ),
                  LedgerSegmentOption(
                    value: InvestmentEntryMode.sell,
                    label: 'Sell',
                  ),
                  LedgerSegmentOption(
                    value: InvestmentEntryMode.dividend,
                    label: 'Dividend',
                  ),
                ],
                selected: _tradeMode,
                onChanged: (next) => setState(() {
                  _tradeMode = next;
                  _errorText = null;
                }),
              ),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: AppSpacing.md),
              LedgerCard(
                variant: LedgerCardVariant.sunken,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  _errorText!,
                  style: AppTypography.bodySm(color: colors.loss),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            _buildForm(
              isInvestmentMode: isInvestmentMode,
              allAccounts: allAccounts,
              dailyAccounts: dailyAccounts,
              invAccounts: invAccounts,
              expenseCategories: expenseCategories,
              investmentCategories: investmentCategories,
              frequentExpenses: frequentExpenses,
              assets: assets,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildForm({
    required bool isInvestmentMode,
    required List<Account> allAccounts,
    required List<Account> dailyAccounts,
    required List<Account> invAccounts,
    required List<Category> expenseCategories,
    required List<Category> investmentCategories,
    required List<Category> frequentExpenses,
    required List<Asset> assets,
  }) {
    void onSuccess() {
      if (mounted) Navigator.pop(context);
    }

    void onError(String msg) {
      if (mounted) setState(() => _errorText = msg);
    }

    if (_tab == _RecordTab.move) {
      if (allAccounts.length < 2) {
        return const _EmptyHint(
          'Create at least two accounts (e.g. Daily & Investment) before moving money.',
        );
      }
      return TransferReallocationFormSection(
        accounts: allAccounts,
        preferredFromType:
            isInvestmentMode ? AccountType.investment : AccountType.daily,
        onSubmitted: onSuccess,
        onError: onError,
      );
    }

    if (_tab == _RecordTab.inflow) {
      final targetAccounts = isInvestmentMode ? invAccounts : dailyAccounts;
      if (targetAccounts.isEmpty) {
        return _EmptyHint(
          isInvestmentMode
              ? 'Create an Investment account before recording brokerage deposits.'
              : 'Create a Daily account before recording inflows.',
        );
      }
      return DepositFormSection(
        accounts: targetAccounts,
        submitLabel:
            isInvestmentMode ? 'Deposit to Brokerage' : 'Record Inflow',
        onSubmitted: onSuccess,
        onError: onError,
      );
    }

    if (isInvestmentMode) {
      if (invAccounts.isEmpty || investmentCategories.isEmpty) {
        return const _EmptyHint(
          'Create an Investment account and an Investment category first.',
        );
      }
      return InvestmentTradeFormSection(
        mode: _tradeMode,
        accounts: invAccounts,
        categories: investmentCategories,
        assets: assets,
        onSubmitted: onSuccess,
        onError: onError,
      );
    }

    if (dailyAccounts.isEmpty || expenseCategories.isEmpty) {
      return const _EmptyHint(
        'Create a Daily account and an Expense category before recording outflows.',
      );
    }
    return SimpleCashFormSection(
      isAdjustment: false,
      accounts: dailyAccounts,
      categories: expenseCategories,
      quickCategories: frequentExpenses,
      onSubmitted: onSuccess,
      onError: onError,
    );
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return LedgerCard(
      variant: LedgerCardVariant.sunken,
      child: Text(
        message,
        style: AppTypography.bodySm(color: colors.onSurfaceMuted),
      ),
    );
  }
}
