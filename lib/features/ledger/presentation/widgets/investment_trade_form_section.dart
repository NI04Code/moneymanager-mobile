import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';

enum InvestmentEntryMode { buy, sell, dividend }

const _newAssetSentinel = '__new_asset__';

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
  final _tickerCtrl = TextEditingController();
  final _assetNameCtrl = TextEditingController();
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
    _assetId =
        widget.assets.isNotEmpty ? widget.assets.first.id : _newAssetSentinel;
    _unitsCtrl.addListener(_onChanged);
    _priceOrGrossCtrl.addListener(_onChanged);
    _feeCtrl.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _unitsCtrl.removeListener(_onChanged);
    _priceOrGrossCtrl.removeListener(_onChanged);
    _feeCtrl.removeListener(_onChanged);
    _tickerCtrl.dispose();
    _assetNameCtrl.dispose();
    _unitsCtrl.dispose();
    _priceOrGrossCtrl.dispose();
    _feeCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDividend = widget.mode == InvestmentEntryMode.dividend;
    final hasAssets = widget.assets.isNotEmpty;
    final useNewAsset = !hasAssets || _assetId == _newAssetSentinel;
    final selectedAssetValue = hasAssets
        ? (widget.assets.any((a) => a.id == _assetId) ||
                _assetId == _newAssetSentinel
            ? _assetId
            : widget.assets.first.id)
        : null;

    final acc = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _accountId,
          orElse: () => null,
        );
    final accCur = acc?.currency ?? 'IDR';
    final buyingPowerAsync = _accountId == null
        ? null
        : ref.watch(accountCashBalanceFamily(_accountId!));
    final cashImpactMinor = _estimatedBuyImpactMinor(accCur);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountDropdownField(
          label: 'Brokerage Account',
          value: _accountId,
          accounts: widget.accounts,
          onChanged: (v) => setState(() => _accountId = v),
        ),
        if (buyingPowerAsync != null) ...[
          const SizedBox(height: AppSpacing.xs),
          buyingPowerAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (bpMinor) {
              final over =
                  cashImpactMinor != null && cashImpactMinor > bpMinor;
              return Text(
                'Buying Power: ${MoneyFormatter.formatMinorUnits(bpMinor, accCur)}',
                style: AppTypography.bodySm(
                  color: over ? colors.loss : colors.onSurfaceMuted,
                  fontWeight: FontWeight.w600,
                  tabular: true,
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 10),
        CategoryDropdownField(
          label: 'Investment Category',
          value: _categoryId,
          categories: widget.categories,
          onChanged: (v) => setState(() => _categoryId = v),
        ),
        const SizedBox(height: 10),
        if (hasAssets) ...[
          DropdownButtonFormField<String>(
            initialValue: selectedAssetValue,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Asset'),
            items: [
              ...widget.assets.map(
                (a) => DropdownMenuItem(
                  value: a.id,
                  child: Text(
                    '${a.ticker} — ${a.name}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const DropdownMenuItem(
                value: _newAssetSentinel,
                child: Text('+ New Asset (enter code & name)'),
              ),
            ],
            onChanged: (v) => setState(() => _assetId = v),
          ),
          const SizedBox(height: 10),
        ],
        if (useNewAsset) ...[
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _tickerCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Asset Code / Ticker',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _assetNameCtrl,
                  decoration: const InputDecoration(labelText: 'Asset Name'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
        ],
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
        if (cashImpactMinor != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Total Cash Impact: -${MoneyFormatter.formatMinorUnits(cashImpactMinor, accCur)}',
            style: AppTypography.bodySm(
              color: colors.onSurfaceMuted,
              tabular: true,
            ),
          ),
        ],
        const SizedBox(height: 10),
        TextField(
          controller: _descCtrl,
          decoration: const InputDecoration(labelText: 'Note / Description'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            switch (widget.mode) {
              InvestmentEntryMode.buy => 'Record Buy Order',
              InvestmentEntryMode.sell => 'Record Sell Order',
              InvestmentEntryMode.dividend => 'Record Dividend',
            },
          ),
        ),
      ],
    );
  }

  int? _estimatedBuyImpactMinor(String currency) {
    if (widget.mode != InvestmentEntryMode.buy) return null;
    final units = Decimal.tryParse(_unitsCtrl.text.trim());
    final price = Decimal.tryParse(_priceOrGrossCtrl.text.trim());
    if (units == null ||
        units <= Decimal.zero ||
        price == null ||
        price <= Decimal.zero) {
      return null;
    }
    final fee = Decimal.tryParse(_feeCtrl.text.trim()) ?? Decimal.zero;
    final gross = DecimalMath.decimalToMinorUnits(units * price, currency);
    final feeMinor = fee > Decimal.zero
        ? DecimalMath.decimalToMinorUnits(fee, currency)
        : 0;
    return gross + feeMinor;
  }

  Future<void> _submit() async {
    if (_accountId == null || _categoryId == null) {
      widget.onError('Select brokerage account and investment category.');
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

    if (widget.mode == InvestmentEntryMode.dividend) {
      final grossDec = Decimal.tryParse(_priceOrGrossCtrl.text.trim());
      if (grossDec == null || grossDec <= Decimal.zero) {
        widget.onError('Enter a valid positive dividend amount.');
        return;
      }
      setState(() => _busy = true);
      try {
        final assetId = await _resolveOrCreateAssetId(acc: acc);
        if (assetId == null) return;
        final res = await ref.read(recordDividendUseCaseProvider).execute(
              RecordDividendCommand(
                accountId: _accountId!,
                categoryId: _categoryId!,
                assetId: assetId,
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
      } finally {
        if (mounted) setState(() => _busy = false);
      }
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

    setState(() => _busy = true);
    try {
      final assetId = await _resolveOrCreateAssetId(
        acc: acc,
        initialPrice: unitPrice > Decimal.zero ? unitPrice : null,
      );
      if (assetId == null) return;

      final res = widget.mode == InvestmentEntryMode.buy
          ? await ref.read(recordAssetBuyUseCaseProvider).execute(
                RecordAssetBuyCommand(
                  accountId: _accountId!,
                  categoryId: _categoryId!,
                  assetId: assetId,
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
                  assetId: assetId,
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

  Future<String?> _resolveOrCreateAssetId({
    required Account acc,
    Decimal? initialPrice,
  }) async {
    final useNew = widget.assets.isEmpty || _assetId == _newAssetSentinel;
    if (!useNew && _assetId != null) {
      return _assetId;
    }

    final code = _tickerCtrl.text.trim().toUpperCase();
    final name = _assetNameCtrl.text.trim();
    if (code.isEmpty) {
      widget.onError('Enter asset code / ticker.');
      return null;
    }

    final existing = widget.assets.cast<Asset?>().firstWhere(
          (a) => a?.ticker.toUpperCase() == code,
          orElse: () => null,
        );
    if (existing != null) {
      return existing.id;
    }

    if (name.isEmpty) {
      widget.onError('Enter asset name.');
      return null;
    }

    final res = await ref.read(investmentRepositoryProvider).createAsset(
          ticker: code,
          name: name,
          assetClass: AssetClass.stock,
          currency: acc.currency,
          priceSource: PriceSource.yahoo,
          initialPrice: initialPrice,
        );
    return res.fold(
      onSuccess: (created) => created.id,
      onFailure: (f) {
        widget.onError(f.message);
        return null;
      },
    );
  }
}
