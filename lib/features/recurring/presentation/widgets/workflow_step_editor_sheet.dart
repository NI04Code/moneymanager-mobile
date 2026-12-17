import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_segmented_control.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/category_picker_field.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';

class WorkflowStepEditorSheet extends StatefulWidget {
  const WorkflowStepEditorSheet({
    super.key,
    required this.stepIndex,
    required this.accounts,
    required this.categories,
    required this.assets,
    this.initialStep,
    this.initialStepType,
  });

  final int stepIndex;
  final List<Account> accounts;
  final List<Category> categories;
  final List<Asset> assets;
  final SaveRecurringWorkflowStepInput? initialStep;
  final WorkflowStepType? initialStepType;

  static Future<SaveRecurringWorkflowStepInput?> show(
    BuildContext context, {
    required int stepIndex,
    required List<Account> accounts,
    required List<Category> categories,
    required List<Asset> assets,
    SaveRecurringWorkflowStepInput? initialStep,
    WorkflowStepType? initialStepType,
  }) {
    return showModalBottomSheet<SaveRecurringWorkflowStepInput>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => WorkflowStepEditorSheet(
        stepIndex: stepIndex,
        accounts: accounts,
        categories: categories,
        assets: assets,
        initialStep: initialStep,
        initialStepType: initialStepType,
      ),
    );
  }

  @override
  State<WorkflowStepEditorSheet> createState() =>
      _WorkflowStepEditorSheetState();
}

class _WorkflowStepEditorSheetState extends State<WorkflowStepEditorSheet> {
  late WorkflowStepType _stepType;
  late AssetBuyBasis _assetBuyBasis;

  final _amountCtrl = TextEditingController();
  final _unitsCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _feeCtrl = TextEditingController(text: '0');
  final _memoCtrl = TextEditingController();

  String? _accountId;
  String? _toAccountId;
  String? _categoryId;
  String? _assetId;
  String? _error;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialStep;
    final rawType =
        initial?.stepType ?? widget.initialStepType ?? WorkflowStepType.withdrawal;
    _stepType = rawType == WorkflowStepType.categoryReallocation
        ? WorkflowStepType.accountTransfer
        : rawType;
    _assetBuyBasis = initial?.assetBuyBasis ?? AssetBuyBasis.cashBudget;

    _accountId = initial?.accountId;
    _toAccountId = initial?.toAccountId;
    _categoryId = (_stepType == WorkflowStepType.withdrawal ||
            _stepType == WorkflowStepType.assetBuy)
        ? initial?.categoryId
        : null;
    _assetId = initial?.assetId;
    _memoCtrl.text = initial?.memo ?? '';

    _seedDefaultsForStepType(preserveExistingSelections: initial != null);

