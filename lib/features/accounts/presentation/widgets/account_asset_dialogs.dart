import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/utils/currency_spec.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';

const _customCurrencyOption = '__custom__';
final _isoCurrencyPattern = RegExp(r'^[A-Z]{3}$');
const _accountCurrencyChoices = <String>[
  ...CurrencySpec.commonDisplayCurrencies,
  'VND',
  'BHD',
  'KWD',
];

Future<void> showCreateAccountDialog(BuildContext context, WidgetRef ref) {
  return showDialog<void>(
    context: context,
    builder: (_) => const _CreateAccountDialog(),
  );
}

class _CreateAccountDialog extends ConsumerStatefulWidget {
  const _CreateAccountDialog();

  @override
  ConsumerState<_CreateAccountDialog> createState() =>
      _CreateAccountDialogState();
}

class _CreateAccountDialogState extends ConsumerState<_CreateAccountDialog> {
  final _nameCtrl = TextEditingController();
  final _customCurrencyCtrl = TextEditingController();
  String _selectedCurrency = 'IDR';
  AccountType _type = AccountType.daily;
  AccountSubtype _subtype = AccountSubtype.bank;
  bool _saving = false;
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _customCurrencyCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_saving) return;
    final rawCurrency = _selectedCurrency == _customCurrencyOption
        ? _customCurrencyCtrl.text.trim().toUpperCase()
        : _selectedCurrency;
    if (!_isoCurrencyPattern.hasMatch(rawCurrency)) {
      setState(
        () => _errorText = 'Enter a valid 3-letter ISO code (e.g. IDR, USD).',
      );
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      final res = await ref.read(accountRepositoryProvider).createAccount(
            name: _nameCtrl.text,
            accountType: _type,
            subtype: _subtype,
            currency: rawCurrency,
          );
      if (!mounted) return;
      res.fold(
        onSuccess: (_) => Navigator.of(context).pop(),
        onFailure: (f) => setState(() => _errorText = f.message),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AlertDialog(
      title: const Text('New Account'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              maxLength: 20,
              inputFormatters: <TextInputFormatter>[
                LengthLimitingTextInputFormatter(20),
              ],
              decoration: const InputDecoration(labelText: 'Account Name'),
              autofocus: true,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<AccountType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Workspace Type'),
              items: AccountType.values
                  .map(
                    (t) => DropdownMenuItem(value: t, child: Text(t.dbValue)),
                  )
                  .toList(growable: false),
              onChanged: _saving
                  ? null
                  : (v) {
                      if (v != null) {
                        setState(() {
                          _type = v;
                          if (v == AccountType.investment &&
                              _subtype == AccountSubtype.bank) {
                            _subtype = AccountSubtype.brokerage;
                          } else if (v == AccountType.daily &&
                              _subtype == AccountSubtype.brokerage) {
                            _subtype = AccountSubtype.bank;
                          }
                        });
                      }
                    },
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<AccountSubtype>(
              initialValue: _subtype,
              decoration: const InputDecoration(labelText: 'Account Kind'),
              items: AccountSubtype.values
                  .map(
                    (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                  )
                  .toList(growable: false),
              onChanged: _saving
                  ? null
                  : (v) {
                      if (v != null) setState(() => _subtype = v);
                    },
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _selectedCurrency,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Currency'),
              items: [
                for (final code in _accountCurrencyChoices)
                  DropdownMenuItem(
                    value: code,
                    child: Text('$code (${CurrencySpec.of(code).symbol})'),
                  ),
                const DropdownMenuItem(
                  value: _customCurrencyOption,
                  child: Text('Other 3-letter ISO code...'),
                ),
              ],
              onChanged: _saving
                  ? null
                  : (v) {
                      if (v != null) {
                        setState(() {
                          _selectedCurrency = v;
                          _errorText = null;
                        });
                      }
                    },
            ),
            if (_selectedCurrency == _customCurrencyOption) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _customCurrencyCtrl,
                decoration: const InputDecoration(
                  labelText: 'ISO Currency Code (e.g. NZD)',
                ),
                textCapitalization: TextCapitalization.characters,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z]')),
                  LengthLimitingTextInputFormatter(3),
                ],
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
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _create,
          child: Text(_saving ? 'Creating...' : 'Create'),
        ),
      ],
    );
  }
}

Future<void> showEditAccountDialog(
  BuildContext context,
  WidgetRef ref, {
  required Account account,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _EditAccountDialog(account: account),
  );
}

class _EditAccountDialog extends ConsumerStatefulWidget {
  const _EditAccountDialog({required this.account});

