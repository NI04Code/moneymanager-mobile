import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/utils/currency_input_formatter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';

typedef EditAssetClassOption = ({
  String value,
  String label,
  bool showMarketSelector,
  bool showUnitLabel,
  bool showRateAndMaturity,
  String? defaultUnitLabel,
});

typedef EditAssetMarketOption = ({
  String value,
  String label,
});

/// Shared dialog allowing users to register a new asset outside a trade form.
Future<void> showCreateAssetDialog(
  BuildContext context, {
  required List<EditAssetClassOption> assetClassOptions,
  required List<EditAssetMarketOption> marketOptions,
  required String defaultBaseCurrency,
  String? initialAssetClassValue,
  String? initialMarketValue,
  Set<String> existingTickers = const {},
  String Function(String assetClassValue, String name)? suggestTicker,
  required Future<String?> Function({
    required String ticker,
    required String name,
    required String assetClassValue,
    String? marketValue,
    Decimal? initialPrice,
    String? unitLabel,
    int? interestRateBps,
    DateTime? maturityDate,
  }) onCreate,
}) {
  final firstClass = initialAssetClassValue ?? assetClassOptions.first.value;
  final firstOpt = assetClassOptions.firstWhere(
    (o) => o.value == firstClass,
    orElse: () => assetClassOptions.first,
  );
  return showDialog<void>(
    context: context,
    builder: (_) => _EditAssetDialog(
      title: 'Register Asset',
      submitLabel: 'Register',
      isCreateMode: true,
      initialTicker: '',
      initialName: '',
      initialAssetClassValue: firstOpt.value,
      assetClassOptions: assetClassOptions,
      initialMarketValue: initialMarketValue ?? marketOptions.first.value,
      marketOptions: marketOptions,
      defaultBaseCurrency: defaultBaseCurrency,
      showMarketSelector: firstOpt.showMarketSelector,
      showUnitLabelField: firstOpt.showUnitLabel,
      showRateAndMaturityFields: firstOpt.showRateAndMaturity,
      initialUnitLabel: firstOpt.defaultUnitLabel,
      existingTickers: existingTickers,
      suggestTicker: suggestTicker,
      onCreate: onCreate,
    ),
  );
}

/// Shared dialog allowing users to correct an asset's type/category, market,
/// code, description, and non-exchange metadata (unit label, rate, maturity date).
Future<void> showEditAssetDialog(
  BuildContext context, {
  required String initialTicker,
  required String initialName,
  String? initialAssetClassValue,
  List<EditAssetClassOption>? assetClassOptions,
  String? initialMarketValue,
  List<EditAssetMarketOption>? marketOptions,
  bool showMarketSelector = false,
  bool showUnitLabelField = false,
  bool showRateAndMaturityFields = false,
  String? initialUnitLabel,
  int? initialInterestRateBps,
  DateTime? initialMaturityDate,
  Future<String?> Function({
    required String ticker,
    required String name,
  })? onSave,
  Future<String?> Function({
    required String ticker,
    required String name,
    String? assetClassValue,
    String? marketValue,
    String? unitLabel,
    int? interestRateBps,
    DateTime? maturityDate,
    bool clearUnitLabel,
    bool clearInterestRateBps,
    bool clearMaturityDate,
  })? onSaveWithMetadata,
}) {
  assert(onSave != null || onSaveWithMetadata != null);
  return showDialog<void>(
    context: context,
    builder: (_) => _EditAssetDialog(
      title: 'Edit Asset',
      submitLabel: 'Save',
      isCreateMode: false,
      initialTicker: initialTicker,
      initialName: initialName,
      initialAssetClassValue: initialAssetClassValue,
      assetClassOptions: assetClassOptions,
      initialMarketValue: initialMarketValue,
      marketOptions: marketOptions,
      showMarketSelector: showMarketSelector,
      showUnitLabelField: showUnitLabelField,
      showRateAndMaturityFields: showRateAndMaturityFields,
      initialUnitLabel: initialUnitLabel,
      initialInterestRateBps: initialInterestRateBps,
      initialMaturityDate: initialMaturityDate,
      onSave: onSave,
      onSaveWithMetadata: onSaveWithMetadata,
    ),
  );
}

