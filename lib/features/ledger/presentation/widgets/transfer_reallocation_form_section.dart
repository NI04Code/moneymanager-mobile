import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';

/// Neutral account-to-account transfer (`tx_type = 'account_transfer'`).
/// Never counted in Monthly Inflow or Monthly Outflow; enforces source
/// cash / buying power sufficiency and supports cross-currency FX rates.
class TransferReallocationFormSection extends ConsumerStatefulWidget {
  const TransferReallocationFormSection({
    super.key,
    required this.accounts,
    this.preferredFromType,
    this.initialTransaction,
    this.initialFromAccountId,
    this.initialToAccountId,
    this.initialAmountMinor,
    this.initialDescription,
    this.initialNote,
    this.initialDate,
    required this.onSubmitted,
    this.onUpdated,
    required this.onError,
  });

  final List<Account> accounts;
  final AccountType? preferredFromType;
  final LedgerTransaction? initialTransaction;
  final String? initialFromAccountId;
  final String? initialToAccountId;
  final int? initialAmountMinor;
  final String? initialDescription;
  final String? initialNote;
  final DateTime? initialDate;
  final VoidCallback onSubmitted;
  final ValueChanged<LedgerTransaction>? onUpdated;
  final ValueChanged<String> onError;

  @override
  ConsumerState<TransferReallocationFormSection> createState() =>
      _TransferReallocationFormSectionState();
}