  final Account account;

  @override
  ConsumerState<_EditAccountDialog> createState() => _EditAccountDialogState();
}

class _EditAccountDialogState extends ConsumerState<_EditAccountDialog> {
  late final TextEditingController _nameCtrl =
      TextEditingController(text: widget.account.name);
  late final TextEditingController _customCurrencyCtrl;
  late String _selectedCurrency;
  late AccountType _type = widget.account.accountType;
  late AccountSubtype _subtype = widget.account.subtype;
  bool _canEditTypeAndCurrency = false;
  bool _saving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    final initialCur = widget.account.currency.trim().toUpperCase();
    if (_accountCurrencyChoices.contains(initialCur)) {
      _selectedCurrency = initialCur;
      _customCurrencyCtrl = TextEditingController();
    } else {
      _selectedCurrency = _customCurrencyOption;
      _customCurrencyCtrl = TextEditingController(text: initialCur);
    }
    _checkImpact();
  }

  Future<void> _checkImpact() async {
    final res = await ref
        .read(accountRepositoryProvider)
        .inspectDeletionImpact(widget.account.id);
    if (!mounted) return;
    final isEmpty = res.valueOrNull?.isEmptyAccount ?? false;
    setState(() => _canEditTypeAndCurrency = isEmpty);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _customCurrencyCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    String? nextCurrency;
    if (_canEditTypeAndCurrency) {
      final candidate = _selectedCurrency == _customCurrencyOption
          ? _customCurrencyCtrl.text.trim().toUpperCase()
          : _selectedCurrency;
      if (!_isoCurrencyPattern.hasMatch(candidate)) {
        setState(
          () => _errorText =
              'Enter a valid 3-letter ISO code (e.g. IDR, USD).',
        );
        return;
      }
      nextCurrency = candidate;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      final res = await ref.read(accountRepositoryProvider).updateAccount(
            id: widget.account.id,
            name: _nameCtrl.text,
            accountType: _canEditTypeAndCurrency ? _type : null,
            subtype: _subtype,
            currency: nextCurrency,
          );
      if (!mounted) return;
      res.fold(
        onSuccess: (_) => Navigator.of(context).pop(),
        onFailure: (f) => setState(() => _errorText = f.message),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return AlertDialog(
      title: const Text('Edit Account'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameCtrl,
              maxLength: 20,
              inputFormatters: <TextInputFormatter>[
                LengthLimitingTextInputFormatter(20),
              ],
              decoration: const InputDecoration(labelText: 'Account Name'),
              autofocus: true,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<AccountType>(
              initialValue: _type,
              decoration: const InputDecoration(labelText: 'Workspace Type'),
              items: AccountType.values
                  .map(
                    (t) => DropdownMenuItem(value: t, child: Text(t.dbValue)),
                  )
                  .toList(growable: false),
              onChanged: _canEditTypeAndCurrency
                  ? (v) {
                      if (v != null) setState(() => _type = v);
                    }
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<AccountSubtype>(
              initialValue: _subtype,
              decoration: const InputDecoration(labelText: 'Account Kind'),
              items: AccountSubtype.values
                  .map(
                    (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                  )
                  .toList(growable: false),
              onChanged: _saving
                  ? null
                  : (v) {
                      if (v != null) setState(() => _subtype = v);
                    },
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: _selectedCurrency,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Currency'),
              items: [
                for (final code in _accountCurrencyChoices)
                  DropdownMenuItem(
                    value: code,
                    child: Text('$code (${CurrencySpec.of(code).symbol})'),
                  ),
                const DropdownMenuItem(
                  value: _customCurrencyOption,
                  child: Text('Other 3-letter ISO code...'),
                ),
              ],
              onChanged: _canEditTypeAndCurrency
                  ? (v) {
                      if (v != null) {
                        setState(() {
                          _selectedCurrency = v;
                          _errorText = null;
                        });
                      }
                    }
                  : null,
            ),
            if (_canEditTypeAndCurrency &&
                _selectedCurrency == _customCurrencyOption) ...[
              const SizedBox(height: AppSpacing.md),
              TextField(
                controller: _customCurrencyCtrl,
                decoration: const InputDecoration(
                  labelText: 'ISO Currency Code (e.g. NZD)',
                ),
                textCapitalization: TextCapitalization.characters,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z]')),
                  LengthLimitingTextInputFormatter(3),
                ],
              ),
            ],
            if (!_canEditTypeAndCurrency) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Type and currency are locked once transactions exist.',
                style: Theme.of(context).textTheme.bodySmall,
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
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