class _EditAssetDialog extends StatefulWidget {
  const _EditAssetDialog({
    required this.title,
    required this.submitLabel,
    required this.isCreateMode,
    required this.initialTicker,
    required this.initialName,
    this.initialAssetClassValue,
    this.assetClassOptions,
    this.initialMarketValue,
    this.marketOptions,
    this.defaultBaseCurrency = 'IDR',
    required this.showMarketSelector,
    required this.showUnitLabelField,
    required this.showRateAndMaturityFields,
    this.initialUnitLabel,
    this.initialInterestRateBps,
    this.initialMaturityDate,
    this.existingTickers = const {},
    this.suggestTicker,
    this.onCreate,
    this.onSave,
    this.onSaveWithMetadata,
  });

  final String title;
  final String submitLabel;
  final bool isCreateMode;
  final String initialTicker;
  final String initialName;
  final String? initialAssetClassValue;
  final List<EditAssetClassOption>? assetClassOptions;
  final String? initialMarketValue;
  final List<EditAssetMarketOption>? marketOptions;
  final String defaultBaseCurrency;
  final bool showMarketSelector;
  final bool showUnitLabelField;
  final bool showRateAndMaturityFields;
  final String? initialUnitLabel;
  final int? initialInterestRateBps;
  final DateTime? initialMaturityDate;
  final Set<String> existingTickers;
  final String Function(String assetClassValue, String name)? suggestTicker;
  final Future<String?> Function({
    required String ticker,
    required String name,
    required String assetClassValue,
    String? marketValue,
    Decimal? initialPrice,
    String? unitLabel,
    int? interestRateBps,
    DateTime? maturityDate,
  })? onCreate;
  final Future<String?> Function({
    required String ticker,
    required String name,
  })? onSave;
  final Future<String?> Function({
    required String ticker,
    required String name,
    String? assetClassValue,
    String? marketValue,
    String? unitLabel,
    int? interestRateBps,
    DateTime? maturityDate,
    bool clearUnitLabel,
    bool clearInterestRateBps,
    bool clearMaturityDate,
  })? onSaveWithMetadata;

  @override
  State<_EditAssetDialog> createState() => _EditAssetDialogState();
}

class _EditAssetDialogState extends State<_EditAssetDialog> {
  late final TextEditingController _tickerCtrl =
      TextEditingController(text: widget.initialTicker);
  late final TextEditingController _nameCtrl =
      TextEditingController(text: widget.initialName);
  late String? _selectedAssetClassValue = widget.initialAssetClassValue;
  late String? _selectedMarketValue = widget.initialMarketValue;
  late final TextEditingController _unitLabelCtrl =
      TextEditingController(text: widget.initialUnitLabel ?? '');
  late final TextEditingController _rateCtrl = TextEditingController(
    text: widget.initialInterestRateBps == null
        ? ''
        : (Decimal.fromInt(widget.initialInterestRateBps!) /
                Decimal.fromInt(100))
            .toDecimal()
            .toString(),
  );
  final _initialPriceCtrl = TextEditingController();
  late DateTime? _maturityDate = widget.initialMaturityDate?.toLocal();
  bool _tickerManuallyEdited = false;
  bool _saving = false;
  String? _error;

  String get _effectivePriceCurrency {
    if (_showMarketSelector) {
      return _selectedMarketValue == 'idx' ? 'IDR' : 'USD';
    }
    return widget.defaultBaseCurrency.toUpperCase();
  }

  bool get _isDuplicateTicker {
    if (!widget.isCreateMode) return false;
    final code = _tickerCtrl.text.trim().toUpperCase();
    return code.isNotEmpty && widget.existingTickers.contains(code);
  }

  void _maybeSuggestTicker() {
    if (!widget.isCreateMode || _tickerManuallyEdited) return;
    final suggester = widget.suggestTicker;
    final classVal = _selectedAssetClassValue;
    if (suggester == null || classVal == null) return;
    final next = suggester(classVal, _nameCtrl.text);
    if (next.isNotEmpty && _tickerCtrl.text != next) {
      _tickerCtrl.text = next;
    }
  }

  EditAssetClassOption? get _activeClassOption {
    final opts = widget.assetClassOptions;
    final val = _selectedAssetClassValue;
    if (opts == null || val == null) return null;
    for (final opt in opts) {
      if (opt.value == val) return opt;
    }
    return null;
  }

  bool get _showMarketSelector =>
      (_activeClassOption?.showMarketSelector ?? widget.showMarketSelector) &&
      (widget.marketOptions?.isNotEmpty ?? false);