    if (initial != null) {
      final primaryCurrency = _selectedAccountCurrency;
      final selectedAsset = widget.assets.cast<Asset?>().firstWhere(
            (a) => a?.id == _assetId,
            orElse: () => null,
          );
      final assetCurrency = selectedAsset?.currency ?? primaryCurrency;
      if (initial.amountMinor > 0) {
        _amountCtrl.text = MoneyFormatter.formatEditableMinorUnits(
          initial.amountMinor,
          primaryCurrency,
        );
      }
      if (initial.units != null && initial.units! > Decimal.zero) {
        _unitsCtrl.text = initial.units.toString();
      }
      if (initial.unitPriceOverride != null &&
          initial.unitPriceOverride! > Decimal.zero) {
        _priceCtrl.text = MoneyFormatter.formatEditableDecimal(
          initial.unitPriceOverride!,
          assetCurrency,
          maxFractionDigits: 8,
        );
      }
      if (initial.feeMinor > 0) {
        _feeCtrl.text = MoneyFormatter.formatEditableMinorUnits(
          initial.feeMinor,
          primaryCurrency,
        );
      }
    }
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _unitsCtrl.dispose();
    _priceCtrl.dispose();
    _feeCtrl.dispose();
    _memoCtrl.dispose();
    super.dispose();
  }

  List<Account> get _dailyAccounts => widget.accounts
      .where((a) => a.accountType == AccountType.daily)
      .toList(growable: false);

  List<Account> get _investmentAccounts => widget.accounts
      .where((a) => a.accountType == AccountType.investment)
      .toList(growable: false);

  List<Category> get _expenseCategories => widget.categories
      .where((c) => c.categoryType == CategoryType.expense)
      .toList(growable: false);

  List<Category> get _investmentCategories => widget.categories
      .where((c) => c.categoryType == CategoryType.investment)
      .toList(growable: false);

  String get _selectedAccountCurrency {
    for (final a in widget.accounts) {
      if (a.id == _accountId) return a.currency;
    }
    return widget.accounts.isNotEmpty ? widget.accounts.first.currency : 'IDR';
  }

  void _seedDefaultsForStepType({bool preserveExistingSelections = false}) {
    if (!preserveExistingSelections) {
      _accountId = null;
      _toAccountId = null;
      _categoryId = null;
      _assetId = null;
    }
    switch (_stepType) {
      case WorkflowStepType.deposit:
        _accountId ??=
            widget.accounts.isNotEmpty ? widget.accounts.first.id : null;
        _categoryId = null;
      case WorkflowStepType.withdrawal:
        _accountId ??= _dailyAccounts.isNotEmpty
            ? _dailyAccounts.first.id
            : (widget.accounts.isNotEmpty ? widget.accounts.first.id : null);
        _categoryId ??= _expenseCategories.isNotEmpty
            ? _expenseCategories.first.id
            : null;
      case WorkflowStepType.accountTransfer:
      case WorkflowStepType.categoryReallocation:
        _accountId ??=
            widget.accounts.isNotEmpty ? widget.accounts.first.id : null;
        if (_toAccountId == null && widget.accounts.length > 1) {
          _toAccountId = widget.accounts
              .firstWhere(
                (a) => a.id != _accountId,
                orElse: () => widget.accounts.last,
              )
              .id;
        }
        _categoryId = null;
      case WorkflowStepType.assetBuy:
        _accountId ??= _investmentAccounts.isNotEmpty
            ? _investmentAccounts.first.id
            : null;
        _categoryId ??= _investmentCategories.isNotEmpty
            ? _investmentCategories.first.id
            : null;
        _assetId ??= widget.assets.isNotEmpty ? widget.assets.first.id : null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final safePadding = MediaQuery.paddingOf(context);
    final selectedAsset = widget.assets.cast<Asset?>().firstWhere(
          (a) => a?.id == _assetId,
          orElse: () => null,
        );

    final availableCategories = switch (_stepType) {
      WorkflowStepType.assetBuy => _investmentCategories,
      WorkflowStepType.withdrawal => _expenseCategories,
      _ => const <Category>[],
    };

    final primaryAccounts = switch (_stepType) {
      WorkflowStepType.withdrawal =>
        _dailyAccounts.isNotEmpty ? _dailyAccounts : widget.accounts,
      WorkflowStepType.assetBuy => _investmentAccounts,
      _ => widget.accounts,
    };

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.pageMargin + safePadding.left,
        right: AppSpacing.pageMargin + safePadding.right,
        top: AppSpacing.lg,
        bottom: AppSpacing.sheetBottomInset(context) + AppSpacing.lg,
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
                        widget.initialStep == null
                            ? 'Add Step ${widget.stepIndex + 1}'
                            : 'Edit Step ${widget.stepIndex + 1}',
                        style: AppTypography.headlineMd(color: colors.onSurface),
                      ),
                      Text(
                        'Configure ledger action & amount',
                        style: AppTypography.bodySm(
                          color: colors.onSurfaceMuted,
                        ),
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
            DropdownButtonFormField<WorkflowStepType>(
              initialValue: _stepType,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Action Type'),
              items: const [
                DropdownMenuItem(
                  value: WorkflowStepType.deposit,
                  child: Text('Deposit (Inflow)'),
                ),
                DropdownMenuItem(
                  value: WorkflowStepType.withdrawal,
                  child: Text('Withdrawal (Outflow)'),
                ),
                DropdownMenuItem(
                  value: WorkflowStepType.accountTransfer,
                  child: Text('Account Transfer (Move)'),
                ),
                DropdownMenuItem(
                  value: WorkflowStepType.assetBuy,
                  child: Text('Recurring Asset Buy'),
                ),
              ],
              onChanged: (next) {
                if (next == null) return;
                setState(() {
                  _stepType = next;
                  _error = null;
                  _seedDefaultsForStepType();
                });
              },
            ),
            if (_stepType == WorkflowStepType.assetBuy) ...[
              const SizedBox(height: AppSpacing.md),
              LedgerSegmentedControl<AssetBuyBasis>(
                options: const [
                  LedgerSegmentOption(
                    value: AssetBuyBasis.cashBudget,
                    label: 'Cash Budget',
                  ),
                  LedgerSegmentOption(
                    value: AssetBuyBasis.fixedUnits,
                    label: 'Fixed Units',
                  ),
                ],
                selected: _assetBuyBasis,
                onChanged: (next) => setState(() => _assetBuyBasis = next),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            if (_stepType == WorkflowStepType.assetBuy &&
                _assetBuyBasis == AssetBuyBasis.fixedUnits)
              DecimalInputField(
                controller: _unitsCtrl,
                label: 'Units to Buy',
                hintText: 'e.g. 0.5',
              )
            else
              HeroMoneyInputField(
                controller: _amountCtrl,
                currencyCode: _selectedAccountCurrency,
                hintText: _stepType == WorkflowStepType.assetBuy
                    ? 'Cash Budget'
                    : 'Amount',
              ),
            const SizedBox(height: AppSpacing.md),
            if (_stepType == WorkflowStepType.deposit)
              DropdownButtonFormField<String>(
                initialValue:
                    primaryAccounts.any((a) => a.id == _accountId)
                        ? _accountId
                        : null,
                isExpanded: true,
                decoration:
                    const InputDecoration(labelText: 'Destination Account'),
                items: primaryAccounts
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text(
                          '${a.name} (${a.accountType.dbValue})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (v) => setState(() => _accountId = v),
              )
            else
              AccountDropdownField(
                label: switch (_stepType) {
                  WorkflowStepType.withdrawal => 'From Account (Daily)',
                  WorkflowStepType.accountTransfer => 'From Account',
                  WorkflowStepType.assetBuy => 'Investment Account',
                  _ => 'Account',
                },
                value: _accountId,
                accounts: primaryAccounts,
                onChanged: (v) => setState(() => _accountId = v),
              ),
            if (_stepType == WorkflowStepType.accountTransfer) ...[
              const SizedBox(height: AppSpacing.md),
              AccountDropdownField(
                label: 'To Account',
                value: _toAccountId,
                accounts: widget.accounts,
                onChanged: (v) => setState(() => _toAccountId = v),
              ),
            ],
            if (_stepType == WorkflowStepType.assetBuy) ...[
              const SizedBox(height: AppSpacing.md),
              DropdownButtonFormField<String>(
                initialValue: widget.assets.any((a) => a.id == _assetId)
                    ? _assetId
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Asset'),
                items: widget.assets
                    .map(
                      (a) => DropdownMenuItem<String>(
                        value: a.id,
                        child: Text(
                          '${a.ticker} · ${a.name} (${a.currency})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (v) => setState(() => _assetId = v),
              ),
            ],
            if (_stepType == WorkflowStepType.withdrawal ||
                _stepType == WorkflowStepType.assetBuy) ...[
              const SizedBox(height: AppSpacing.md),
              CategoryPickerField(
                label: _stepType == WorkflowStepType.assetBuy
                    ? 'Investment Category'
                    : 'Category',
                selectedCategoryId: _categoryId,
                categories: availableCategories,
                onSelected: (v) => setState(() => _categoryId = v),
              ),
            ],
            if (_stepType == WorkflowStepType.accountTransfer ||
                _stepType == WorkflowStepType.assetBuy) ...[
              const SizedBox(height: AppSpacing.md),
              DecimalInputField(
                controller: _feeCtrl,
                label: _stepType == WorkflowStepType.assetBuy
                    ? 'Trading Fee / Tax (Optional)'
                    : 'Transfer Fee (Optional)',
                hintText: '0',
                currencyPrefix: _selectedAccountCurrency,
              ),
            ],
            if (_stepType == WorkflowStepType.assetBuy) ...[
              const SizedBox(height: AppSpacing.md),
              DecimalInputField(
                controller: _priceCtrl,
                currencyCode: selectedAsset?.currency ?? _selectedAccountCurrency,
                allowDecimal: true,
                maxFractionDigits: 8,
                label: selectedAsset == null
                    ? 'Unit Price Override (Optional)'
                    : 'Unit Price Override (cached: ${selectedAsset.lastPrice} ${selectedAsset.currency})',
                hintText: 'Leave blank to use latest cached price',
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _memoCtrl,
              decoration: InputDecoration(
                labelText: switch (_stepType) {
                  WorkflowStepType.deposit =>
                    'Source Note (e.g. Salary / Bonus)',
                  WorkflowStepType.withdrawal => 'Description (Optional)',
                  _ => 'Note (Optional)',
                },
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              LedgerCard(
                variant: LedgerCardVariant.sunken,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(
                  _error!,
                  style: AppTypography.bodySm(color: colors.loss),
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _submit,
              child: Text(
                widget.initialStep == null ? 'Add Step' : 'Update Step',
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _submit() {
    if (_accountId == null) {
      setState(() => _error = 'Select an account for this step.');
      return;
    }

    var amountMinor = 0;
    Decimal? units;
    Decimal? priceOverride;
    final currency = _selectedAccountCurrency;

    if (_stepType == WorkflowStepType.assetBuy &&
        _assetBuyBasis == AssetBuyBasis.fixedUnits) {
      final parsedUnits = MoneyFormatter.parseDecimalInput(_unitsCtrl.text);
      if (parsedUnits == null || parsedUnits <= Decimal.zero) {
        setState(() => _error = 'Enter a valid unit count > 0.');
        return;
      }
      units = parsedUnits;
    } else {
      final parsedAmt = MoneyFormatter.parseDecimalInput(
        _amountCtrl.text,
        currencyCode: currency,
      );
      if (parsedAmt == null || parsedAmt <= Decimal.zero) {
        setState(() => _error = 'Enter a valid amount greater than 0.');
        return;
      }
      amountMinor = DecimalMath.decimalToMinorUnits(parsedAmt, currency);
    }

    final feeDec = MoneyFormatter.parseDecimalInput(
      _feeCtrl.text,
      currencyCode: currency,
    );
    if ((_stepType == WorkflowStepType.accountTransfer ||
            _stepType == WorkflowStepType.assetBuy) &&
        (_feeCtrl.text.trim().isNotEmpty &&
            (feeDec == null || feeDec < Decimal.zero))) {
      setState(() => _error = 'Fee must be 0 or greater.');
      return;
    }
    final feeMinor = feeDec == null || feeDec <= Decimal.zero
        ? 0
        : DecimalMath.decimalToMinorUnits(feeDec, currency);

    if (_stepType == WorkflowStepType.assetBuy &&
        _priceCtrl.text.trim().isNotEmpty) {
      final selectedAsset = widget.assets.cast<Asset?>().firstWhere(
            (a) => a?.id == _assetId,
            orElse: () => null,
          );
      final parsedPrice = MoneyFormatter.parseDecimalInput(
        _priceCtrl.text,
        currencyCode: selectedAsset?.currency ?? currency,
      );
      if (parsedPrice == null || parsedPrice <= Decimal.zero) {
        setState(() => _error = 'Unit price override must be > 0.');
        return;
      }
      priceOverride = parsedPrice;
    }

    if (_stepType == WorkflowStepType.withdrawal && _categoryId == null) {
      setState(() => _error = 'Withdrawal step requires a category.');
      return;
    }
    if (_stepType == WorkflowStepType.accountTransfer &&
        (_toAccountId == null || _toAccountId == _accountId)) {
      setState(() => _error = 'Select a different destination account.');
      return;
    }
    if (_stepType == WorkflowStepType.assetBuy &&
        (_categoryId == null || _assetId == null)) {
      setState(
        () => _error = 'Select both an investment category bucket and an asset.',
      );
      return;
    }

    final memo = _memoCtrl.text.trim();
    Navigator.pop(
      context,
      SaveRecurringWorkflowStepInput(
        stepType: _stepType,
        amountMode: StepAmountMode.fixed,
        amountMinor: amountMinor,
        units: units,
        assetBuyBasis:
            _stepType == WorkflowStepType.assetBuy ? _assetBuyBasis : null,
        unitPriceOverride: priceOverride,
        feeMinor: feeMinor,
        accountId: _accountId,
        toAccountId:
            _stepType == WorkflowStepType.accountTransfer ? _toAccountId : null,
        categoryId: (_stepType == WorkflowStepType.withdrawal ||
                _stepType == WorkflowStepType.assetBuy)
            ? _categoryId
            : null,
        assetId: _stepType == WorkflowStepType.assetBuy ? _assetId : null,
        memo: memo.isEmpty ? null : memo,
      ),
    );
  }
}