class _TransferReallocationFormSectionState
    extends ConsumerState<TransferReallocationFormSection> {
  String? _fromAccountId;
  String? _toAccountId;
  final _fromAmountCtrl = TextEditingController();
  final _fxRateCtrl = TextEditingController(text: '1');
  final _toAmountCtrl = TextEditingController();
  final _feeCtrl = TextEditingController(text: '0');
  final _descCtrl = TextEditingController();
  final _memoCtrl = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _busy = false;
  bool _useFrankfurterRate = false;
  bool _fetchingFx = false;
  String? _fxStatusNote;

  String? _initialCategoryId;
  String? _initialToCategoryId;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialTransaction;
    if (initial != null && initial.entries.isNotEmpty) {
      final outEntry = initial.entries.firstWhere(
        (e) => e.entryRole == LedgerEntryRole.transferOut,
        orElse: () => initial.entries.first,
      );
      final inEntry = initial.entries.firstWhere(
        (e) => e.entryRole == LedgerEntryRole.transferIn,
        orElse: () => initial.entries.last,
      );
      _fromAccountId = outEntry.accountId;
      _toAccountId = inEntry.accountId;
      _initialCategoryId = outEntry.categoryId;
      _initialToCategoryId = inEntry.categoryId;

      final fromDec = DecimalMath.minorUnitsToDecimal(
        outEntry.amountMinor.abs(),
        outEntry.currency,
      );
      final toDec = DecimalMath.minorUnitsToDecimal(
        inEntry.amountMinor.abs(),
        inEntry.currency,
      );
      _fromAmountCtrl.text = MoneyFormatter.formatEditableDecimal(
        fromDec,
        outEntry.currency,
      );
      _toAmountCtrl.text = MoneyFormatter.formatEditableDecimal(
        toDec,
        inEntry.currency,
      );
      if (outEntry.currency.toUpperCase() != inEntry.currency.toUpperCase() &&
          fromDec > Decimal.zero) {
        final ratio = DecimalMath.rationalToDecimal(toDec / fromDec, scale: 10);
        _fxRateCtrl.text = _formatRate(ratio);
      }
      _feeCtrl.text = MoneyFormatter.formatEditableMinorUnits(
        initial.feeMinor,
        outEntry.currency,
      );
      _descCtrl.text = initial.description;
      _memoCtrl.text = initial.note ?? '';
      _selectedDate = initial.occurredAt.toLocal();
    } else {
      final preferred = widget.preferredFromType == null
          ? widget.accounts
          : widget.accounts
              .where((a) => a.accountType == widget.preferredFromType)
              .toList(growable: false);
      _fromAccountId =
          widget.accounts.any((a) => a.id == widget.initialFromAccountId)
              ? widget.initialFromAccountId
              : (preferred.isNotEmpty
                  ? preferred.first.id
                  : (widget.accounts.isNotEmpty
                      ? widget.accounts.first.id
                      : null));
      _toAccountId = widget.accounts.any((a) => a.id == widget.initialToAccountId)
          ? widget.initialToAccountId
          : widget.accounts
              .cast<Account?>()
              .firstWhere((a) => a?.id != _fromAccountId, orElse: () => null)
              ?.id;
      if (widget.initialAmountMinor != null && widget.initialAmountMinor! > 0) {
        final fromAcc = widget.accounts.cast<Account?>().firstWhere(
              (a) => a?.id == _fromAccountId,
              orElse: () => null,
            );
        final fromCur = fromAcc?.currency ?? 'IDR';
        final text = MoneyFormatter.formatEditableMinorUnits(
          widget.initialAmountMinor!,
          fromCur,
        );
        _fromAmountCtrl.text = text;
        _toAmountCtrl.text = text;
      }
      if (widget.initialDescription != null) {
        _descCtrl.text = widget.initialDescription!;
      }
      if (widget.initialNote != null) {
        _memoCtrl.text = widget.initialNote!;
      }
      if (widget.initialDate != null) {
        _selectedDate = widget.initialDate!.toLocal();
      }
    }
    _fromAmountCtrl.addListener(_recalculateToAmount);
    _fxRateCtrl.addListener(_recalculateToAmount);
  }

  @override
  void dispose() {
    _fromAmountCtrl.removeListener(_recalculateToAmount);
    _fxRateCtrl.removeListener(_recalculateToAmount);
    _fromAmountCtrl.dispose();
    _fxRateCtrl.dispose();
    _toAmountCtrl.dispose();
    _feeCtrl.dispose();
    _descCtrl.dispose();
    _memoCtrl.dispose();
    super.dispose();
  }

  void _recalculateToAmount() {
    if (!_isCrossCurrency) return;
    final fromAcc = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _fromAccountId,
          orElse: () => null,
        );
    final toAcc = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _toAccountId,
          orElse: () => null,
        );
    final fromDec = MoneyFormatter.parseDecimalInput(
      _fromAmountCtrl.text,
      currencyCode: fromAcc?.currency,
    );
    final fxDec = MoneyFormatter.parseDecimalInput(_fxRateCtrl.text);
    if (fromDec != null && fxDec != null && fxDec > Decimal.zero && toAcc != null) {
      final minor = DecimalMath.decimalToMinorUnits(
        fromDec * fxDec,
        toAcc.currency,
      );
      final formatted = MoneyFormatter.formatEditableMinorUnits(
        minor,
        toAcc.currency,
      );
      if (_toAmountCtrl.text != formatted) {
        _toAmountCtrl.text = formatted;
      }
    }
  }

  bool get _isCrossCurrency {
    if (_fromAccountId == null || _toAccountId == null) return false;
    final fromAcc = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _fromAccountId,
          orElse: () => null,
        );
    final toAcc = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _toAccountId,
          orElse: () => null,
        );
    if (fromAcc == null || toAcc == null) return false;
    return fromAcc.currency != toAcc.currency;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final fromAcc = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _fromAccountId,
          orElse: () => null,
        );
    final toAcc = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _toAccountId,
          orElse: () => null,
        );
    final availAsync = _fromAccountId == null
        ? null
        : ref.watch(accountCashBalanceFamily(_fromAccountId!));
    final availText = availAsync?.when(
          loading: () => '...',
          error: (_, __) => '--',
          data: (bal) => MoneyFormatter.formatMinorUnits(
            bal,
            fromAcc?.currency ?? 'IDR',
          ),
        ) ??
        '--';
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
    final cachedRate = _isCrossCurrency && fromAcc != null && toAcc != null
        ? fxTable.resolveRate(
            fromCurrency: fromAcc.currency,
            toCurrency: toAcc.currency,
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LedgerCard(
          variant: LedgerCardVariant.sunken,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AccountDropdownField(
                label: 'From Account',
                value: _fromAccountId,
                accounts: widget.accounts,
                onChanged: (v) {
                  setState(() {
                    _fromAccountId = v;
                    _fxStatusNote = null;
                  });
                  if (_useFrankfurterRate) {
                    _applyFrankfurterAfterAccountChange(fxTable);
                  }
                },
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Available to transfer: $availText',
                style: AppTypography.bodySm(
                  color: colors.onSurfaceMuted,
                  tabular: true,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AccountDropdownField(
                label: 'To Account',
                value: _toAccountId,
                accounts: widget.accounts,
                onChanged: (v) {
                  setState(() {
                    _toAccountId = v;
                    _fxStatusNote = null;
                  });
                  if (_useFrankfurterRate) {
                    _applyFrankfurterAfterAccountChange(fxTable);
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        HeroMoneyInputField(
          controller: _fromAmountCtrl,
          currencyCode: fromAcc?.currency ?? 'IDR',
          hintText: _isCrossCurrency
              ? 'Debit Amount (${fromAcc?.currency ?? ''})'
              : 'Transfer Amount',
        ),
        if (_isCrossCurrency) ...[
          const SizedBox(height: AppSpacing.sm),
          LedgerCard(
            variant: LedgerCardVariant.sunken,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Use Frankfurter FX rate',
                        style: AppTypography.bodySm(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        _fetchingFx
                            ? 'Fetching live rate from Frankfurter...'
                            : (_fxStatusNote ??
                                (cachedRate != null
                                    ? 'Cached: 1 ${fromAcc?.currency} = ${_formatRate(cachedRate)} ${toAcc?.currency}'
                                    : 'Auto-fill spot rate from Frankfurter API')),
                        style: AppTypography.labelSm(
                          color: colors.onSurfaceMuted,
                          tabular: true,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_useFrankfurterRate && !_fetchingFx)
                  IconButton(
                    icon: const Icon(Icons.refresh, size: 18),
                    tooltip: 'Refresh live FX rate',
                    onPressed: fromAcc == null || toAcc == null
                        ? null
                        : () => _fetchLiveFrankfurter(fromAcc, toAcc),
                  ),
                if (_fetchingFx)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Switch.adaptive(
                    value: _useFrankfurterRate,
                    onChanged: fromAcc == null || toAcc == null
                        ? null
                        : (enabled) => _onToggleFrankfurter(
                              enabled: enabled,
                              fxTable: fxTable,
                              fromAcc: fromAcc,
                              toAcc: toAcc,
                            ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: DecimalInputField(
                  controller: _fxRateCtrl,
                  readOnly: _useFrankfurterRate,
                  label: 'FX Rate (1 ${fromAcc?.currency ?? ''})',
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: DecimalInputField(
                  controller: _toAmountCtrl,
                  currencyPrefix: toAcc?.currency,
                  label: 'Credited Amount',
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.sm),
        DecimalInputField(
          controller: _feeCtrl,
          currencyPrefix: fromAcc?.currency,
          label: 'Transfer Fee',
        ),
        const SizedBox(height: AppSpacing.sm),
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
        const SizedBox(height: AppSpacing.sm),
        RecordTitleAndMemoFields(
          titleController: _descCtrl,
          memoController: _memoCtrl,
          titleLabel: 'Title (e.g. Fund Brokerage)',
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(
            widget.initialTransaction != null
                ? 'Save Changes'
                : 'Record Neutral Transfer',
          ),
        ),
      ],
    );
  }

  String _formatRate(Decimal rate) {
    final rounded = rate.round(scale: 10);
    return rounded.toString();
  }

  Future<void> _onToggleFrankfurter({
    required bool enabled,
    required FxRateTable fxTable,
    required Account fromAcc,
    required Account toAcc,
  }) async {
    if (!enabled) {
      setState(() {
        _useFrankfurterRate = false;
        _fxStatusNote = null;
      });
      return;
    }

    final cached = fxTable.resolveRate(
      fromCurrency: fromAcc.currency,
      toCurrency: toAcc.currency,
    );
    if (cached != null && cached > Decimal.zero) {
      setState(() {
        _useFrankfurterRate = true;
        _fxStatusNote = null;
        _fxRateCtrl.text = _formatRate(cached);
      });
      _recalculateToAmount();
      return;
    }

    setState(() {
      _useFrankfurterRate = true;
      _fxStatusNote = null;
    });
    await _fetchLiveFrankfurter(fromAcc, toAcc);
  }

  void _applyFrankfurterAfterAccountChange(FxRateTable fxTable) {
    if (!_isCrossCurrency) return;
    final fromAcc = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _fromAccountId,
          orElse: () => null,
        );
    final toAcc = widget.accounts.cast<Account?>().firstWhere(
          (a) => a?.id == _toAccountId,
          orElse: () => null,
        );
    if (fromAcc == null || toAcc == null) return;
    final cached = fxTable.resolveRate(
      fromCurrency: fromAcc.currency,
      toCurrency: toAcc.currency,
    );
    if (cached != null && cached > Decimal.zero) {
      setState(() {
        _fxStatusNote = null;
        _fxRateCtrl.text = _formatRate(cached);
      });
      _recalculateToAmount();
    } else {
      unawaited(_fetchLiveFrankfurter(fromAcc, toAcc));
    }
  }

  Future<void> _fetchLiveFrankfurter(Account fromAcc, Account toAcc) async {
    setState(() {
      _fetchingFx = true;
      _fxStatusNote = null;
    });
    try {
      final res = await ref.read(priceSyncServiceProvider).fetchAndCacheFxRate(
            fromCurrency: fromAcc.currency,
            toCurrency: toAcc.currency,
          );
      if (!mounted) return;
      res.fold(
        onSuccess: (rate) {
          setState(() {
            _useFrankfurterRate = true;
            _fxStatusNote =
                'Live: 1 ${fromAcc.currency} = ${_formatRate(rate)} ${toAcc.currency}';
            _fxRateCtrl.text = _formatRate(rate);
          });
          _recalculateToAmount();
        },
        onFailure: (failure) {
          setState(() {
            _useFrankfurterRate = false;
            _fxStatusNote = '${failure.message} Using custom rate.';
          });
        },
      );
    } finally {
      if (mounted) {
        setState(() => _fetchingFx = false);
      }
    }
  }

  Future<void> _submit() async {
    if (_fromAccountId == null || _toAccountId == null) {
      widget.onError('Select source and destination accounts.');
      return;
    }
    if (_fromAccountId == _toAccountId) {
      widget.onError('Source and destination accounts must differ.');
      return;
    }
    final fromAcc = widget.accounts.firstWhere((a) => a.id == _fromAccountId);
    final toAcc = widget.accounts.firstWhere((a) => a.id == _toAccountId);
    final fromDec = MoneyFormatter.parseDecimalInput(
      _fromAmountCtrl.text,
      currencyCode: fromAcc.currency,
    );
    final toDec = _isCrossCurrency
        ? MoneyFormatter.parseDecimalInput(
            _toAmountCtrl.text,
            currencyCode: toAcc.currency,
          )
        : fromDec;
    final trimmedFee = _feeCtrl.text.trim();
    final feeDec = trimmedFee.isEmpty
        ? Decimal.zero
        : MoneyFormatter.parseDecimalInput(
            trimmedFee,
            currencyCode: fromAcc.currency,
          );

    if (fromDec == null ||
        fromDec <= Decimal.zero ||
        toDec == null ||
        toDec <= Decimal.zero ||
        feeDec == null ||
        feeDec < Decimal.zero) {
      widget.onError('Enter valid positive amounts and non-negative fee.');
      return;
    }

    final fromMinor =
        DecimalMath.decimalToMinorUnits(fromDec, fromAcc.currency);
    final toMinor = DecimalMath.decimalToMinorUnits(toDec, toAcc.currency);
    final feeMinor = DecimalMath.decimalToMinorUnits(feeDec, fromAcc.currency);
    final initial = widget.initialTransaction;
    final occurredAt = initial == null
        ? normalizePickedDateToUtc(_selectedDate)
        : _selectedDate.toUtc();

    final memo = normalizeOptionalMemo(_memoCtrl.text);
    setState(() => _busy = true);
    try {
      if (initial != null) {
        final res = await ref.read(updateTransactionUseCaseProvider).execute(
              UpdateAccountTransferCommand(
                transactionId: initial.id,
                fromAccountId: _fromAccountId!,
                toAccountId: _toAccountId!,
                categoryId: _initialCategoryId,
                toCategoryId: _initialToCategoryId,
                fromAmountMinor: fromMinor,
                toAmountMinor: toMinor,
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
        final res =
            await ref.read(recordAccountTransferUseCaseProvider).execute(
                  RecordAccountTransferCommand(
                    fromAccountId: _fromAccountId!,
                    toAccountId: _toAccountId!,
                    fromAmountMinor: fromMinor,
                    toAmountMinor: toMinor,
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
}
