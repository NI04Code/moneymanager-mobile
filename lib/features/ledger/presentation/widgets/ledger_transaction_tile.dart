import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/converted_money_text.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';

class LedgerTransactionTile extends StatefulWidget {
  const LedgerTransactionTile({
    super.key,
    required this.transaction,
    this.baseCurrency,
    this.fxTable,
    this.accountNames = const {},
    this.categoryNames = const {},
    this.showDate = false,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  final LedgerTransaction transaction;
  final String? baseCurrency;
  final FxRateTable? fxTable;
  final Map<String, String> accountNames;
  final Map<String, String> categoryNames;
  final bool showDate;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  State<LedgerTransactionTile> createState() => _LedgerTransactionTileState();
}

class _LedgerTransactionTileState extends State<LedgerTransactionTile>
    with SingleTickerProviderStateMixin {
  static const double _actionButtonWidth = 56;
  late final AnimationController _controller;

  double get _totalActionWidth =>
      (widget.onEdit != null ? _actionButtonWidth : 0) +
      (widget.onDelete != null ? _actionButtonWidth : 0);

  bool get _hasSwipeActions => _totalActionWidth > 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppDurations.surfaceEnter,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open() {
    _controller.animateTo(1, curve: Curves.easeOutCubic);
  }

  void _close() {
    _controller.animateTo(0, curve: Curves.easeOutCubic);
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    if (!_hasSwipeActions) return;
    final delta = details.primaryDelta ?? 0;
    // Dragging left (negative delta) increases reveal progress [0..1].
    _controller.value =
        (_controller.value - delta / _totalActionWidth).clamp(0.0, 1.0);
  }

  void _handleDragEnd(DragEndDetails details) {
    if (!_hasSwipeActions) return;
    final velocity = details.primaryVelocity ?? 0;
    if (velocity < -300 || (_controller.value >= 0.4 && velocity <= 300)) {
      _open();
    } else {
      _close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final tx = widget.transaction;
    final primaryEntry = tx.entries.isNotEmpty ? tx.entries.first : null;
    final netMinor = tx.entries.fold<int>(
      0,
      (acc, e) => acc + e.amountMinor,
    );

    final isInternalMove = tx.txType == TransactionType.accountTransfer ||
        tx.txType == TransactionType.categoryReallocation;
    final feeMinor = tx.feeMinor;
    final displayMinor = tx.displayAmountMinor;

    final amountColor = isInternalMove
        ? colors.onSurface
        : (netMinor > 0
            ? colors.gain
            : (netMinor < 0 ? colors.loss : colors.onSurface));

    final typeLabel = _labelForType(tx.txType);
    final accountPill = _buildFlowBadge(primaryEntry, isInternalMove);
    final categoryPath = _buildCategorySummary(primaryEntry, typeLabel);

    final foreground = Material(
      color: colors.surfaceElevated,
      child: InkWell(
        onTap: () {
          if (_controller.value > 0.1) {
            _close();
          } else {
            (widget.onTap ?? widget.onEdit)?.call();
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      tx.description.isNotEmpty ? tx.description : typeLabel,
                      style: AppTypography.bodyMd(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 185),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        ConvertedMoneyText(
                          amountMinor: displayMinor,
                          nativeCurrency: tx.txCurrency,
                          baseCurrency: widget.baseCurrency ?? tx.txCurrency,
                          fxTable: widget.fxTable,
                          directRateToBase: widget.baseCurrency != null &&
                                  tx.baseCurrency.toUpperCase() ==
                                      widget.baseCurrency!.toUpperCase() &&
                                  tx.fxRateToBase > Decimal.zero
                              ? tx.fxRateToBase
                              : null,
                          showPlusSign: !isInternalMove,
                          shrinkToFit: true,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          primaryStyle: AppTypography.bodyMd(
                            color: amountColor,
                            fontWeight: FontWeight.w500,
                            tabular: true,
                          ),
                        ),
                        if (feeMinor > 0)
                          MoneyText(
                            'Fee: ${MoneyFormatter.formatMinorUnits(feeMinor, tx.txCurrency)}',
                            shrinkToFit: true,
                            textAlign: TextAlign.end,
                            style: AppTypography.labelSm(
                              color: colors.onSurfaceMuted,
                              tabular: true,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        if (accountPill != null) ...[
                          LedgerBadge(
                            label: accountPill,
                            variant: LedgerBadgeVariant.neutral,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                        Expanded(
                          child: Text(
                            categoryPath,
                            style: AppTypography.bodySm(
                              color: colors.onSurfaceMuted,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.showDate) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      DateFormat('MMM d, y').format(tx.occurredAt.toLocal()),
                      style: AppTypography.monoSm(color: colors.onSurfaceMuted),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (!_hasSwipeActions) {
      return foreground;
    }

    return ClipRect(
      child: GestureDetector(
        onHorizontalDragUpdate: _handleDragUpdate,
        onHorizontalDragEnd: _handleDragEnd,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final offsetX = -_controller.value * _totalActionWidth;
            final revealed = _controller.value > 0.02;
            return Stack(
              children: [
                if (revealed)
                  Positioned.fill(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        width: _totalActionWidth,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (widget.onEdit != null)
                              _SwipeActionIcon(
                                icon: Icons.edit_outlined,
                                tooltip: 'Edit',
                                backgroundColor: colors.primaryContainer,
                                iconColor: colors.onPrimaryContainer,
                                width: _actionButtonWidth,
                                onTap: () {
                                  _close();
                                  widget.onEdit!();
                                },
                              ),
                            if (widget.onDelete != null)
                              _SwipeActionIcon(
                                icon: Icons.delete_outline,
                                tooltip: 'Delete',
                                backgroundColor: colors.lossContainer,
                                iconColor: colors.onLossContainer,
                                width: _actionButtonWidth,
                                onTap: () {
                                  _close();
                                  widget.onDelete!();
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                Transform.translate(
                  offset: Offset(offsetX, 0),
                  child: child,
                ),
              ],
            );
          },
          child: foreground,
        ),
      ),
    );
  }

  String? _buildFlowBadge(LedgerEntry? primary, bool isInternalMove) {
    final tx = widget.transaction;
    if (primary == null) return null;
    if (tx.txType == TransactionType.accountTransfer &&
        tx.entries.length >= 2) {
      final outEntry = tx.entries.firstWhere(
        (e) => e.amountMinor < 0,
        orElse: () => primary,
      );
      final inEntry = tx.entries.firstWhere(
        (e) => e.amountMinor > 0,
        orElse: () => primary,
      );
      final fromName = widget.accountNames[outEntry.accountId] ?? 'Account';
      final toName = widget.accountNames[inEntry.accountId] ?? 'Account';
      return '$fromName → $toName';
    }
    final accName = widget.accountNames[primary.accountId];
    if (accName == null) return null;
    final prefix = primary.amountMinor >= 0 ? 'To: ' : 'From: ';
    return isInternalMove ? accName : '$prefix$accName';
  }

  String _buildCategorySummary(LedgerEntry? primary, String typeLabel) {
    final tx = widget.transaction;
    if (primary == null) return typeLabel;
    if (tx.txType == TransactionType.accountTransfer ||
        tx.txType == TransactionType.categoryReallocation) {
      final outEntry = tx.entries.firstWhere(
        (e) => e.amountMinor < 0,
        orElse: () => primary,
      );
      final inEntry = tx.entries.firstWhere(
        (e) => e.amountMinor > 0,
        orElse: () => primary,
      );
      final fromCat = outEntry.categoryId == null
          ? null
          : widget.categoryNames[outEntry.categoryId];
      final toCat = inEntry.categoryId == null
          ? null
          : widget.categoryNames[inEntry.categoryId];
      if (fromCat != null && toCat != null) {
        return fromCat == toCat
            ? '$typeLabel · $fromCat'
            : '$fromCat → $toCat';
      }
    }
    final catName = primary.categoryId == null
        ? null
        : widget.categoryNames[primary.categoryId];
    if (tx.txType == TransactionType.deposit && tx.entries.length > 1) {
      return '$typeLabel · Split (${tx.entries.length})';
    }
    return catName == null ? typeLabel : '$typeLabel · $catName';
  }

  String _labelForType(TransactionType type) {
    return switch (type) {
      TransactionType.deposit => 'Income',
      TransactionType.withdrawal => 'Expense',
      TransactionType.accountTransfer => 'Transfer',
      TransactionType.categoryReallocation => 'Reallocation',
      TransactionType.assetBuy => 'Trade Buy',
      TransactionType.assetSell => 'Trade Sell',
      TransactionType.dividend => 'Dividend',
      TransactionType.balanceAdjustment => 'Reconcile',
    };
  }
}

class _SwipeActionIcon extends StatelessWidget {
  const _SwipeActionIcon({
    required this.icon,
    required this.tooltip,
    required this.backgroundColor,
    required this.iconColor,
    required this.width,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color backgroundColor;
  final Color iconColor;
  final double width;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: backgroundColor,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: width,
            child: Center(
              child: Icon(icon, size: 18, color: iconColor),
            ),
          ),
        ),
      ),
    );
  }
}
