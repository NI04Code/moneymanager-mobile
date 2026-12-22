import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/asset_picker_field.dart';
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
    this.onAssetClassChanged,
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
  final ValueChanged<AssetClass>? onAssetClassChanged;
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
  AssetClass _newAssetClass = AssetClass.stock;
  AssetMarket? _newAssetMarket;
  bool _marketManuallyPicked = false;
  bool _tickerManuallyEdited = false;
  bool _useTotalPaidMode = false;
  final _tickerCtrl = TextEditingController();
  final _assetNameCtrl = TextEditingController();
  final _unitLabelCtrl = TextEditingController();
  final _interestRateCtrl = TextEditingController();
  DateTime? _maturityDate;
  final _unitsCtrl = TextEditingController();
  final _priceOrGrossCtrl = TextEditingController();
  final _feeCtrl = TextEditingController(text: '0');
  final _descCtrl = TextEditingController();
  final _memoCtrl = TextEditingController();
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
      final editAsset = widget.assets.cast<Asset?>().firstWhere(
            (a) => a?.id == td.assetId,
            orElse: () => null,
          );
      final editPriceCur = editAsset?.currency ?? initial.txCurrency;
      var effectiveUnitPrice = td.unitPrice;
      if (widget.mode != InvestmentEntryMode.dividend &&
          editAsset != null &&
          !editAsset.isPrincipalBased &&
          editPriceCur.toUpperCase() != initial.txCurrency.toUpperCase() &&
          td.units > Decimal.zero) {
        final sameCurMinor = DecimalMath.decimalToMinorUnits(
          td.units * td.unitPrice,
          initial.txCurrency,
        );
        if ((sameCurMinor - td.grossAmountMinor).abs() <= 1) {
          final convRate = ref.read(fxRateTableProvider).resolveRate(
                fromCurrency: initial.txCurrency,
                toCurrency: editPriceCur,
              );
          if (convRate != null) {
            effectiveUnitPrice = (td.unitPrice * convRate).round(scale: 8);
          }
        }
      }
      if (widget.mode == InvestmentEntryMode.dividend) {
        _priceOrGrossCtrl.text = MoneyFormatter.formatEditableMinorUnits(
          td.grossAmountMinor,
          initial.txCurrency,
        );
      } else if (editAsset != null && editAsset.isPrincipalBased) {
        _priceOrGrossCtrl.text = MoneyFormatter.formatEditableMinorUnits(
          td.grossAmountMinor,
          initial.txCurrency,
        );
      } else {
        _unitsCtrl.text = td.units.toString();
        _priceOrGrossCtrl.text = MoneyFormatter.formatEditableDecimal(
          effectiveUnitPrice,
          editPriceCur,
          maxFractionDigits: 8,
        );
      }
      _feeCtrl.text = MoneyFormatter.formatEditableMinorUnits(
        td.feeMinor,
        initial.txCurrency,
      );
      _descCtrl.text = initial.description;
      _memoCtrl.text = initial.note ?? '';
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
    _unitLabelCtrl.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  void _maybeAutoSuggestTicker() {
    if (!_newAssetClass.shouldSuggestCode || _tickerManuallyEdited) return;
    final suggested = AssetCodeSuggester.suggest(
      assetClass: _newAssetClass,
      name: _assetNameCtrl.text,
      existingCodes: widget.assets.map((a) => a.ticker),
    );
    if (_tickerCtrl.text != suggested) {
      _tickerCtrl.text = suggested;
    }
  }

  @override
  void dispose() {
    _unitsCtrl.removeListener(_onChanged);
    _priceOrGrossCtrl.removeListener(_onChanged);
    _feeCtrl.removeListener(_onChanged);
    _unitLabelCtrl.removeListener(_onChanged);
    _tickerCtrl.dispose();
    _assetNameCtrl.dispose();
    _unitLabelCtrl.dispose();
    _interestRateCtrl.dispose();
    _unitsCtrl.dispose();
    _priceOrGrossCtrl.dispose();
    _feeCtrl.dispose();
    _descCtrl.dispose();
    _memoCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isBuy = widget.mode == InvestmentEntryMode.buy;
    final isSell = widget.mode == InvestmentEntryMode.sell;
    final isDividend = widget.mode == InvestmentEntryMode.dividend;
    final ctx = _resolveActiveContext(isSell: isSell);
    final hasAssets = widget.assets.isNotEmpty;
    final useNewAsset = ctx.useNewAsset;
    final selectedAssetValue = ctx.selectedAssetValue;
    final selectedAsset = ctx.selectedAsset;
    final activeClass = ctx.activeClass;
    final activeArchetype = ctx.activeArchetype;
    widget.onAssetClassChanged?.call(activeClass);

    final acc = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _accountId,
          orElse: () => null,
        );
    final accCur = (acc?.currency ?? 'IDR').toUpperCase();
    final effectiveNewMarket = _newAssetMarket ??
        (accCur == 'IDR' ? AssetMarket.idx : AssetMarket.usGlobal);
    final selectedNewCurrency = _newAssetClass.supportsMarketSelection
        ? effectiveNewMarket.defaultCurrency
        : accCur;
    final priceCurrency = isDividend
        ? accCur
        : (useNewAsset
            ? selectedNewCurrency
            : (selectedAsset?.currency.toUpperCase() ?? accCur));
    final fxTable = (priceCurrency != accCur && !isDividend)
        ? ref.watch(fxRateTableProvider)
        : null;
    final fxRateToAccount = priceCurrency == accCur
        ? Decimal.one
        : fxTable?.resolveRate(
            fromCurrency: priceCurrency,
            toCurrency: accCur,
          );
    final isPrincipal = activeArchetype == InvestmentEntryArchetype.principalOnly;
    final isUnitManual = activeArchetype == InvestmentEntryArchetype.unitManual;
    final effectiveUnitLabel = _resolveEffectiveUnitLabel(
      useNewAsset: useNewAsset,
      activeClass: activeClass,
      selectedAsset: selectedAsset,
    );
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
    final enteredPrincipal = isPrincipal
        ? MoneyFormatter.parseDecimalInput(
            _priceOrGrossCtrl.text,
            currencyCode: priceCurrency,
          )
        : null;
    final grossInPriceCur = _currentGrossMajor(priceCurrency, activeArchetype);
    final resolvedFeeMinor = _resolvedFeeMinor(
      accCur: accCur,
      priceCur: priceCurrency,
      archetype: activeArchetype,
      fxRateToAccount: fxRateToAccount,
    );
    final cashImpactMinor = _estimatedBuyImpactMinor(
      accCur: accCur,
      priceCur: priceCurrency,
      archetype: activeArchetype,
      fxRateToAccount: fxRateToAccount,
    );
    final sellProceedsMinor = _estimatedSellProceedsMinor(
      accCur: accCur,
      priceCur: priceCurrency,
      archetype: activeArchetype,
      fxRateToAccount: fxRateToAccount,
    );
    final impliedUnitPrice = _impliedUnitPrice(
      priceCur: priceCurrency,
      activeArchetype: activeArchetype,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountDropdownField(
          label: 'Brokerage Account',
          value: _accountId,
          accounts: widget.accounts,
          onChanged: (v) => setState(() {
            _accountId = v;
            if (!_marketManuallyPicked) {
              _newAssetMarket = null;
            }
          }),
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
                child: AssetPickerField(
                  assets: widget.assets,
                  selectedValue: selectedAssetValue,
                  newAssetSentinel: _newAssetSentinel,
                  allowNewAsset: !isSell,
                  onSelected: (v) => setState(() {
                    _assetId = v;
                    if (v != _newAssetSentinel) {
                      _useTotalPaidMode = false;
                    }
                  }),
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
                    isPrincipal
                        ? 'Available principal: ${MoneyFormatter.formatMinorUnits(DecimalMath.decimalToMinorUnits(maxSellableUnits, accCur), accCur)}'
                        : isUnitManual && effectiveUnitLabel.isNotEmpty
                            ? 'Available to sell: ${MoneyFormatter.formatDecimal(maxSellableUnits, maxFractionDigits: 8)} $effectiveUnitLabel (${selectedAsset.ticker})'
                            : 'Available to sell: ${MoneyFormatter.formatDecimal(maxSellableUnits, maxFractionDigits: 8)} ${selectedAsset.ticker}',
                    style: AppTypography.bodySm(
                      color: maxSellableUnits <= Decimal.zero ||
                              (isPrincipal
                                  ? (enteredPrincipal != null &&
                                      enteredPrincipal > maxSellableUnits)
                                  : (enteredUnits != null &&
                                      enteredUnits > maxSellableUnits))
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
                      if (isPrincipal) {
                        _priceOrGrossCtrl.text =
                            MoneyFormatter.formatEditableDecimal(
                          maxSellableUnits,
                          accCur,
                          maxFractionDigits:
                              accCur.toUpperCase() == 'IDR' ? 0 : 2,
                        );
                      } else {
                        _unitsCtrl.text = MoneyFormatter.formatDecimal(
                          maxSellableUnits,
                          maxFractionDigits: 8,
                        ).replaceAll(',', '');
                      }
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
                flex: 3,
                child: DropdownButtonFormField<AssetClass>(
                  initialValue: _newAssetClass,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Asset Type'),
                  items: AssetClass.values
                      .map(
                        (c) => DropdownMenuItem(
                          value: c,
                          child: Text(
                            '${c.displayLabel} · ${switch (c.archetype) {
                              InvestmentEntryArchetype.marketSecurity =>
                                'Auto-synced',
                              InvestmentEntryArchetype.unitManual =>
                                'Manual price',
                              InvestmentEntryArchetype.principalOnly =>
                                'Principal',
                            }}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(growable: false),
                  onChanged: (next) {
                    if (next == null || next == _newAssetClass) return;
                    setState(() {
                      _newAssetClass = next;
                      _useTotalPaidMode = false;
                      if (next.archetype == InvestmentEntryArchetype.unitManual) {
                        _unitLabelCtrl.text = next.defaultUnitLabel;
                      } else {
                        _unitLabelCtrl.clear();
                      }
                      if (next != AssetClass.deposito &&
                          next != AssetClass.bond) {
                        _interestRateCtrl.clear();
                        _maturityDate = null;
                      }
                      if (!_tickerManuallyEdited) {
                        if (next.shouldSuggestCode) {
                          _tickerCtrl.text = AssetCodeSuggester.suggest(
                            assetClass: next,
                            name: _assetNameCtrl.text,
                            existingCodes: widget.assets.map((a) => a.ticker),
                          );
                        } else {
                          _tickerCtrl.clear();
                        }
                      }
                    });
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              if (_newAssetClass.supportsMarketSelection)
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<AssetMarket>(
                    initialValue: effectiveNewMarket,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Market'),
                    items: AssetMarket.values
                        .map(
                          (m) => DropdownMenuItem<AssetMarket>(
                            value: m,
                            child: Text(
                              m.displayLabel,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (next) {
                      if (next == null) return;
                      setState(() {
                        _marketManuallyPicked = true;
                        _newAssetMarket = next;
                      });
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _tickerCtrl,
                  builder: (context, value, _) {
                    final dup = _busy ? null : _findAssetByCode(value.text);
                    return TextField(
                      controller: _tickerCtrl,
                      maxLength: Asset.maxTickerLength,
                      inputFormatters: <TextInputFormatter>[
                        LengthLimitingTextInputFormatter(Asset.maxTickerLength),
                      ],
                      textCapitalization: TextCapitalization.characters,
                      onChanged: (v) {
                        _tickerManuallyEdited = v.trim().isNotEmpty;
                        if (!_marketManuallyPicked &&
                            v.trim().toUpperCase().endsWith('.JK')) {
                          setState(() => _newAssetMarket = AssetMarket.idx);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Asset Code / Ticker',
                        counterText: '',
                        hintText: _newAssetClass.shouldSuggestCode
                            ? 'e.g. ${_newAssetClass.codePrefix}-BCA'
                            : null,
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
                  onChanged: (_) => _maybeAutoSuggestTicker(),
                  decoration: InputDecoration(
                    labelText: 'Asset Name',
                    hintText: switch (_newAssetClass) {
                      AssetClass.commodity => 'e.g. Antam Gold',
                      AssetClass.deposito => 'e.g. BCA Deposito 3M',
                      AssetClass.mutualFund => 'e.g. Sucorinvest MM',
                      AssetClass.bond => 'e.g. ORI025T3',
                      _ => null,
                    },
                  ),
                ),
              ),
            ],
          ),
          if (_newAssetClass.archetype ==
              InvestmentEntryArchetype.unitManual) ...[
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _unitLabelCtrl,
              decoration: const InputDecoration(
                labelText: 'Unit Label (optional)',
                hintText: 'e.g. g, oz, UP, Lot',
              ),
            ),
          ],
          if (_newAssetClass == AssetClass.deposito ||
              _newAssetClass == AssetClass.bond) ...[
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DecimalInputField(
                    controller: _interestRateCtrl,
                    currencyPrefix: '%',
                    label: 'Rate (% p.a.)',
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.regular),
                    onTap: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate:
                            _maturityDate ?? now.add(const Duration(days: 90)),
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null && mounted) {
                        setState(() => _maturityDate = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: 'Maturity (optional)',
                        suffixIcon: _maturityDate != null
                            ? IconButton(
                                icon: const Icon(Icons.close, size: 16),
                                onPressed: () =>
                                    setState(() => _maturityDate = null),
                              )
                            : const Icon(Icons.event_outlined, size: 18),
                      ),
                      child: Text(
                        _maturityDate == null
                            ? 'Not set'
                            : MaterialLocalizations.of(context)
                                .formatMediumDate(_maturityDate!),
                        style: AppTypography.bodySm(
                          color: _maturityDate == null
                              ? colors.onSurfaceMuted
                              : colors.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
        ],
        if (!isDividend && !isPrincipal) ...[
          DecimalInputField(
            controller: _unitsCtrl,
            label: isUnitManual
                ? (effectiveUnitLabel == 'g'
                    ? 'Weight (grams)'
                    : 'Units ($effectiveUnitLabel)')
                : 'Units / Shares',
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        if (!isDividend && isUnitManual) ...[
          LedgerSegmentedControl<bool>(
            options: [
              LedgerSegmentOption(
                value: false,
                label: 'Price / ${effectiveUnitLabel.isEmpty ? 'unit' : effectiveUnitLabel}',
              ),
              LedgerSegmentOption(
                value: true,
                label: isBuy ? 'Total Paid' : 'Total Proceeds',
              ),
            ],
            selected: _useTotalPaidMode,
            onChanged: (next) => setState(() => _useTotalPaidMode = next),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        HeroMoneyInputField(
          controller: _priceOrGrossCtrl,
          currencyCode: priceCurrency,
          allowDecimal: isDividend || isPrincipal ? null : true,
          maxFractionDigits: isDividend || isPrincipal ? null : 8,
          hintText: isDividend
              ? (isPrincipal ? 'Gross Interest / Yield' : 'Gross Dividend Amount')
              : isPrincipal
                  ? (isSell ? 'Redeem Principal Amount' : 'Principal Amount')
                  : (isUnitManual && _useTotalPaidMode
                      ? (isBuy
                          ? 'Total Paid (excl. fee)'
                          : 'Total Proceeds (excl. fee)')
                      : (isUnitManual && effectiveUnitLabel.isNotEmpty
                          ? 'Price per $effectiveUnitLabel'
                          : 'Unit Price')),
        ),
        if (impliedUnitPrice != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Implied Price / ${effectiveUnitLabel.isEmpty ? 'unit' : effectiveUnitLabel}: '
            '$priceCurrency ${MoneyFormatter.formatDecimal(impliedUnitPrice, maxFractionDigits: 2)}',
            style: AppTypography.bodySm(
              color: colors.onSurfaceMuted,
              tabular: true,
            ),
          ),
        ],
        if (priceCurrency != accCur && !isDividend) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            fxRateToAccount == null
                ? 'Requires cached FX rate ($priceCurrency → $accCur) on submit.'
                : grossInPriceCur != null
                    ? 'Converted ($priceCurrency → $accCur @ ${MoneyFormatter.formatDecimal(fxRateToAccount, maxFractionDigits: 4)}): '
                        '${MoneyFormatter.formatMinorUnits(DecimalMath.decimalToMinorUnits(grossInPriceCur * fxRateToAccount, accCur), accCur)}'
                    : 'Quoted in $priceCurrency · converted to $accCur at ${MoneyFormatter.formatDecimal(fxRateToAccount, maxFractionDigits: 4)}',
            style: AppTypography.bodySm(
              color: fxRateToAccount == null
                  ? colors.loss
                  : colors.onSurfaceMuted,
              tabular: true,
            ),
          ),
        ],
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
                  ? (isPrincipal
                      ? 'Tax / Fee (% of Gross Interest)'
                      : 'Tax / Fee (% of Gross Dividend)')
                  : (isPrincipal
                      ? 'Admin Fee (% of Principal)'
                      : 'Brokerage Fee (% of Units × Price)'))
              : (isDividend
                  ? 'Tax / Fee'
                  : (isPrincipal ? 'Admin / Placement Fee' : 'Brokerage Fee')),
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
        RecordTitleAndMemoFields(
          titleController: _descCtrl,
          memoController: _memoCtrl,
          titleLabel: 'Title / Description',
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            widget.initialTransaction != null
                ? 'Save Changes'
                : switch (widget.mode) {
                    InvestmentEntryMode.buy => isPrincipal
                        ? 'Record ${activeClass.displayLabel}'
                        : 'Record Buy Order',
                    InvestmentEntryMode.sell =>
                      isPrincipal ? 'Record Redemption' : 'Record Sell Order',
                    InvestmentEntryMode.dividend =>
                      isPrincipal ? 'Record Interest / Yield' : 'Record Dividend',
                  },
          ),
        ),
      ],
    );
  }

  ({
    bool useNewAsset,
    String? selectedAssetValue,
    Asset? selectedAsset,
    AssetClass activeClass,
    InvestmentEntryArchetype activeArchetype,
  }) _resolveActiveContext({required bool isSell}) {
    final hasAssets = widget.assets.isNotEmpty;
    final useNew = !isSell && (!hasAssets || _assetId == _newAssetSentinel);
    final selectedValue = hasAssets
        ? (widget.assets.any((a) => a.id == _assetId) ||
                (!isSell && _assetId == _newAssetSentinel)
            ? _assetId
            : widget.assets.first.id)
        : null;
    final selected = useNew
        ? null
        : widget.assets.cast<Asset?>().firstWhere(
              (a) => a?.id == selectedValue,
              orElse: () => null,
            );
    final activeClass = useNew
        ? _newAssetClass
        : (selected?.assetClass ?? AssetClass.stock);
    return (
      useNewAsset: useNew,
      selectedAssetValue: selectedValue,
      selectedAsset: selected,
      activeClass: activeClass,
      activeArchetype: activeClass.archetype,
    );
  }

  String _resolveEffectiveUnitLabel({
    required bool useNewAsset,
    required AssetClass activeClass,
    required Asset? selectedAsset,
  }) {
    if (useNewAsset) {
      final typed = _unitLabelCtrl.text.trim();
      return typed.isNotEmpty ? typed : activeClass.defaultUnitLabel;
    }
    return selectedAsset?.effectiveUnitLabel ?? activeClass.defaultUnitLabel;
  }

  Decimal? _impliedUnitPrice({
    required String priceCur,
    required InvestmentEntryArchetype activeArchetype,
  }) {
    if (widget.mode == InvestmentEntryMode.dividend ||
        activeArchetype != InvestmentEntryArchetype.unitManual ||
        !_useTotalPaidMode) {
      return null;
    }
    final units = MoneyFormatter.parseDecimalInput(_unitsCtrl.text);
    final total = MoneyFormatter.parseDecimalInput(
      _priceOrGrossCtrl.text,
      currencyCode: priceCur,
    );
    if (units == null ||
        units <= Decimal.zero ||
        total == null ||
        total <= Decimal.zero) {
      return null;
    }
    return DecimalMath.rationalToDecimal(total / units, scale: 10);
  }

  Decimal? _currentGrossMajor(
    String priceCurrency,
    InvestmentEntryArchetype archetype,
  ) {
    if (widget.mode == InvestmentEntryMode.dividend ||
        archetype == InvestmentEntryArchetype.principalOnly) {
      final gross = MoneyFormatter.parseDecimalInput(
        _priceOrGrossCtrl.text,
        currencyCode: priceCurrency,
      );
      return gross != null && gross > Decimal.zero ? gross : null;
    }
    final units = MoneyFormatter.parseDecimalInput(_unitsCtrl.text);
    final priceOrTotal = MoneyFormatter.parseDecimalInput(
      _priceOrGrossCtrl.text,
      currencyCode: priceCurrency,
    );
    if (units == null ||
        units <= Decimal.zero ||
        priceOrTotal == null ||
        priceOrTotal <= Decimal.zero) {
      return null;
    }
    if (archetype == InvestmentEntryArchetype.unitManual && _useTotalPaidMode) {
      return priceOrTotal;
    }
    return units * priceOrTotal;
  }

  int? _resolvedFeeMinor({
    required String accCur,
    required String priceCur,
    required InvestmentEntryArchetype archetype,
    required Decimal? fxRateToAccount,
  }) {
    final trimmed = _feeCtrl.text.trim();
    final feeInput = trimmed.isEmpty
        ? Decimal.zero
        : MoneyFormatter.parseDecimalInput(
            trimmed,
            currencyCode: _feeMode == _TradeFeeMode.fixed ? accCur : null,
          );
    if (feeInput == null || feeInput < Decimal.zero) return null;
    if (feeInput == Decimal.zero) return 0;

    if (_feeMode == _TradeFeeMode.fixed) {
      return DecimalMath.decimalToMinorUnits(feeInput, accCur);
    }

    final grossPriceMajor = _currentGrossMajor(priceCur, archetype);
    if (grossPriceMajor == null || fxRateToAccount == null) return 0;
    final grossAccountMajor = grossPriceMajor * fxRateToAccount;
    final feeMajor = DecimalMath.rationalToDecimal(
      (grossAccountMajor * feeInput) / DecimalMath.hundred,
      scale: 12,
    );
    return DecimalMath.decimalToMinorUnits(feeMajor, accCur);
  }

  int? _estimatedBuyImpactMinor({
    required String accCur,
    required String priceCur,
    required InvestmentEntryArchetype archetype,
    required Decimal? fxRateToAccount,
  }) {
    if (widget.mode != InvestmentEntryMode.buy) return null;
    final grossPriceMajor = _currentGrossMajor(priceCur, archetype);
    if (grossPriceMajor == null || fxRateToAccount == null) return null;
    final gross = DecimalMath.decimalToMinorUnits(
      grossPriceMajor * fxRateToAccount,
      accCur,
    );
    final feeMinor = _resolvedFeeMinor(
          accCur: accCur,
          priceCur: priceCur,
          archetype: archetype,
          fxRateToAccount: fxRateToAccount,
        ) ??
        0;
    return gross + feeMinor;
  }

  int? _estimatedSellProceedsMinor({
    required String accCur,
    required String priceCur,
    required InvestmentEntryArchetype archetype,
    required Decimal? fxRateToAccount,
  }) {
    if (widget.mode != InvestmentEntryMode.sell) return null;
    final grossPriceMajor = _currentGrossMajor(priceCur, archetype);
    if (grossPriceMajor == null || fxRateToAccount == null) return null;
    final gross = DecimalMath.decimalToMinorUnits(
      grossPriceMajor * fxRateToAccount,
      accCur,
    );
    final feeMinor = _resolvedFeeMinor(
          accCur: accCur,
          priceCur: priceCur,
          archetype: archetype,
          fxRateToAccount: fxRateToAccount,
        ) ??
        0;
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
    final accCur = acc.currency.toUpperCase();
    final ctx = _resolveActiveContext(
      isSell: widget.mode == InvestmentEntryMode.sell,
    );
    final activeArchetype = ctx.activeArchetype;
    final defaultMarket =
        accCur == 'IDR' ? AssetMarket.idx : AssetMarket.usGlobal;
    final effectiveNewMarket = _newAssetMarket ?? defaultMarket;
    final newAssetCurrency = _newAssetClass.supportsMarketSelection
        ? effectiveNewMarket.defaultCurrency
        : accCur;
    final priceCurrency = widget.mode == InvestmentEntryMode.dividend
        ? accCur
        : (ctx.useNewAsset
            ? newAssetCurrency
            : (ctx.selectedAsset?.currency.toUpperCase() ?? accCur));
    final fxRateToAccount = priceCurrency == accCur
        ? Decimal.one
        : ref.read(fxRateTableProvider).resolveRate(
              fromCurrency: priceCurrency,
              toCurrency: accCur,
            );
    final trimmedFee = _feeCtrl.text.trim();
    final feeDec = trimmedFee.isEmpty
        ? Decimal.zero
        : MoneyFormatter.parseDecimalInput(
            trimmedFee,
            currencyCode: _feeMode == _TradeFeeMode.fixed ? accCur : null,
          );
    if (feeDec == null || feeDec < Decimal.zero) {
      widget.onError('Enter a valid non-negative fee.');
      return;
    }
    if (_feeMode == _TradeFeeMode.percent &&
        (_currentGrossMajor(priceCurrency, activeArchetype) == null ||
            fxRateToAccount == null)) {
      widget.onError('Enter valid amount/units before percentage fee.');
      return;
    }
    final feeMinor = _resolvedFeeMinor(
          accCur: accCur,
          priceCur: priceCurrency,
          archetype: activeArchetype,
          fxRateToAccount: fxRateToAccount,
        ) ??
        0;
    final initial = widget.initialTransaction;
    final occurredAt = initial == null
        ? normalizePickedDateToUtc(_selectedDate)
        : _selectedDate.toUtc();
    final memo = normalizeOptionalMemo(_memoCtrl.text);

    if (widget.mode == InvestmentEntryMode.dividend) {
      final grossDec = MoneyFormatter.parseDecimalInput(
        _priceOrGrossCtrl.text,
        currencyCode: acc.currency,
      );
      if (grossDec == null || grossDec <= Decimal.zero) {
        widget.onError(
          activeArchetype == InvestmentEntryArchetype.principalOnly
              ? 'Enter a valid positive interest / yield amount.'
              : 'Enter a valid positive dividend amount.',
        );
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
                  note: memo,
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
                  note: memo,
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

    late final Decimal units;
    late final Decimal unitPrice;
    if (activeArchetype == InvestmentEntryArchetype.principalOnly) {
      final principalDec = MoneyFormatter.parseDecimalInput(
        _priceOrGrossCtrl.text,
        currencyCode: priceCurrency,
      );
      if (principalDec == null || principalDec <= Decimal.zero) {
        widget.onError('Enter a valid positive principal amount.');
        return;
      }
      units = principalDec;
      unitPrice = Decimal.one;
    } else if (activeArchetype == InvestmentEntryArchetype.unitManual &&
        _useTotalPaidMode) {
      final parsedUnits = MoneyFormatter.parseDecimalInput(_unitsCtrl.text);
      final totalDec = MoneyFormatter.parseDecimalInput(
        _priceOrGrossCtrl.text,
        currencyCode: priceCurrency,
      );
      final allowZeroTotal = widget.mode == InvestmentEntryMode.sell;
      if (parsedUnits == null ||
          parsedUnits <= Decimal.zero ||
          totalDec == null ||
          (allowZeroTotal ? totalDec < Decimal.zero : totalDec <= Decimal.zero)) {
        widget.onError('Enter valid units (> 0) and total amount.');
        return;
      }
      units = parsedUnits;
      unitPrice = totalDec == Decimal.zero
          ? Decimal.zero
          : DecimalMath.rationalToDecimal(totalDec / parsedUnits, scale: 10);
    } else {
      final parsedUnits = MoneyFormatter.parseDecimalInput(_unitsCtrl.text);
      final parsedPrice = MoneyFormatter.parseDecimalInput(
        _priceOrGrossCtrl.text,
        currencyCode: priceCurrency,
      );
      if (parsedUnits == null ||
          parsedUnits <= Decimal.zero ||
          parsedPrice == null ||
          parsedPrice < Decimal.zero) {
        widget.onError('Enter valid units (> 0) and unit price.');
        return;
      }
      units = parsedUnits;
      unitPrice = parsedPrice;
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
        final sellAsset =
            widget.assets.firstWhere((a) => a.id == sellAssetId);
        if (sellAsset.isPrincipalBased) {
          final availMinor =
              DecimalMath.decimalToMinorUnits(maxSellable, acc.currency);
          widget.onError(
            'Insufficient principal to redeem. Available in ${acc.name}: ${MoneyFormatter.formatMinorUnits(availMinor, acc.currency)}.',
          );
        } else {
          widget.onError(
            'Insufficient units to sell. Available in ${acc.name}: ${MoneyFormatter.formatDecimal(maxSellable, maxFractionDigits: 8)} ${sellAsset.ticker}.',
          );
        }
        return;
      }
    }

    setState(() => _busy = true);
    try {
      final assetId = await _resolveOrCreateAssetId(
        acc: acc,
        initialPrice: activeArchetype == InvestmentEntryArchetype.principalOnly
            ? Decimal.one
            : (unitPrice > Decimal.zero ? unitPrice : null),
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
                      note: memo,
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
                      note: memo,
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
                    note: memo,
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
                    note: memo,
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
    final showUnitLabel =
        asset.archetype == InvestmentEntryArchetype.unitManual;
    final showRateAndMaturity = asset.assetClass == AssetClass.deposito ||
        asset.assetClass == AssetClass.bond;
    return showEditAssetDialog(
      context,
      initialTicker: asset.ticker,
      initialName: asset.name,
      initialAssetClassValue: asset.assetClass.dbValue,
      assetClassOptions: AssetClass.editOptions,
      initialMarketValue: asset.inferredMarket.dbValue,
      marketOptions: AssetMarket.editOptions,
      showMarketSelector: asset.assetClass.supportsMarketSelection,
      showUnitLabelField: showUnitLabel,
      showRateAndMaturityFields: showRateAndMaturity,
      initialUnitLabel: asset.unitLabel ??
          (asset.effectiveUnitLabel.isEmpty ? null : asset.effectiveUnitLabel),
      initialInterestRateBps: asset.interestRateBps,
      initialMaturityDate: asset.maturityDate,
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
      onSaveWithMetadata: ({
        required ticker,
        required name,
        assetClassValue,
        marketValue,
        unitLabel,
        interestRateBps,
        maturityDate,
        clearUnitLabel = false,
        clearInterestRateBps = false,
        clearMaturityDate = false,
      }) async {
        final nextClass = assetClassValue == null
            ? asset.assetClass
            : AssetClass.fromDb(assetClassValue);
        final pickedMarket = nextClass.supportsMarketSelection &&
                marketValue != null
            ? AssetMarket.fromDb(marketValue)
            : null;
        final normalizedTicker = pickedMarket == null
            ? ticker
            : pickedMarket.normalizeTicker(ticker);
        final res = await ref.read(investmentRepositoryProvider).updateAsset(
              assetId: asset.id,
              ticker: normalizedTicker,
              name: name,
              assetClass: assetClassValue == null ? null : nextClass,
              currency: pickedMarket?.defaultCurrency,
              clearExternalId: pickedMarket != null,
              unitLabel: unitLabel,
              interestRateBps: interestRateBps,
              maturityDate: maturityDate,
              clearUnitLabel: clearUnitLabel,
              clearInterestRateBps: clearInterestRateBps,
              clearMaturityDate: clearMaturityDate,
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

    final accCur = acc.currency.toUpperCase();
    final effectiveNewMarket = _newAssetMarket ??
        (accCur == 'IDR' ? AssetMarket.idx : AssetMarket.usGlobal);
    final rawCode = _tickerCtrl.text.trim().toUpperCase();
    final code = _newAssetClass.supportsMarketSelection
        ? effectiveNewMarket.normalizeTicker(rawCode)
        : rawCode;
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

    int? interestRateBps;
    if (_newAssetClass == AssetClass.deposito ||
        _newAssetClass == AssetClass.bond) {
      final rawRate = _interestRateCtrl.text.trim();
      if (rawRate.isNotEmpty) {
        final ratePct = MoneyFormatter.parseDecimalInput(rawRate);
        if (ratePct == null ||
            ratePct < Decimal.zero ||
            ratePct > Decimal.fromInt(1000)) {
          widget.onError('Enter a valid annual interest rate (0–1000%).');
          return null;
        }
        interestRateBps =
            (ratePct * DecimalMath.hundred).round().toBigInt().toInt();
      }
    }

    final trimmedUnitLabel = _unitLabelCtrl.text.trim();
    final unitLabel =
        _newAssetClass.archetype == InvestmentEntryArchetype.unitManual &&
                trimmedUnitLabel.isNotEmpty
            ? trimmedUnitLabel
            : null;
    final newAssetCurrency = _newAssetClass.supportsMarketSelection
        ? effectiveNewMarket.defaultCurrency
        : accCur;

    final res = await ref.read(investmentRepositoryProvider).createAsset(
          ticker: code,
          name: name,
          assetClass: _newAssetClass,
          currency: newAssetCurrency,
          priceSource: _newAssetClass.defaultPriceSource,
          initialPrice: initialPrice,
          isManualOverride: _newAssetClass.isManualValuationByDefault,
          unitLabel: unitLabel,
          interestRateBps: interestRateBps,
          maturityDate: (_newAssetClass == AssetClass.deposito ||
                  _newAssetClass == AssetClass.bond)
              ? _maturityDate?.toUtc()
              : null,
        );
    return res.fold(
      onSuccess: (created) {
        if (mounted) {
          setState(() => _assetId = created.id);
        }
        return created.id;
      },
      onFailure: (f) {
        widget.onError(f.message);
        return null;
      },
    );
  }
}
