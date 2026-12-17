import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';
import 'package:moneymanager_mobile/features/categories/domain/utils/category_tree_builder.dart';
import 'package:moneymanager_mobile/features/categories/presentation/screens/category_explorer_screen.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/widgets/transaction_actions.dart';

typedef _TradeDetail = ({
  String accountId,
  String categoryId,
  String assetId,
  Decimal units,
  Decimal unitPrice,
  int grossAmountMinor,
  int feeMinor,
});

final _transactionTradeDetailFamily =
    FutureProvider.autoDispose.family<_TradeDetail?, String>((ref, txId) async {
  ref.watch(filteredHistoryTransactionsProvider);
  ref.watch(filteredOverviewTransactionsProvider);
  ref.watch(accountsWithBalancesProvider);
  final res = await ref
      .watch(ledgerRepositoryProvider)
      .getTradeDetailByTransactionId(txId);
  return res.valueOrNull;
});

class TransactionDetailScreen extends ConsumerStatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transaction,
  });

  final LedgerTransaction transaction;

  @override
  ConsumerState<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState
    extends ConsumerState<TransactionDetailScreen> {
  late LedgerTransaction _localTx;

  @override
  void initState() {
    super.initState();
    _localTx = widget.transaction;
  }

  @override
  void didUpdateWidget(covariant TransactionDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.transaction != widget.transaction) {
      _localTx = widget.transaction;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final historyTxs =
        ref.watch(filteredHistoryTransactionsProvider).valueOrNull;
    final overviewTxs =
        ref.watch(filteredOverviewTransactionsProvider).valueOrNull;
    final tx = historyTxs?.cast<LedgerTransaction?>().firstWhere(
              (t) => t?.id == _localTx.id,
              orElse: () => null,
            ) ??
        overviewTxs?.cast<LedgerTransaction?>().firstWhere(
              (t) => t?.id == _localTx.id,
              orElse: () => null,
            ) ??
        _localTx;

    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final fxTable = ref.watch(fxRateTableProvider);
    final accounts =
        ref.watch(accountsWithBalancesProvider).valueOrNull ??
            const <AccountWithBalance>[];
    final categories =
        ref.watch(allCategoriesProvider).valueOrNull ?? const <Category>[];

    final accountById = {for (final a in accounts) a.account.id: a};
    final categoryById = {for (final c in categories) c.id: c};

    final isTrade = tx.txType == TransactionType.assetBuy ||
        tx.txType == TransactionType.assetSell ||
        tx.txType == TransactionType.dividend;
    final tradeDetail = isTrade
        ? ref.watch(_transactionTradeDetailFamily(tx.id)).valueOrNull
        : null;
    final assets = isTrade
        ? (ref.watch(allAssetsProvider).valueOrNull ?? const <Asset>[])
        : const <Asset>[];
    final assetById = {for (final a in assets) a.id: a};

    final touchesInvestmentAccount = tx.entries.any(
      (e) => accountById[e.accountId]?.account.accountType == AccountType.investment,
    );
    final headerEyebrow =
        isTrade || touchesInvestmentAccount ? 'Investment Ledger' : 'Daily Ledger';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _DetailHeader(
              eyebrow: headerEyebrow,
              onBack: () => Navigator.of(context).pop(),
              onEdit: () async {
                final updated = await showEditTransactionDialog(context, ref, tx);
                if (updated != null && mounted) {
                  setState(() => _localTx = updated);
                }
                if (isTrade) {
                  ref.invalidate(_transactionTradeDetailFamily(tx.id));
                }
              },
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                  AppSpacing.pageMargin,
                  AppSpacing.xl + AppSpacing.screenBottomInset(context),
                ),
                children: [
                  _HeroSummaryCard(
                    tx: tx,
                    baseCurrency: baseCurrency,
                    fxTable: fxTable,
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Text(
                    'Ledger Movement',
                    style: AppTypography.labelLg(color: colors.onSurfaceMuted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _LedgerMovementCard(
                    tx: tx,
                    tradeDetail: tradeDetail,
                    accountById: accountById,
                    categoryById: categoryById,
                    assetById: assetById,
                    onOpenCategory: (categoryId) => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            CategoryExplorerScreen(categoryId: categoryId),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Text(
                    'Notes & Metadata',
                    style: AppTypography.labelLg(color: colors.onSurfaceMuted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _NotesAndMetadataCard(
                    tx: tx,
                    accountById: accountById,
                  ),
                  const SizedBox(height: AppSpacing.section),
                  SizedBox(
                    height: 44,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.lossContainer,
                        foregroundColor: colors.onLossContainer,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppRadius.regular),
                        ),
                      ),
                      onPressed: () async {
                        final deleted = await confirmDeleteTransaction(
                          context,
                          ref,
                          tx,
                        );
                        if (deleted && context.mounted) {
                          Navigator.of(context).pop();
                        }
                      },
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Delete Entry'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailHeader extends StatelessWidget {
  const _DetailHeader({
    required this.eyebrow,
    required this.onBack,
    required this.onEdit,
  });

  final String eyebrow;
  final VoidCallback onBack;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.pageMargin,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.outline, width: 1)),
      ),
      child: Row(
        children: [
          InkWell(
            onTap: onBack,
            borderRadius: BorderRadius.circular(AppRadius.regular),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(
                Icons.arrow_back,
                size: 20,
                color: colors.onSurface,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                ),
                Text(
                  'Entry Detail',
                  style: AppTypography.headlineMd(color: colors.onSurface),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: onEdit,
            borderRadius: BorderRadius.circular(AppRadius.regular),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppRadius.regular),
                border: Border.all(color: colors.outline, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.edit_outlined,
                    size: 15,
                    color: colors.onSurface,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Edit',
                    style: AppTypography.labelSm(color: colors.onSurface),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroSummaryCard extends StatelessWidget {
  const _HeroSummaryCard({
    required this.tx,
    required this.baseCurrency,
    required this.fxTable,
  });

  final LedgerTransaction tx;
  final String baseCurrency;
  final FxRateTable fxTable;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final netMinor = tx.entries.fold<int>(0, (acc, e) => acc + e.amountMinor);
    final isInternalMove = tx.txType == TransactionType.accountTransfer ||
        tx.txType == TransactionType.categoryReallocation;
    final displayMinor = tx.displayAmountMinor;

    final badgeVariant = switch (tx.txType) {
      TransactionType.withdrawal => LedgerBadgeVariant.loss,
      TransactionType.deposit ||
      TransactionType.dividend =>
        LedgerBadgeVariant.gain,
      TransactionType.assetBuy => LedgerBadgeVariant.primary,
      TransactionType.assetSell =>
        netMinor >= 0 ? LedgerBadgeVariant.gain : LedgerBadgeVariant.loss,
      TransactionType.accountTransfer ||
      TransactionType.categoryReallocation ||
      TransactionType.balanceAdjustment =>
        LedgerBadgeVariant.neutral,
    };

    final amountColor = isInternalMove
        ? colors.onSurface
        : (displayMinor > 0
            ? colors.gain
            : (displayMinor < 0 ? colors.loss : colors.onSurface));

    final typeLabel = _typeLabel(tx.txType);
    final title = tx.description.isNotEmpty ? tx.description : typeLabel;

    final fxSubtitle = _buildFxSubtitle(displayMinor);

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              LedgerBadge(label: typeLabel, variant: badgeVariant),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: AppTypography.headlineMd(color: colors.onSurface),
          ),
          const SizedBox(height: AppSpacing.xs),
          MoneyText(
            MoneyFormatter.formatMinorUnits(
              displayMinor,
              tx.txCurrency,
              showPlusSign: !isInternalMove,
            ),
            style: AppTypography.headlineLg(color: amountColor),
          ),
          if (tx.feeMinor > 0) ...[
            const SizedBox(height: 2),
            MoneyText(
              'Incl. fee: ${MoneyFormatter.formatMinorUnits(tx.feeMinor, tx.txCurrency)}',
              style: AppTypography.monoSm(color: colors.warning),
            ),
          ],
          if (fxSubtitle != null) ...[
            const SizedBox(height: 2),
            MoneyText(
              fxSubtitle,
              style: AppTypography.monoSm(color: colors.onSurfaceMuted),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outline, width: 1)),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: colors.onSurfaceMuted,
                ),
                const SizedBox(width: 6),
                Text(
                  DateFormat('EEE, MMM d, y · HH:mm')
                      .format(tx.occurredAt.toLocal()),
                  style: AppTypography.monoSm(color: colors.onSurfaceMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String? _buildFxSubtitle(int displayMinor) {
    if (tx.txType == TransactionType.accountTransfer && tx.entries.length >= 2) {
      final outEntry = tx.entries.firstWhere(
        (e) => e.entryRole == LedgerEntryRole.transferOut,
        orElse: () => tx.entries.first,
      );
      final inEntry = tx.entries.firstWhere(
        (e) => e.entryRole == LedgerEntryRole.transferIn,
        orElse: () => tx.entries.last,
      );
      if (outEntry.currency.toUpperCase() != inEntry.currency.toUpperCase()) {
        final sent = MoneyFormatter.formatMinorUnits(
          outEntry.amountMinor.abs(),
          outEntry.currency,
        );
        final recv = MoneyFormatter.formatMinorUnits(
          inEntry.amountMinor,
          inEntry.currency,
        );
        return '$sent → $recv';
      }
    }

    if (tx.txCurrency.toUpperCase() == baseCurrency.toUpperCase()) {
      return null;
    }

    final directRate = tx.baseCurrency.toUpperCase() ==
                baseCurrency.toUpperCase() &&
            tx.fxRateToBase > Decimal.zero
        ? tx.fxRateToBase
        : null;
    final rate = directRate ??
        fxTable.resolveRate(
          fromCurrency: tx.txCurrency,
          toCurrency: baseCurrency,
        );
    if (rate == null) {
      return 'FX rate unavailable ($baseCurrency)';
    }
    final convertedMinor = DecimalMath.convertMinorUnits(
      amountMinor: displayMinor,
      fromCurrency: tx.txCurrency,
      toCurrency: baseCurrency,
      fxRate: rate,
    );
    final approx = MoneyFormatter.formatMinorUnits(
      convertedMinor,
      baseCurrency,
      showPlusSign: tx.txType != TransactionType.accountTransfer &&
          tx.txType != TransactionType.categoryReallocation,
    );
    return '≈ $approx · 1 ${tx.txCurrency} = ${MoneyFormatter.formatDecimal(rate, maxFractionDigits: 4)} $baseCurrency';
  }
}

class _LedgerMovementCard extends StatelessWidget {
  const _LedgerMovementCard({
    required this.tx,
    required this.tradeDetail,
    required this.accountById,
    required this.categoryById,
    required this.assetById,
    required this.onOpenCategory,
  });

  final LedgerTransaction tx;
  final _TradeDetail? tradeDetail;
  final Map<String, AccountWithBalance> accountById;
  final Map<String, Category> categoryById;
  final Map<String, Asset> assetById;
  final ValueChanged<String> onOpenCategory;

  String _formatCategory(String categoryId) {
    return formatCompactCategoryBreadcrumb(categoryId, categoryById);
  }

  VoidCallback? _openCategoryCallback(String? categoryId) {
    if (categoryId == null || !categoryById.containsKey(categoryId)) {
      return null;
    }
    return () => onOpenCategory(categoryId);
  }

  @override
  Widget build(BuildContext context) {
    final rows = _buildRows();
    return LedgerCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                color: context.appColors.outline,
              ),
            rows[i],
          ],
        ],
      ),
    );
  }

  List<Widget> _buildRows() {
    if (tradeDetail != null) {
      final td = tradeDetail!;
      final acc = accountById[td.accountId];
      final accName = acc?.account.name ?? td.accountId;
      final accBal = acc == null
          ? null
          : 'Bal: ${MoneyFormatter.formatMinorUnits(acc.cashBalanceMinor, acc.account.currency)}';
      final catName = categoryById.containsKey(td.categoryId)
          ? _formatCategory(td.categoryId)
          : 'Investment Bucket';
      final asset = assetById[td.assetId];
      final assetLabel = asset == null
          ? td.assetId
          : '${asset.ticker} · ${asset.name}';
      final netCash = tx.entries.fold<int>(0, (acc, e) => acc + e.amountMinor);

      return [
        _MovementRow(
          label: 'Account',
          value: accName,
          trailing: accBal,
        ),
        _MovementRow(
          label: 'Category Bucket',
          value: catName,
          onTap: _openCategoryCallback(td.categoryId),
        ),
        _MovementRow(
          label: 'Asset',
          value: assetLabel,
        ),
        _MovementRow(
          label: 'Units & Price',
          value:
              '${MoneyFormatter.formatDecimal(td.units, maxFractionDigits: 6)} units',
          trailing:
              '@ ${MoneyFormatter.formatDecimal(td.unitPrice, maxFractionDigits: 4)} ${tx.txCurrency}',
        ),
        _MovementRow(
          label: 'Gross Amount',
          value: MoneyFormatter.formatMinorUnits(
            td.grossAmountMinor,
            tx.txCurrency,
          ),
        ),
        _MovementRow(
          label: 'Fee / Tax',
          value: MoneyFormatter.formatMinorUnits(
            td.feeMinor,
            tx.txCurrency,
          ),
          valueIsWarning: td.feeMinor > 0,
        ),
        _MovementRow(
          label: 'Net Cash Impact',
          value: MoneyFormatter.formatMinorUnits(
            netCash,
            tx.txCurrency,
            showPlusSign: true,
          ),
        ),
      ];
    }

    if (tx.txType == TransactionType.accountTransfer && tx.entries.length >= 2) {
      final outEntry = tx.entries.firstWhere(
        (e) => e.entryRole == LedgerEntryRole.transferOut,
        orElse: () => tx.entries.first,
      );
      final inEntry = tx.entries.firstWhere(
        (e) => e.entryRole == LedgerEntryRole.transferIn,
        orElse: () => tx.entries.last,
      );
      final fromAcc = accountById[outEntry.accountId];
      final toAcc = accountById[inEntry.accountId];
      final catId = outEntry.categoryId ?? inEntry.categoryId;
      final feeMinor = tx.feeMinor;

      return [
        _MovementRow(
          label: 'From Account (Source)',
          value: fromAcc?.account.name ?? outEntry.accountId,
          trailing: MoneyFormatter.formatMinorUnits(
            outEntry.amountMinor,
            outEntry.currency,
            showPlusSign: true,
          ),
        ),
        _MovementRow(
          label: 'Transfer Fee',
          value: feeMinor > 0 ? 'Transfer fee deducted' : 'No fee',
          trailing: MoneyFormatter.formatMinorUnits(
            feeMinor > 0 ? -feeMinor : 0,
            outEntry.currency,
            showPlusSign: feeMinor > 0,
          ),
          valueIsWarning: feeMinor > 0,
        ),
        if (feeMinor > 0)
          _MovementRow(
            label: 'Total Debited',
            value: 'Transfer + Fee',
            trailing: MoneyFormatter.formatMinorUnits(
              -(outEntry.amountMinor.abs() + feeMinor),
              outEntry.currency,
              showPlusSign: true,
            ),
          ),
        _MovementRow(
          label: 'To Account (Destination)',
          value: toAcc?.account.name ?? inEntry.accountId,
          trailing: MoneyFormatter.formatMinorUnits(
            inEntry.amountMinor,
            inEntry.currency,
            showPlusSign: true,
          ),
        ),
        if (catId != null)
          _MovementRow(
            label: 'Category Bucket',
            value: _formatCategory(catId),
            onTap: _openCategoryCallback(catId),
          ),
      ];
    }

    if (tx.txType == TransactionType.categoryReallocation &&
        tx.entries.length >= 2) {
      final outEntry = tx.entries.firstWhere(
        (e) => e.amountMinor < 0,
        orElse: () => tx.entries.first,
      );
      final inEntry = tx.entries.firstWhere(
        (e) => e.amountMinor > 0,
        orElse: () => tx.entries.last,
      );
      final acc = accountById[outEntry.accountId];
      return [
        _MovementRow(
          label: 'Account',
          value: acc?.account.name ?? outEntry.accountId,
        ),
        _MovementRow(
          label: 'From Category',
          value: outEntry.categoryId == null
              ? 'Uncategorized'
              : _formatCategory(outEntry.categoryId!),
          trailing: MoneyFormatter.formatMinorUnits(
            outEntry.amountMinor,
            outEntry.currency,
            showPlusSign: true,
          ),
          onTap: _openCategoryCallback(outEntry.categoryId),
        ),
        _MovementRow(
          label: 'To Category',
          value: inEntry.categoryId == null
              ? 'Uncategorized'
              : _formatCategory(inEntry.categoryId!),
          trailing: MoneyFormatter.formatMinorUnits(
            inEntry.amountMinor,
            inEntry.currency,
            showPlusSign: true,
          ),
          onTap: _openCategoryCallback(inEntry.categoryId),
        ),
      ];
    }

    if (tx.entries.isEmpty) {
      return const [
        _MovementRow(label: 'Entries', value: 'No ledger legs found.'),
      ];
    }

    final primary = tx.entries.first;
    final acc = accountById[primary.accountId];
    final isOutflow = primary.amountMinor < 0;
    final accBal = acc == null
        ? null
        : 'Bal: ${MoneyFormatter.formatMinorUnits(acc.cashBalanceMinor, acc.account.currency)}';

    if (tx.txType == TransactionType.deposit) {
      final totalDeposit =
          tx.entries.fold<int>(0, (sum, e) => sum + e.amountMinor);
      final categorizedEntries = tx.entries
          .where((e) => e.categoryId != null)
          .toList(growable: false);
      return [
        _MovementRow(
          label: 'Source',
          value: 'Direct Inflow',
          trailing: MoneyFormatter.formatMinorUnits(
            totalDeposit,
            tx.txCurrency,
            showPlusSign: true,
          ),
        ),
        _MovementRow(
          label: 'Destination Account',
          value: acc?.account.name ?? primary.accountId,
          trailing: accBal,
        ),
        for (final entry in categorizedEntries)
          _MovementRow(
            label: 'Category Allocation',
            value: entry.memo?.isNotEmpty == true
                ? '${_formatCategory(entry.categoryId!)} · ${entry.memo}'
                : _formatCategory(entry.categoryId!),
            trailing: MoneyFormatter.formatMinorUnits(
              entry.amountMinor,
              entry.currency,
              showPlusSign: true,
            ),
            onTap: _openCategoryCallback(entry.categoryId),
          ),
      ];
    }

    final accLabel = isOutflow ? 'From Account (Credit)' : 'Destination Account';
    final list = <Widget>[
      _MovementRow(
        label: accLabel,
        value: acc?.account.name ?? primary.accountId,
        trailing: accBal,
      ),
    ];

    for (final entry in tx.entries) {
      final catLabel = entry.categoryId == null
          ? 'Uncategorized'
          : _formatCategory(entry.categoryId!);
      final roleLabel = switch (entry.entryRole) {
        LedgerEntryRole.outflow => 'To Category (Debit)',
        LedgerEntryRole.inflow => 'Category Allocation',
        LedgerEntryRole.assetBuyFee ||
        LedgerEntryRole.assetSellFee ||
        LedgerEntryRole.dividendFee =>
          'Fee / Tax',
        LedgerEntryRole.adjustment => 'Reconciliation',
        _ => entry.entryRole.dbValue,
      };
      list.add(
        _MovementRow(
          label: roleLabel,
          value: entry.memo?.isNotEmpty == true
              ? '$catLabel · ${entry.memo}'
              : catLabel,
          trailing: MoneyFormatter.formatMinorUnits(
            entry.amountMinor,
            entry.currency,
            showPlusSign: true,
          ),
          onTap: _openCategoryCallback(entry.categoryId),
        ),
      );
    }
    return list;
  }
}

class _MovementRow extends StatelessWidget {
  const _MovementRow({
    required this.label,
    required this.value,
    this.trailing,
    this.valueIsWarning = false,
    this.onTap,
  });

  final String label;
  final String value;
  final String? trailing;
  final bool valueIsWarning;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final rowContent = Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMd(
                    color: valueIsWarning
                        ? colors.warning
                        : (onTap != null ? colors.primary : colors.onSurface),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.sm),
            MoneyText(
              trailing!,
              style: AppTypography.monoSm(
                color: colors.onSurfaceMuted,
              ),
            ),
          ],
          if (onTap != null) ...[
            const SizedBox(width: AppSpacing.xs),
            Icon(
              Icons.chevron_right,
              size: 16,
              color: colors.onSurfaceMuted,
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return rowContent;
    return InkWell(
      onTap: onTap,
      child: rowContent,
    );
  }
}

class _NotesAndMetadataCard extends StatelessWidget {
  const _NotesAndMetadataCard({
    required this.tx,
    required this.accountById,
  });

  final LedgerTransaction tx;
  final Map<String, AccountWithBalance> accountById;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final hasNote = tx.note != null && tx.note!.trim().isNotEmpty;
    final impact = _cashflowImpactLabel();

    return LedgerCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Memo',
            style: AppTypography.labelSm(color: colors.onSurfaceMuted),
          ),
          const SizedBox(height: 4),
          Text(
            hasNote ? tx.note! : 'No memo recorded.',
            style: AppTypography.bodyMd(
              color: hasNote ? colors.onSurface : colors.onSurfaceMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outline, width: 1)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Cashflow Impact',
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    impact,
                    textAlign: TextAlign.right,
                    style: AppTypography.labelSm(color: colors.onSurface),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: colors.outline, width: 1)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recorded Currency',
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                ),
                Text(
                  tx.txCurrency.toUpperCase() == tx.baseCurrency.toUpperCase()
                      ? tx.txCurrency
                      : '${tx.txCurrency} (Base ${tx.baseCurrency})',
                  style: AppTypography.monoSm(color: colors.onSurface),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _cashflowImpactLabel() {
    final monthStr = DateFormat('MMM yyyy').format(tx.occurredAt.toLocal());
    switch (tx.txType) {
      case TransactionType.withdrawal:
        return 'Included in $monthStr Outflow';
      case TransactionType.deposit:
        return 'Included in $monthStr Inflow';
      case TransactionType.accountTransfer:
        if (tx.entries.length >= 2) {
          final outEntry = tx.entries.firstWhere(
            (e) => e.amountMinor < 0,
            orElse: () => tx.entries.first,
          );
          final inEntry = tx.entries.firstWhere(
            (e) => e.amountMinor > 0,
            orElse: () => tx.entries.last,
          );
          final fromType = accountById[outEntry.accountId]?.account.accountType;
          final toType = accountById[inEntry.accountId]?.account.accountType;
          if (fromType == AccountType.daily &&
              toType == AccountType.investment) {
            return 'Included in $monthStr Daily Outflow';
          }
          if (fromType == AccountType.investment &&
              toType == AccountType.daily) {
            return 'Included in $monthStr Daily Inflow';
          }
        }
        return 'Excluded from Inflow & Outflow';
      case TransactionType.categoryReallocation:
      case TransactionType.balanceAdjustment:
        return 'Excluded from Inflow & Outflow';
      case TransactionType.assetBuy:
      case TransactionType.assetSell:
      case TransactionType.dividend:
        return 'Investment Portfolio & Cash';
    }
  }
}

String _typeLabel(TransactionType type) {
  return switch (type) {
    TransactionType.deposit => 'Inflow',
    TransactionType.withdrawal => 'Outflow',
    TransactionType.accountTransfer => 'Transfer',
    TransactionType.categoryReallocation => 'Reallocation',
    TransactionType.assetBuy => 'Trade Buy',
    TransactionType.assetSell => 'Trade Sell',
    TransactionType.dividend => 'Dividend',
    TransactionType.balanceAdjustment => 'Reconcile',
  };
}
