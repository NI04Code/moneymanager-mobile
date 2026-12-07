import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';

enum InvestmentEntryMode { buy, sell, dividend }

class InvestmentTradeFormSection extends ConsumerStatefulWidget {
  const InvestmentTradeFormSection({
    super.key,
    required this.mode,
    required this.accounts,
    required this.categories,
    required this.assets,
    required this.onSubmitted,
    required this.onError,
  });

  final InvestmentEntryMode mode;
  final List<Account> accounts;
  final List<Category> categories;
  final List<Asset> assets;
  final VoidCallback onSubmitted;
  final ValueChanged<String> onError;

  @override
  ConsumerState<InvestmentTradeFormSection> createState() =>
      _InvestmentTradeFormSectionState();
}

class _InvestmentTradeFormSectionState
    extends ConsumerState<InvestmentTradeFormSection> {
  String? _accountId;
  String? _categoryId;
  String? _assetId;
  final _unitsCtrl = TextEditingController();
  final _priceOrGrossCtrl = TextEditingController();
  final _feeCtrl = TextEditingController(text: '0');
  final _descCtrl = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _accountId = widget.accounts.isNotEmpty ? widget.accounts.first.id : null;
    _categoryId =
        widget.categories.isNotEmpty ? widget.categories.first.id : null;
    _assetId = widget.assets.isNotEmpty ? widget.assets.first.id : null;
  }

  @override
  void dispose() {
    _unitsCtrl.dispose();
    _priceOrGrossCtrl.dispose();
    _feeCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.assets.isEmpty) {
      return const Text(
        'No assets registered yet. Add an asset first in Accounts & Tools.',
      );
    }

    final isDividend = widget.mode == InvestmentEntryMode.dividend;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountDropdownField(
          label: 'Broker / Cash Account',
          value: _accountId,
          accounts: widget.accounts,
          onChanged: (v) => setState(() => _accountId = v),
        ),
        const SizedBox(height: 10),
        CategoryDropdownField(
          label: 'Investment Category',
          value: _categoryId,
          categories: widget.categories,
          onChanged: (v) => setState(() => _categoryId = v),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          initialValue: _assetId,
          decoration: const InputDecoration(labelText: 'Asset'),
          items: widget.assets
              .map(
                (a) => DropdownMenuItem(
                  value: a.id,
                  child: Text('${a.ticker} — ${a.name}'),
                ),
              )
              .toList(growable: false),
          onChanged: (v) => setState(() => _assetId = v),
        ),
        const SizedBox(height: 10),
        if (!isDividend) ...[
          DecimalInputField(controller: _unitsCtrl, label: 'Units / Shares'),
          const SizedBox(height: 10),
        ],
        DecimalInputField(
          controller: _priceOrGrossCtrl,
          label: isDividend ? 'Gross Dividend Amount' : 'Unit Price',
        ),
        const SizedBox(height: 10),
        DecimalInputField(
          controller: _feeCtrl,
          label: isDividend ? 'Tax / Fee' : 'Brokerage Fee',
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _descCtrl,
          decoration: const InputDecoration(labelText: 'Note / Description'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(switch (widget.mode) {
            InvestmentEntryMode.buy => 'Record Asset Buy',
            InvestmentEntryMode.sell => 'Record Asset Sell',
            InvestmentEntryMode.dividend => 'Record Dividend',
          },),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (_accountId == null || _categoryId == null || _assetId == null) {
      widget.onError('Select account, category, and asset.');
      return;
    }
    final acc = widget.accounts.firstWhere((a) => a.id == _accountId);
    final feeDec = Decimal.tryParse(_feeCtrl.text.trim()) ?? Decimal.zero;
    if (feeDec < Decimal.zero) {
      widget.onError('Fee cannot be negative.');
      return;
    }
    final feeMinor = DecimalMath.decimalToMinorUnits(feeDec, acc.currency);
    final now = DateTime.now().toUtc();

    setState(() => _busy = true);
    try {
      if (widget.mode == InvestmentEntryMode.dividend) {
        final grossDec = Decimal.tryParse(_priceOrGrossCtrl.text.trim());
        if (grossDec == null || grossDec <= Decimal.zero) {
          widget.onError('Enter a valid positive dividend amount.');
          return;
        }
        final res = await ref.read(recordDividendUseCaseProvider).execute(
              RecordDividendCommand(
                accountId: _accountId!,
                categoryId: _categoryId!,
                assetId: _assetId!,
                grossAmountMinor:
                    DecimalMath.decimalToMinorUnits(grossDec, acc.currency),
                feeMinor: feeMinor,
                occurredAt: now,
                description: _descCtrl.text.trim(),
              ),
            );
        res.fold(
          onSuccess: (_) => widget.onSubmitted(),
          onFailure: (f) => widget.onError(f.message),
        );
        return;
      }

      final units = Decimal.tryParse(_unitsCtrl.text.trim());
      final unitPrice = Decimal.tryParse(_priceOrGrossCtrl.text.trim());
      if (units == null ||
          units <= Decimal.zero ||
          unitPrice == null ||
          unitPrice < Decimal.zero) {
        widget.onError('Enter valid units (> 0) and unit price.');
        return;
      }

      final res = widget.mode == InvestmentEntryMode.buy
          ? await ref.read(recordAssetBuyUseCaseProvider).execute(
                RecordAssetBuyCommand(
                  accountId: _accountId!,
                  categoryId: _categoryId!,
                  assetId: _assetId!,
                  units: units,
                  unitPrice: unitPrice,
                  feeMinor: feeMinor,
                  occurredAt: now,
                  description: _descCtrl.text.trim(),
                ),
              )
          : await ref.read(recordAssetSellUseCaseProvider).execute(
                RecordAssetSellCommand(
                  accountId: _accountId!,
                  categoryId: _categoryId!,
                  assetId: _assetId!,
                  units: units,
                  unitPrice: unitPrice,
                  feeMinor: feeMinor,
                  occurredAt: now,
                  description: _descCtrl.text.trim(),
                ),
              );
      res.fold(
        onSuccess: (_) => widget.onSubmitted(),
        onFailure: (f) => widget.onError(f.message),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}
