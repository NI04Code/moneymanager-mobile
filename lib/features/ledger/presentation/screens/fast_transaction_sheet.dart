import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/split_template.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/deposit_form_section.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/investment_trade_form_section.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/simple_cash_form_section.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/transfer_reallocation_form_section.dart';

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
  TransactionType _selectedType = TransactionType.withdrawal;
  String? _errorText;

  @override
  Widget build(BuildContext context) {
    final accounts = ref
            .watch(accountsWithBalancesProvider)
            .valueOrNull
            ?.map((e) => e.account)
            .toList(growable: false) ??
        const <Account>[];
    final categories =
        ref.watch(allCategoriesProvider).valueOrNull ?? const <Category>[];
    final assets =
        ref.watch(allAssetsProvider).valueOrNull ?? const <Asset>[];
    final templates =
        ref.watch(splitTemplatesProvider).valueOrNull ?? const <SplitTemplate>[];

    return Padding(
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Record Movement',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: TransactionType.values.map((t) {
                return ChoiceChip(
                  label: Text(_labelFor(t)),
                  selected: _selectedType == t,
                  onSelected: (_) => setState(() {
                    _selectedType = t;
                    _errorText = null;
                  }),
                );
              }).toList(growable: false),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 14),
            if (accounts.isEmpty || categories.isEmpty)
              const Text(
                'Create at least one Account and one Category before recording transactions.',
              )
            else
              _buildForm(accounts, categories, assets, templates),
          ],
        ),
      ),
    );
  }

  Widget _buildForm(
    List<Account> accList,
    List<Category> catList,
    List<Asset> assetList,
    List<SplitTemplate> tplList,
  ) {

    void onSuccess() {
      if (mounted) Navigator.pop(context);
    }

    void onError(String msg) {
      if (mounted) setState(() => _errorText = msg);
    }

    return switch (_selectedType) {
      TransactionType.deposit => DepositFormSection(
          accounts: accList,
          categories: catList,
          templates: tplList,
          onSubmitted: onSuccess,
          onError: onError,
        ),
      TransactionType.withdrawal => SimpleCashFormSection(
          isAdjustment: false,
          accounts: accList,
          categories: catList,
          onSubmitted: onSuccess,
          onError: onError,
        ),
      TransactionType.balanceAdjustment => SimpleCashFormSection(
          isAdjustment: true,
          accounts: accList,
          categories: catList,
          onSubmitted: onSuccess,
          onError: onError,
        ),
      TransactionType.accountTransfer => TransferReallocationFormSection(
          isReallocation: false,
          accounts: accList,
          categories: catList,
          onSubmitted: onSuccess,
          onError: onError,
        ),
      TransactionType.categoryReallocation => TransferReallocationFormSection(
          isReallocation: true,
          accounts: accList,
          categories: catList,
          onSubmitted: onSuccess,
          onError: onError,
        ),
      TransactionType.assetBuy => InvestmentTradeFormSection(
          mode: InvestmentEntryMode.buy,
          accounts: accList,
          categories: catList,
          assets: assetList,
          onSubmitted: onSuccess,
          onError: onError,
        ),
      TransactionType.assetSell => InvestmentTradeFormSection(
          mode: InvestmentEntryMode.sell,
          accounts: accList,
          categories: catList,
          assets: assetList,
          onSubmitted: onSuccess,
          onError: onError,
        ),
      TransactionType.dividend => InvestmentTradeFormSection(
          mode: InvestmentEntryMode.dividend,
          accounts: accList,
          categories: catList,
          assets: assetList,
          onSubmitted: onSuccess,
          onError: onError,
        ),
    };
  }

  String _labelFor(TransactionType t) {
    return switch (t) {
      TransactionType.deposit => 'Deposit',
      TransactionType.withdrawal => 'Withdraw',
      TransactionType.accountTransfer => 'Transfer',
      TransactionType.categoryReallocation => 'Reallocate',
      TransactionType.assetBuy => 'Buy',
      TransactionType.assetSell => 'Sell',
      TransactionType.dividend => 'Dividend',
      TransactionType.balanceAdjustment => 'Reconcile',
    };
  }
}
