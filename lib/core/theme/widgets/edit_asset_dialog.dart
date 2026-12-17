import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';

/// Shared dialog allowing users to correct an asset's code or description.
Future<void> showEditAssetDialog(
  BuildContext context, {
  required String initialTicker,
  required String initialName,
  required Future<String?> Function({
    required String ticker,
    required String name,
  }) onSave,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => _EditAssetDialog(
      initialTicker: initialTicker,
      initialName: initialName,
      onSave: onSave,
    ),
  );
}

class _EditAssetDialog extends StatefulWidget {
  const _EditAssetDialog({
    required this.initialTicker,
    required this.initialName,
    required this.onSave,
  });

  final String initialTicker;
  final String initialName;
  final Future<String?> Function({
    required String ticker,
    required String name,
  }) onSave;

  @override
  State<_EditAssetDialog> createState() => _EditAssetDialogState();
}

class _EditAssetDialogState extends State<_EditAssetDialog> {
  late final TextEditingController _tickerCtrl =
      TextEditingController(text: widget.initialTicker);
  late final TextEditingController _nameCtrl =
      TextEditingController(text: widget.initialName);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _tickerCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final errorMsg = await widget.onSave(
        ticker: _tickerCtrl.text,
        name: _nameCtrl.text,
      );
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
    return AlertDialog(
      title: const Text('Edit Asset'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _tickerCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Asset Code / Ticker',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _nameCtrl,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Asset Name / Description',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _error!,
              style: AppTypography.bodySm(color: colors.loss),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
