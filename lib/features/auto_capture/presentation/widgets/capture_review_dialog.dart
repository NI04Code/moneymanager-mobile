import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_segmented_control.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/usecases/auto_capture_usecases.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/ledger_form_fields.dart';

Future<bool> showCaptureReviewDialog(
  BuildContext context,
  WidgetRef ref, {
  required CapturedNotification capture,
  required List<Account> accounts,
  required List<Category> categories,
}) async {
  final posted = await showDialog<bool>(
    context: context,
    builder: (_) => _CaptureReviewDialog(
      capture: capture,
      accounts: accounts,
      categories: categories,
    ),
  );
  return posted ?? false;
}

class _CaptureReviewDialog extends ConsumerStatefulWidget {
  const _CaptureReviewDialog({
    required this.capture,
    required this.accounts,
    required this.categories,
  });

  final CapturedNotification capture;
  final List<Account> accounts;
  final List<Category> categories;

  @override
  ConsumerState<_CaptureReviewDialog> createState() =>
      _CaptureReviewDialogState();
}

class _CaptureReviewDialogState extends ConsumerState<_CaptureReviewDialog> {
  late CapturedTxType _txType;
  String? _accountId;
  String? _fromAccountId;
  String? _categoryId;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _memoCtrl;
  late final TextEditingController _aliasCtrl;
  late final TextEditingController _keywordCtrl;
  bool _rememberAlias = true;
  bool _rememberKeyword = true;
  bool _busy = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final c = widget.capture;
    _txType = switch (c.detectedTxType) {
      CapturedTxType.topUp => CapturedTxType.accountTransfer,
      CapturedTxType.deposit => CapturedTxType.deposit,
      CapturedTxType.accountTransfer => CapturedTxType.accountTransfer,
      CapturedTxType.withdrawal => CapturedTxType.withdrawal,
    };

    _accountId = c.matchedAccountId ??
        (widget.accounts.isNotEmpty ? widget.accounts.first.id : null);
    _fromAccountId = c.fromAccountId ??
        widget.accounts
            .cast<Account?>()
            .firstWhere((a) => a?.id != _accountId, orElse: () => null)
            ?.id;

    final expenseCats = widget.categories
        .where((cat) => cat.categoryType == CategoryType.expense)
        .toList(growable: false);
    _categoryId = c.matchedCategoryId ??
        (expenseCats.isNotEmpty
            ? expenseCats.first.id
            : (widget.categories.isNotEmpty ? widget.categories.first.id : null));

    _amountCtrl = TextEditingController(
      text: MoneyFormatter.formatEditableMinorUnits(c.amountMinor, c.currency),
    );
    _titleCtrl = TextEditingController(
      text: c.merchant.isNotEmpty ? c.merchant : (c.appTitle ?? ''),
    );
    _memoCtrl = TextEditingController(text: c.rawText);

    final suggestedAlias =
        (c.packageName ?? '').trim().isNotEmpty ? c.packageName! : (c.appTitle ?? '');
    _aliasCtrl = TextEditingController(text: suggestedAlias.trim());
    _rememberAlias = c.matchedAccountId == null && suggestedAlias.trim().isNotEmpty;

    final suggestedKw = c.merchant.trim().toLowerCase();
    _keywordCtrl = TextEditingController(text: suggestedKw);
    _rememberKeyword = c.matchedCategoryId == null &&
        _txType == CapturedTxType.withdrawal &&
        suggestedKw.isNotEmpty;
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _titleCtrl.dispose();
    _memoCtrl.dispose();
    _aliasCtrl.dispose();
    _keywordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final approver = ref.read(approveCapturedNotificationUseCaseProvider);
    if (approver == null || _accountId == null) return;

    final acc = widget.accounts.firstWhere((a) => a.id == _accountId);
    final dec = MoneyFormatter.parseDecimalInput(
      _amountCtrl.text,
      currencyCode: acc.currency,
    );
    if (dec == null) {
      setState(() => _errorText = 'Enter a valid positive amount.');
      return;
    }
    final amountMinor = DecimalMath.decimalToMinorUnits(dec, acc.currency);
    if (amountMinor <= 0) {
      setState(() => _errorText = 'Amount must be greater than zero.');
      return;
    }