  bool get _showUnitLabel =>
      _activeClassOption?.showUnitLabel ?? widget.showUnitLabelField;

  bool get _showRateAndMaturity =>
      _activeClassOption?.showRateAndMaturity ??
      widget.showRateAndMaturityFields;

  @override
  void dispose() {
    _tickerCtrl.dispose();
    _nameCtrl.dispose();
    _unitLabelCtrl.dispose();
    _rateCtrl.dispose();
    _initialPriceCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;

    int? parsedRateBps;
    if (_showRateAndMaturity) {
      final rawRate = _rateCtrl.text.trim();
      if (rawRate.isNotEmpty) {
        final dec = MoneyFormatter.parseDecimalInput(rawRate);
        if (dec == null || dec < Decimal.zero || dec > Decimal.fromInt(1000)) {
          setState(
            () => _error = 'Enter a valid interest rate between 0 and 1000%.',
          );
          return;
        }
        parsedRateBps = (dec * Decimal.fromInt(100)).round().toBigInt().toInt();
      }
    }

    Decimal? parsedInitialPrice;
    if (widget.isCreateMode && !_showRateAndMaturity) {
      final rawPrice = _initialPriceCtrl.text.trim();
      if (rawPrice.isNotEmpty) {
        final dec = MoneyFormatter.parseDecimalInput(
          rawPrice,
          currencyCode: _effectivePriceCurrency,
        );
        if (dec == null || dec < Decimal.zero) {
          setState(() => _error = 'Enter a valid non-negative starting price.');
          return;
        }
        parsedInitialPrice = dec;
      }
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final String? errorMsg;
      if (widget.isCreateMode && widget.onCreate != null) {
        final unitTrimmed = _unitLabelCtrl.text.trim();
        errorMsg = await widget.onCreate!(
          ticker: _tickerCtrl.text,
          name: _nameCtrl.text,
          assetClassValue: _selectedAssetClassValue ?? '',
          marketValue: _showMarketSelector ? _selectedMarketValue : null,
          initialPrice: parsedInitialPrice,
          unitLabel:
              _showUnitLabel && unitTrimmed.isNotEmpty ? unitTrimmed : null,
          interestRateBps: _showRateAndMaturity ? parsedRateBps : null,
          maturityDate: _showRateAndMaturity ? _maturityDate : null,
        );
      } else {
        final classChanged = _selectedAssetClassValue != null &&
            _selectedAssetClassValue != widget.initialAssetClassValue;
        final marketChanged = _showMarketSelector &&
            _selectedMarketValue != null &&
            _selectedMarketValue != widget.initialMarketValue;
        if (widget.onSaveWithMetadata != null &&
            (classChanged ||
                marketChanged ||
                _showUnitLabel ||
                _showRateAndMaturity)) {
          final unitTrimmed = _unitLabelCtrl.text.trim();
          final clearUnit = !_showUnitLabel
              ? classChanged
              : unitTrimmed.isEmpty;
          final clearRate = !_showRateAndMaturity
              ? classChanged
              : _rateCtrl.text.trim().isEmpty;
          final clearMat = !_showRateAndMaturity
              ? classChanged
              : _maturityDate == null;
          errorMsg = await widget.onSaveWithMetadata!(
            ticker: _tickerCtrl.text,
            name: _nameCtrl.text,
            assetClassValue: classChanged ? _selectedAssetClassValue : null,
            marketValue: marketChanged ? _selectedMarketValue : null,
            unitLabel:
                _showUnitLabel && unitTrimmed.isNotEmpty ? unitTrimmed : null,
            interestRateBps: _showRateAndMaturity ? parsedRateBps : null,
            maturityDate: _showRateAndMaturity ? _maturityDate : null,
            clearUnitLabel: clearUnit,
            clearInterestRateBps: clearRate,
            clearMaturityDate: clearMat,
          );
        } else {
          errorMsg = await widget.onSave!(
            ticker: _tickerCtrl.text,
            name: _nameCtrl.text,
          );
        }
      }
      if (!mounted) return;
      if (errorMsg == null) {
        Navigator.of(context).pop();
      } else {
        setState(() => _error = errorMsg);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final options = widget.assetClassOptions;
    final marketOptions = widget.marketOptions ?? const <EditAssetMarketOption>[];
    final hasClassOptions = options != null && options.isNotEmpty;
    final showMarket = _showMarketSelector;
    final effectiveMarketValue = showMarket
        ? (_selectedMarketValue != null &&
                marketOptions.any((m) => m.value == _selectedMarketValue)
            ? _selectedMarketValue
            : marketOptions.first.value)
        : null;

    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasClassOptions || showMarket) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasClassOptions)
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        initialValue: _selectedAssetClassValue,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Asset Type / Class',
                        ),
                        items: options
                            .map(
                              (o) => DropdownMenuItem<String>(
                                value: o.value,
                                child: Text(
                                  o.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (next) {
                          if (next == null ||
                              next == _selectedAssetClassValue) {
                            return;
                          }
                          setState(() {
                            _selectedAssetClassValue = next;
                            final opt = _activeClassOption;
                            if (opt != null) {
                              if (opt.showMarketSelector &&
                                  _selectedMarketValue == null &&
                                  marketOptions.isNotEmpty) {
                                _selectedMarketValue =
                                    widget.initialMarketValue ??
                                        marketOptions.first.value;
                              }
                              if (opt.showUnitLabel) {
                                if (_unitLabelCtrl.text.trim().isEmpty &&
                                    opt.defaultUnitLabel != null) {
                                  _unitLabelCtrl.text = opt.defaultUnitLabel!;
                                }
                              } else {
                                _unitLabelCtrl.clear();
                              }
                              if (!opt.showRateAndMaturity) {
                                _rateCtrl.clear();
                                _maturityDate = null;
                              } else if (widget.isCreateMode) {
                                _initialPriceCtrl.clear();
                              }
                              if (widget.isCreateMode &&
                                  !_tickerManuallyEdited) {
                                final suggested =
                                    widget.suggestTicker?.call(
                                          next,
                                          _nameCtrl.text,
                                        ) ??
                                        '';
                                _tickerCtrl.text = suggested;
                              }
                            }
                          });
                        },
                      ),
                    ),
                  if (hasClassOptions && showMarket)
                    const SizedBox(width: AppSpacing.sm),
                  if (showMarket)
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: effectiveMarketValue,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Market',
                        ),
                        items: marketOptions
                            .map(
                              (m) => DropdownMenuItem<String>(
                                value: m.value,
                                child: Text(
                                  m.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (next) {
                          if (next == null) return;
                          setState(() => _selectedMarketValue = next);
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            TextField(
              controller: _tickerCtrl,
              maxLength: 10,
              inputFormatters: <TextInputFormatter>[
                LengthLimitingTextInputFormatter(10),
              ],
              textCapitalization: TextCapitalization.characters,
              onChanged: (v) {
                _tickerManuallyEdited = v.trim().isNotEmpty;
                if (widget.isCreateMode) setState(() {});
              },
              decoration: InputDecoration(
                labelText: 'Asset Code / Ticker',
                counterText: '',
                errorText: _isDuplicateTicker && !_saving
                    ? 'Already registered'
                    : null,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _nameCtrl,
              autofocus: true,
              onChanged: (_) => _maybeSuggestTicker(),
              decoration: const InputDecoration(
                labelText: 'Asset Name / Description',
              ),
            ),
            if (widget.isCreateMode && !_showRateAndMaturity) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _initialPriceCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: <TextInputFormatter>[
                  CurrencyAmountInputFormatter(
                    currencyCode: _effectivePriceCurrency,
                    allowDecimal: true,
                    maxFractionDigits: 8,
                  ),
                ],
                decoration: InputDecoration(
                  labelText:
                      'Starting Price ($_effectivePriceCurrency, optional)',
                  hintText: _showMarketSelector
                      ? '0 (syncs online)'
                      : 'e.g. current price per unit',
                ),
              ),
            ],
            if (_showUnitLabel) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _unitLabelCtrl,
                decoration: const InputDecoration(
                  labelText: 'Unit Label (optional)',
                  hintText: 'e.g. g, oz, UP',
                ),
              ),
            ],
            if (_showRateAndMaturity) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _rateCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Interest Rate (% p.a., optional)',
                  hintText: 'e.g. 4.5',
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              InkWell(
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
                    labelText: 'Maturity Date (optional)',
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
                  ),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _error!,
                style: AppTypography.bodySm(color: colors.loss),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Saving...' : widget.submitLabel),
        ),
      ],
    );
  }
}
