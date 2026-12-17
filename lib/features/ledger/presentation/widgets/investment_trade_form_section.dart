import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/edit_asset_dialog.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_segmented_control.dart';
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

enum _TradeFeeMode { fixed, percent }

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
  _TradeFeeMode _feeMode = _TradeFeeMode.fixed;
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
        _priceOrGrossCtrl.text = MoneyFormatter.formatEditableMinorUnits(
          td.grossAmountMinor,
          initial.txCurrency,
        );
      } else {
        _unitsCtrl.text = td.units.toString();
        _priceOrGrossCtrl.text = MoneyFormatter.formatEditableDecimal(
          td.unitPrice,
          initial.txCurrency,
          maxFractionDigits: 8,
        );
      }
      _feeCtrl.text = MoneyFormatter.formatEditableMinorUnits(
        td.feeMinor,
        initial.txCurrency,
      );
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
    final isBuy = widget.mode == InvestmentEntryMode.buy;
    final isSell = widget.mode == InvestmentEntryMode.sell;
    final isDividend = widget.mode == InvestmentEntryMode.dividend;
    final hasAssets = widget.assets.isNotEmpty;
    final useNewAsset =
        !isSell && (!hasAssets || _assetId == _newAssetSentinel);
    final selectedAssetValue = hasAssets
        ? (widget.assets.any((a) => a.id == _assetId) ||
                (!isSell && _assetId == _newAssetSentinel)
            ? _assetId
            : widget.assets.first.id)
        : null;
    final selectedAsset = useNewAsset
        ? null
        : widget.assets.cast<Asset?>().firstWhere(
              (a) => a?.id == selectedAssetValue,
              orElse: () => null,
            );

    final acc = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _accountId,
          orElse: () => null,
        );
    final accCur = acc?.currency ?? 'IDR';
    final buyingPowerAsync = isBuy && _accountId != null
        ? ref.watch(accountCashBalanceFamily(_accountId!))
        : null;
    final heldUnitsAsync = isSell &&
            _accountId != null &&
            _categoryId != null &&
            selectedAsset != null
        ? ref.watch(
            assetPositionUnitsFamily((
              accountId: _accountId!,
              categoryId: _categoryId!,
              assetId: selectedAsset.id,
            )),
          )
        : null;
    final maxSellableUnits = _resolveMaxSellableUnits(
      heldUnits: heldUnitsAsync?.valueOrNull,
      assetId: selectedAsset?.id,
    );
    final enteredUnits = MoneyFormatter.parseDecimalInput(_unitsCtrl.text);
    final resolvedFeeMinor = _resolvedFeeMinor(accCur);
    final cashImpactMinor = _estimatedBuyImpactMinor(accCur);
    final sellProceedsMinor = _estimatedSellProceedsMinor(accCur);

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
        const SizedBox(height: AppSpacing.md),
        CategoryPickerField(
          label: 'Investment Category',
          selectedCategoryId: _categoryId,
          categories: widget.categories,
          onSelected: (v) => setState(() => _categoryId = v),
        ),
        const SizedBox(height: AppSpacing.md),
        if (hasAssets) ...[
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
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
                    if (!isSell)
                      const DropdownMenuItem(
                        value: _newAssetSentinel,
                        child: Text('+ New Asset (enter code & name)'),
                      ),
                  ],
                  onChanged: (v) => setState(() => _assetId = v),
                ),
              ),
              if (selectedAsset != null) ...[
                const SizedBox(width: AppSpacing.xs),
                IconButton(
                  tooltip: 'Edit asset name & code',
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  onPressed: () => _openEditAssetDialog(selectedAsset),
                ),
              ],
            ],
          ),
          if (isSell && selectedAsset != null && maxSellableUnits != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Available to sell: ${MoneyFormatter.formatDecimal(maxSellableUnits, maxFractionDigits: 8)} ${selectedAsset.ticker}',
                    style: AppTypography.bodySm(
                      color: maxSellableUnits <= Decimal.zero ||
                              (enteredUnits != null &&
                                  enteredUnits > maxSellableUnits)
                          ? colors.loss
                          : colors.onSurfaceMuted,
                      fontWeight: FontWeight.w600,
                      tabular: true,
                    ),
                  ),
                ),
                if (maxSellableUnits > Decimal.zero)
                  InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.full),
                    onTap: () => setState(() {
                      _unitsCtrl.text = MoneyFormatter.formatDecimal(
                        maxSellableUnits,
                        maxFractionDigits: 8,
                      ).replaceAll(',', '');
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.surfaceSunken,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        border: Border.all(color: colors.outline, width: 1),
                      ),
                      child: Text(
                        'Max',
                        style: AppTypography.labelSm(color: colors.primary),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
        ] else if (isSell) ...[
          LedgerCard(
            variant: LedgerCardVariant.sunken,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              'No assets held yet. Record a Buy order first.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (useNewAsset) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _tickerCtrl,
                  builder: (context, value, _) {
                    final dup = _findAssetByCode(value.text);
                    return TextField(
                      controller: _tickerCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: 'Asset Code / Ticker',
                        errorText: dup == null
                            ? null
                            : 'Already inputted (${dup.name})',
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _assetNameCtrl,
                  decoration: const InputDecoration(labelText: 'Asset Name'),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (!isDividend) ...[
          DecimalInputField(controller: _unitsCtrl, label: 'Units / Shares'),
          const SizedBox(height: AppSpacing.md),
        ],
        HeroMoneyInputField(
          controller: _priceOrGrossCtrl,
          currencyCode: accCur,
          allowDecimal: isDividend ? null : true,
          maxFractionDigits: isDividend ? null : 8,
          hintText: isDividend ? 'Gross Dividend Amount' : 'Unit Price',
        ),
        const SizedBox(height: AppSpacing.md),
        LedgerSegmentedControl<_TradeFeeMode>(
          options: [
            LedgerSegmentOption(
              value: _TradeFeeMode.fixed,
              label: 'Fee ($accCur)',
            ),
            const LedgerSegmentOption(
              value: _TradeFeeMode.percent,
              label: 'Fee (% of Gross)',
            ),
          ],
          selected: _feeMode,
          onChanged: (next) {
            if (next == _feeMode) return;
            final prevWasFixed = _feeMode == _TradeFeeMode.fixed;
            final parsed = MoneyFormatter.parseDecimalInput(
              _feeCtrl.text,
              currencyCode: prevWasFixed ? accCur : null,
            );
            setState(() {
              _feeMode = next;
              if (parsed != null) {
                _feeCtrl.text = next == _TradeFeeMode.fixed
                    ? MoneyFormatter.formatEditableDecimal(parsed, accCur)
                    : parsed.toString();
              }
            });
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        DecimalInputField(
          controller: _feeCtrl,
          currencyPrefix: _feeMode == _TradeFeeMode.percent ? '%' : accCur,
          label: _feeMode == _TradeFeeMode.percent
              ? (isDividend
                  ? 'Tax / Fee (% of Gross Dividend)'
                  : 'Brokerage Fee (% of Units × Price)')
              : (isDividend ? 'Tax / Fee' : 'Brokerage Fee'),
        ),
        if (_feeMode == _TradeFeeMode.percent && resolvedFeeMinor != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Calculated Fee: ${MoneyFormatter.formatMinorUnits(resolvedFeeMinor, accCur)}',
            style: AppTypography.bodySm(
              color: colors.onSurfaceMuted,
              tabular: true,
            ),
          ),
        ],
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
        if (sellProceedsMinor != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Estimated Proceeds: ${MoneyFormatter.formatMinorUnits(sellProceedsMinor, accCur, showPlusSign: true)}',
            style: AppTypography.bodySm(
              color: sellProceedsMinor >= 0 ? colors.gain : colors.loss,
              tabular: true,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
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
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _descCtrl,
          decoration: const InputDecoration(labelText: 'Note / Description'),
        ),
        const SizedBox(height: AppSpacing.lg),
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

  Decimal? _currentGrossMajor(String currency) {
    if (widget.mode == InvestmentEntryMode.dividend) {
      final gross = MoneyFormatter.parseDecimalInput(
        _priceOrGrossCtrl.text,
        currencyCode: currency,
      );
      return gross != null && gross > Decimal.zero ? gross : null;
    }
    final units = MoneyFormatter.parseDecimalInput(_unitsCtrl.text);
    final price = MoneyFormatter.parseDecimalInput(
      _priceOrGrossCtrl.text,
      currencyCode: currency,
    );
    if (units == null ||
        units <= Decimal.zero ||
        price == null ||
        price <= Decimal.zero) {
      return null;
    }
    return units * price;
  }

  int? _resolvedFeeMinor(String currency) {
    final trimmed = _feeCtrl.text.trim();
    final feeInput = trimmed.isEmpty
        ? Decimal.zero
        : MoneyFormatter.parseDecimalInput(
            trimmed,
            currencyCode: _feeMode == _TradeFeeMode.fixed ? currency : null,
          );
    if (feeInput == null || feeInput < Decimal.zero) return null;
    if (feeInput == Decimal.zero) return 0;

    if (_feeMode == _TradeFeeMode.fixed) {
      return DecimalMath.decimalToMinorUnits(feeInput, currency);
    }

    final grossMajor = _currentGrossMajor(currency);
    if (grossMajor == null) return 0;
    final feeMajor = DecimalMath.rationalToDecimal(
      (grossMajor * feeInput) / DecimalMath.hundred,
      scale: 12,
    );
    return DecimalMath.decimalToMinorUnits(feeMajor, currency);
  }

  int? _estimatedBuyImpactMinor(String currency) {
    if (widget.mode != InvestmentEntryMode.buy) return null;
    final grossMajor = _currentGrossMajor(currency);
    if (grossMajor == null) return null;
    final gross = DecimalMath.decimalToMinorUnits(grossMajor, currency);
    final feeMinor = _resolvedFeeMinor(currency) ?? 0;
    return gross + feeMinor;
  }

  int? _estimatedSellProceedsMinor(String currency) {
    if (widget.mode != InvestmentEntryMode.sell) return null;
    final grossMajor = _currentGrossMajor(currency);
    if (grossMajor == null) return null;
    final gross = DecimalMath.decimalToMinorUnits(grossMajor, currency);
    final feeMinor = _resolvedFeeMinor(currency) ?? 0;
    return gross - feeMinor;
  }

  Decimal? _resolveMaxSellableUnits({
    required Decimal? heldUnits,
    required String? assetId,
  }) {
    if (heldUnits == null || assetId == null) return null;
    final td = widget.initialTradeDetail;
    final sameTupleAsInitial = widget.initialTransaction != null &&
        widget.mode == InvestmentEntryMode.sell &&
        td != null &&
        _accountId == td.accountId &&
        _categoryId == td.categoryId &&
        assetId == td.assetId;
    return sameTupleAsInitial ? heldUnits + td.units : heldUnits;
  }

  Future<void> _submit() async {
    if (_accountId == null || _categoryId == null) {
      widget.onError('Select brokerage account and investment category.');
      return;
    }
    final acc = widget.accounts.firstWhere((a) => a.id == _accountId);
    final trimmedFee = _feeCtrl.text.trim();
    final feeDec = trimmedFee.isEmpty
        ? Decimal.zero
        : MoneyFormatter.parseDecimalInput(
            trimmedFee,
            currencyCode: _feeMode == _TradeFeeMode.fixed ? acc.currency : null,
          );
    if (feeDec == null || feeDec < Decimal.zero) {
      widget.onError('Enter a valid non-negative fee.');
      return;
    }
    if (_feeMode == _TradeFeeMode.percent &&
        _currentGrossMajor(acc.currency) == null) {
      widget.onError('Enter valid amount/units before percentage fee.');
      return;
    }
    final feeMinor = _resolvedFeeMinor(acc.currency) ?? 0;
    final initial = widget.initialTransaction;
    final occurredAt = initial == null
        ? normalizePickedDateToUtc(_selectedDate)
        : _selectedDate.toUtc();

    if (widget.mode == InvestmentEntryMode.dividend) {
      final grossDec = MoneyFormatter.parseDecimalInput(
        _priceOrGrossCtrl.text,
        currencyCode: acc.currency,
      );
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

    final units = MoneyFormatter.parseDecimalInput(_unitsCtrl.text);
    final unitPrice = MoneyFormatter.parseDecimalInput(
      _priceOrGrossCtrl.text,
      currencyCode: acc.currency,
    );
    if (units == null ||
        units <= Decimal.zero ||
        unitPrice == null ||
        unitPrice < Decimal.zero) {
      widget.onError('Enter valid units (> 0) and unit price.');
      return;
    }

    if (widget.mode == InvestmentEntryMode.sell) {
      if (widget.assets.isEmpty) {
        widget.onError('No assets held yet. Record a Buy order first.');
        return;
      }
      final sellAssetId = widget.assets.any((a) => a.id == _assetId)
          ? _assetId!
          : widget.assets.first.id;
      final heldUnits = ref
          .read(
            assetPositionUnitsFamily((
              accountId: _accountId!,
              categoryId: _categoryId!,
              assetId: sellAssetId,
            )),
          )
          .valueOrNull;
      final maxSellable = _resolveMaxSellableUnits(
        heldUnits: heldUnits,
        assetId: sellAssetId,
      );
      if (maxSellable != null && units > maxSellable) {
        final assetTicker = widget.assets
            .firstWhere((a) => a.id == sellAssetId)
            .ticker;
        widget.onError(
          'Insufficient units to sell. Available in ${acc.name}: ${MoneyFormatter.formatDecimal(maxSellable, maxFractionDigits: 8)} $assetTicker.',
        );
        return;
      }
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

  Asset? _findAssetByCode(String rawCode) {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) return null;
    return widget.assets.cast<Asset?>().firstWhere(
          (a) => a?.ticker.trim().toUpperCase() == code,
          orElse: () => null,
        );
  }

  Future<void> _openEditAssetDialog(Asset asset) {
    return showEditAssetDialog(
      context,
      initialTicker: asset.ticker,
      initialName: asset.name,
      onSave: ({required ticker, required name}) async {
        final res = await ref.read(investmentRepositoryProvider).updateAsset(
              assetId: asset.id,
              ticker: ticker,
              name: name,
            );
        return res.fold(
          onSuccess: (_) => null,
          onFailure: (f) => f.message,
        );
      },
    );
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

    final existing = _findAssetByCode(code);
    if (existing != null) {
      widget.onError(
        'Asset "$code" (${existing.name}) is already inputted. Select it from the Asset dropdown.',
      );
      return null;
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