    setState(() {
      _busy = true;
      _errorText = null;
    });
    final res = await approver.execute(
      ApproveCapturedAlertCommand(
        captureId: widget.capture.id,
        finalTxType: _txType,
        accountId: acc.id,
        fromAccountId:
            _txType == CapturedTxType.accountTransfer ? _fromAccountId : null,
        categoryId: _txType == CapturedTxType.withdrawal ? _categoryId : null,
        amountMinor: amountMinor,
        occurredAt: widget.capture.receivedAt,
        description: _titleCtrl.text.trim(),
        note: _memoCtrl.text.trim().isEmpty ? null : _memoCtrl.text.trim(),
        saveAccountAliasPattern: _rememberAlias ? _aliasCtrl.text : null,
        saveCategoryKeywordPattern:
            (_txType == CapturedTxType.withdrawal && _rememberKeyword)
                ? _keywordCtrl.text
                : null,
      ),
    );
    if (!mounted) return;
    setState(() => _busy = false);

    switch (res) {
      case Err(:final failure):
        setState(() => _errorText = failure.message);
      case Success():
        Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final c = widget.capture;
    final expenseCats = widget.categories
        .where((cat) => cat.categoryType == CategoryType.expense)
        .toList(growable: false);

    return AlertDialog(
      title: Text(c.isTopUp ? 'Review Top-Up Alert' : 'Review Captured Alert'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LedgerSegmentedControl<CapturedTxType>(
              options: const [
                LedgerSegmentOption(
                  value: CapturedTxType.withdrawal,
                  label: 'Expense',
                ),
                LedgerSegmentOption(
                  value: CapturedTxType.deposit,
                  label: 'Income',
                ),
                LedgerSegmentOption(
                  value: CapturedTxType.accountTransfer,
                  label: 'Transfer',
                ),
              ],
              selected: _txType,
              onChanged: (next) => setState(() => _txType = next),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_txType == CapturedTxType.accountTransfer) ...[
              DropdownButtonFormField<String>(
                initialValue: _fromAccountId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'From Account'),
                items: widget.accounts
                    .map(
                      (a) => DropdownMenuItem(
                        value: a.id,
                        child: Text('${a.name} (${a.currency})'),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (v) => setState(() => _fromAccountId = v),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            DropdownButtonFormField<String>(
              initialValue: _accountId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: _txType == CapturedTxType.accountTransfer
                    ? 'To Account'
                    : 'Account',
              ),
              items: widget.accounts
                  .map(
                    (a) => DropdownMenuItem(
                      value: a.id,
                      child: Text('${a.name} (${a.currency})'),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (v) => setState(() => _accountId = v),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_txType == CapturedTxType.withdrawal && expenseCats.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                initialValue:
                    expenseCats.any((e) => e.id == _categoryId)
                        ? _categoryId
                        : expenseCats.first.id,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Category'),
                items: expenseCats
                    .map(
                      (cat) => DropdownMenuItem(
                        value: cat.id,
                        child: Text(cat.name),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (v) => setState(() => _categoryId = v),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            HeroMoneyInputField(
              controller: _amountCtrl,
              currencyCode: widget.accounts
                      .cast<Account?>()
                      .firstWhere((a) => a?.id == _accountId, orElse: () => null)
                      ?.currency ??
                  c.currency,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _memoCtrl,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Memo (Optional)'),
            ),
            const SizedBox(height: AppSpacing.md),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: _rememberAlias,
              onChanged: (v) => setState(() => _rememberAlias = v ?? false),
              title: const Text('Save Source → Account rule'),
            ),
            if (_rememberAlias)
              TextField(
                controller: _aliasCtrl,
                decoration: const InputDecoration(
                  labelText: 'Source Alias (e.g. gopay, bca)',
                ),
              ),
            if (_txType == CapturedTxType.withdrawal) ...[
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: _rememberKeyword,
                onChanged: (v) => setState(() => _rememberKeyword = v ?? false),
                title: const Text('Save Keyword → Category rule'),
              ),
              if (_rememberKeyword)
                TextField(
                  controller: _keywordCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Keyword (e.g. grabfood)',
                  ),
                ),
            ],
            if (_errorText != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _errorText!,
                style: AppTypography.bodySm(color: colors.loss),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: Text(_busy ? 'Posting...' : 'Approve & Post'),
        ),
      ],
    );
  }
}

extension on CapturedNotification {
  bool get isTopUp => detectedTxType == CapturedTxType.topUp;
}
