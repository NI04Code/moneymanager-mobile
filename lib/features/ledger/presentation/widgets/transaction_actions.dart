import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';

Future<void> confirmDeleteTransaction(
  BuildContext context,
  WidgetRef ref,
  LedgerTransaction tx,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogCtx) => AlertDialog(
      title: const Text('Delete Transaction?'),
      content: const Text(
        'Deleting will atomically reverse its cash and portfolio effects.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogCtx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogCtx, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  final res = await ref.read(deleteTransactionUseCaseProvider).execute(tx.id);
  if (!context.mounted) return;
  res.fold(
    onSuccess: (_) => ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaction deleted.')),
    ),
    onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(f.message)),
    ),
  );
}

Future<void> showEditTransactionDialog(
  BuildContext context,
  WidgetRef ref,
  LedgerTransaction tx,
) async {
  if (tx.txType == TransactionType.balanceAdjustment ||
      tx.txType == TransactionType.categoryReallocation) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Delete and re-create to change this system entry.'),
      ),
    );
    return;
  }

  final isTrade = tx.txType == TransactionType.assetBuy ||
      tx.txType == TransactionType.assetSell ||
      tx.txType == TransactionType.dividend;
  final tradeDetail = isTrade
      ? (await ref
              .read(ledgerRepositoryProvider)
              .getTradeDetailByTransactionId(tx.id))
          .valueOrNull
      : null;
  if (!context.mounted) return;

  final primary = tx.entries.isNotEmpty ? tx.entries.first : null;
  if (primary == null && tradeDetail == null) return;

  await showDialog<void>(
    context: context,
    builder: (_) => _EditTransactionDialog(
      tx: tx,
      primary: primary,
      tradeDetail: tradeDetail,
    ),
  );
}

class _EditTransactionDialog extends ConsumerStatefulWidget {
  const _EditTransactionDialog({
    required this.tx,
    required this.primary,
    required this.tradeDetail,
  });

  final LedgerTransaction tx;
  final LedgerEntry? primary;
  final ({
    String accountId,
    String categoryId,
    String assetId,
    Decimal units,
    Decimal unitPrice,
    int grossAmountMinor,
    int feeMinor,
  })? tradeDetail;

  @override
  ConsumerState<_EditTransactionDialog> createState() =>
      _EditTransactionDialogState();
}

class _EditTransactionDialogState
    extends ConsumerState<_EditTransactionDialog> {
  late final TextEditingController _descCtrl;
  late final TextEditingController _amtCtrl;
  late final TextEditingController _unitsCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _feeCtrl;
  late DateTime _occurredAt;

  @override
  void initState() {
    super.initState();
    final tx = widget.tx;
    final td = widget.tradeDetail;
    _descCtrl = TextEditingController(text: tx.description);
    final primaryAmtDec = widget.primary == null
        ? Decimal.zero
        : DecimalMath.minorUnitsToDecimal(
            widget.primary!.amountMinor.abs(),
            tx.txCurrency,
          );
    _amtCtrl = TextEditingController(text: primaryAmtDec.toString());
    _unitsCtrl = TextEditingController(text: td?.units.toString() ?? '');
    _priceCtrl = TextEditingController(text: td?.unitPrice.toString() ?? '');
    _feeCtrl = TextEditingController(
      text: td == null
          ? '0'
          : DecimalMath.minorUnitsToDecimal(
              td.feeMinor,
              tx.txCurrency,
            ).toString(),
    );
    _occurredAt = tx.occurredAt.toLocal();
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _amtCtrl.dispose();
    _unitsCtrl.dispose();
    _priceCtrl.dispose();
    _feeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tx = widget.tx;
    final tradeDetail = widget.tradeDetail;
    return AlertDialog(
      title: const Text('Edit Record'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _descCtrl,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 10),
            if (tradeDetail != null &&
                tx.txType != TransactionType.dividend) ...[
              TextField(
                controller: _unitsCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Units'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _priceCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Unit Price'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _feeCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Fee'),
              ),
            ] else ...[
              TextField(
                controller: _amtCtrl,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    InputDecoration(labelText: 'Amount (${tx.txCurrency})'),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Date: ${_occurredAt.toIso8601String().split('T').first}',
                ),
                TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _occurredAt,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 60)),
                    );
                    if (picked != null && mounted) {
                      setState(() => _occurredAt = picked.toUtc());
                    }
                  },
                  child: const Text('Change'),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () async {
            final cmd = _buildUpdateCommand(
              tx: tx,
              primary: widget.primary,
              tradeDetail: tradeDetail,
              desc: _descCtrl.text.trim(),
              amtText: _amtCtrl.text.trim(),
              unitsText: _unitsCtrl.text.trim(),
              priceText: _priceCtrl.text.trim(),
              feeText: _feeCtrl.text.trim(),
              occurredAt: _occurredAt.toUtc(),
            );
            if (cmd == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Enter valid positive values.')),
              );
              return;
            }
            final res =
                await ref.read(updateTransactionUseCaseProvider).execute(cmd);
            if (!mounted) return;
            res.fold(
              onSuccess: (_) => Navigator.pop(context),
              onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(f.message)),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

