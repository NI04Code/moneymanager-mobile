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
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/category_picker_field.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';

typedef InvestmentTradeDetail = ({
  String accountId,
  String categoryId,
  String assetId,
  Decimal units,
  Decimal unitPrice,
  int grossAmountMinor,
  int feeMinor,
});

enum InvestmentEntryMode { buy, sell, dividend }

const _newAssetSentinel = '__new_asset__';

class InvestmentTradeFormSection extends ConsumerStatefulWidget {
  const InvestmentTradeFormSection({
    super.key,
    required this.mode,
    required this.accounts,
    required this.categories,
    required this.assets,
    this.initialTransaction,
    this.initialTradeDetail,
    required this.onSubmitted,
    this.onUpdated,
    required this.onError,
  });

  final InvestmentEntryMode mode;
  final List<Account> accounts;
  final List<Category> categories;
  final List<Asset> assets;
  final LedgerTransaction? initialTransaction;
  final InvestmentTradeDetail? initialTradeDetail;
  final VoidCallback onSubmitted;
  final ValueChanged<LedgerTransaction>? onUpdated;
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
  DateTime _selectedDate = DateTime.now();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialTransaction;
    final td = widget.initialTradeDetail;
    if (initial != null && td != null) {
      _accountId = td.accountId;
      _categoryId = td.categoryId;
      _assetId = td.assetId;
      if (widget.mode == InvestmentEntryMode.dividend) {
        _priceOrGrossCtrl.text = DecimalMath.minorUnitsToDecimal(
          td.grossAmountMinor,
          initial.txCurrency,
        ).toString();
      } else {
        _unitsCtrl.text = td.units.toString();
        _priceOrGrossCtrl.text = td.unitPrice.toString();
      }
      _feeCtrl.text = DecimalMath.minorUnitsToDecimal(
        td.feeMinor,
        initial.txCurrency,
      ).toString();
      _descCtrl.text = initial.description;
      _selectedDate = initial.occurredAt.toLocal();
    } else {
      _accountId = widget.accounts.isNotEmpty ? widget.accounts.first.id : null;
      _categoryId =
          widget.categories.isNotEmpty ? widget.categories.first.id : null;
      _assetId = widget.assets.isNotEmpty
          ? widget.assets.first.id
          : _newAssetSentinel;
    }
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
        CategoryPickerField(
          label: 'Investment Category',
          selectedCategoryId: _categoryId,
          categories: widget.categories,
          onSelected: (v) => setState(() => _categoryId = v),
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
        HeroMoneyInputField(
          controller: _priceOrGrossCtrl,
          currencyCode: accCur,
          hintText: isDividend ? 'Gross Dividend Amount' : 'Unit Price',
        ),
        const SizedBox(height: 10),
        DecimalInputField(
          controller: _feeCtrl,
          currencyPrefix: accCur,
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
        RecordDatePickerField(
          selectedDate: _selectedDate,
          onDateSelected: (d) => setState(() {
            _selectedDate = widget.initialTransaction == null
                ? d
                : DateTime(
                    d.year,
                    d.month,
                    d.day,
                    _selectedDate.hour,
                    _selectedDate.minute,
                    _selectedDate.second,
                  );
          }),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _descCtrl,
          decoration: const InputDecoration(labelText: 'Note / Description'),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            widget.initialTransaction != null
                ? 'Save Changes'
                : switch (widget.mode) {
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
    final initial = widget.initialTransaction;
    final occurredAt = initial == null
        ? normalizePickedDateToUtc(_selectedDate)
        : _selectedDate.toUtc();

    if (widget.mode == InvestmentEntryMode.dividend) {
      final grossDec = Decimal.tryParse(_priceOrGrossCtrl.text.trim());
      if (grossDec == null || grossDec <= Decimal.zero) {
        widget.onError('Enter a valid positive dividend amount.');
        return;
      }
      final grossMinor =
          DecimalMath.decimalToMinorUnits(grossDec, acc.currency);
      setState(() => _busy = true);
      try {
        final assetId = await _resolveOrCreateAssetId(acc: acc);
        if (assetId == null) return;
        if (initial != null) {
          final res = await ref.read(updateTransactionUseCaseProvider).execute(
                UpdateDividendCommand(
                  transactionId: initial.id,
                  accountId: _accountId!,
                  categoryId: _categoryId!,
                  assetId: assetId,
                  grossAmountMinor: grossMinor,
                  feeMinor: feeMinor,
                  occurredAt: occurredAt,
                  description: _descCtrl.text.trim(),
                  note: initial.note,
                ),
              );
          res.fold(
            onSuccess: (updated) {
              widget.onUpdated?.call(updated);
              widget.onSubmitted();
            },
            onFailure: (f) => widget.onError(f.message),
          );
        } else {
          final res = await ref.read(recordDividendUseCaseProvider).execute(
                RecordDividendCommand(
                  accountId: _accountId!,
                  categoryId: _categoryId!,
                  assetId: assetId,
                  grossAmountMinor: grossMinor,
                  feeMinor: feeMinor,
                  occurredAt: occurredAt,
                  description: _descCtrl.text.trim(),
                ),
              );
          res.fold(
            onSuccess: (_) => widget.onSubmitted(),
            onFailure: (f) => widget.onError(f.message),
          );
        }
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

      if (initial != null) {
        final res = await ref.read(updateTransactionUseCaseProvider).execute(
              widget.mode == InvestmentEntryMode.buy
                  ? UpdateAssetBuyCommand(
                      transactionId: initial.id,
                      accountId: _accountId!,
                      categoryId: _categoryId!,
                      assetId: assetId,
                      units: units,
                      unitPrice: unitPrice,
                      feeMinor: feeMinor,
                      occurredAt: occurredAt,
                      description: _descCtrl.text.trim(),
                      note: initial.note,
                    )
                  : UpdateAssetSellCommand(
                      transactionId: initial.id,
                      accountId: _accountId!,
                      categoryId: _categoryId!,
                      assetId: assetId,
                      units: units,
                      unitPrice: unitPrice,
                      feeMinor: feeMinor,
                      occurredAt: occurredAt,
                      description: _descCtrl.text.trim(),
                      note: initial.note,
                    ),
            );
        res.fold(
          onSuccess: (updated) {
            widget.onUpdated?.call(updated);
            widget.onSubmitted();
          },
          onFailure: (f) => widget.onError(f.message),
        );
      } else {
        final res = widget.mode == InvestmentEntryMode.buy
            ? await ref.read(recordAssetBuyUseCaseProvider).execute(
                  RecordAssetBuyCommand(
                    accountId: _accountId!,
                    categoryId: _categoryId!,
                    assetId: assetId,
                    units: units,
                    unitPrice: unitPrice,
                    feeMinor: feeMinor,
                    occurredAt: occurredAt,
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
                    occurredAt: occurredAt,
                    description: _descCtrl.text.trim(),
                  ),
                );
        res.fold(
          onSuccess: (_) => widget.onSubmitted(),
          onFailure: (f) => widget.onError(f.message),
        );
      }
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