UpdateTransactionCommand? _buildUpdateCommand({
  required LedgerTransaction tx,
  required LedgerEntry? primary,
  required ({
    String accountId,
    String categoryId,
    String assetId,
    Decimal units,
    Decimal unitPrice,
    int grossAmountMinor,
    int feeMinor,
  })? tradeDetail,
  required String desc,
  required String amtText,
  required String unitsText,
  required String priceText,
  required String feeText,
  required DateTime occurredAt,
}) {
  if (tradeDetail != null && tx.txType != TransactionType.dividend) {
    final units = Decimal.tryParse(unitsText);
    final price = Decimal.tryParse(priceText);
    final fee = Decimal.tryParse(feeText) ?? Decimal.zero;
    if (units == null || price == null || units <= Decimal.zero) return null;
    final feeMinor = DecimalMath.decimalToMinorUnits(fee, tx.txCurrency);
    if (tx.txType == TransactionType.assetBuy) {
      return UpdateAssetBuyCommand(
        transactionId: tx.id,
        accountId: tradeDetail.accountId,
        categoryId: tradeDetail.categoryId,
        assetId: tradeDetail.assetId,
        units: units,
        unitPrice: price,
        feeMinor: feeMinor,
        occurredAt: occurredAt,
        description: desc,
      );
    }
    return UpdateAssetSellCommand(
      transactionId: tx.id,
      accountId: tradeDetail.accountId,
      categoryId: tradeDetail.categoryId,
      assetId: tradeDetail.assetId,
      units: units,
      unitPrice: price,
      feeMinor: feeMinor,
      occurredAt: occurredAt,
      description: desc,
    );
  }

  final dec = Decimal.tryParse(amtText);
  if (dec == null || dec <= Decimal.zero || primary == null) return null;
  final minor = DecimalMath.decimalToMinorUnits(dec, tx.txCurrency);

  return switch (tx.txType) {
    TransactionType.deposit => UpdateDepositCommand(
        transactionId: tx.id,
        accountId: primary.accountId,
        amountMinor: primary.categoryId == null ? minor : null,
        splits: primary.categoryId == null
            ? const []
            : [
                CategorySplitAllocation(
                  categoryId: primary.categoryId!,
                  amountMinor: minor,
                ),
              ],
        occurredAt: occurredAt,
        description: desc,
      ),
    TransactionType.withdrawal => primary.categoryId == null
        ? null
        : UpdateWithdrawalCommand(
            transactionId: tx.id,
            accountId: primary.accountId,
            lines: [
              CategorySplitAllocation(
                categoryId: primary.categoryId!,
                amountMinor: minor,
              ),
            ],
            occurredAt: occurredAt,
            description: desc,
          ),
    TransactionType.accountTransfer => () {
        final outE = tx.entries.firstWhere(
          (e) => e.entryRole == LedgerEntryRole.transferOut,
          orElse: () => primary,
        );
        final inE = tx.entries.firstWhere(
          (e) => e.entryRole == LedgerEntryRole.transferIn,
          orElse: () => primary,
        );
        return UpdateAccountTransferCommand(
          transactionId: tx.id,
          fromAccountId: outE.accountId,
          toAccountId: inE.accountId,
          categoryId: outE.categoryId,
          toCategoryId: inE.categoryId,
          fromAmountMinor: minor,
          toAmountMinor: outE.currency == inE.currency ? minor : inE.amountMinor,
          occurredAt: occurredAt,
          description: desc,
        );
      }(),
    TransactionType.dividend => tradeDetail == null
        ? null
        : UpdateDividendCommand(
            transactionId: tx.id,
            accountId: tradeDetail.accountId,
            categoryId: tradeDetail.categoryId,
            assetId: tradeDetail.assetId,
            grossAmountMinor: minor,
            feeMinor: tradeDetail.feeMinor,
            occurredAt: occurredAt,
            description: desc,
          ),
    _ => null,
  };
}
