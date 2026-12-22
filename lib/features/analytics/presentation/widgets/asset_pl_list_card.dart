import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';

class AssetPlSection extends StatelessWidget {
  const AssetPlSection({super.key, required this.summary});

  final InvestmentAnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final items = summary.assetPlItems;
    final holdingsTotal = summary.assetsMarketValueMinor;

    String? topWeightLabel;
    var highConcentration = false;
    if (items.isNotEmpty && holdingsTotal > 0 && items.first.marketValueMinor > 0) {
      final topPct = DecimalMath.computeReturnPercent(
        profitLossMinor: items.first.marketValueMinor,
        costBasisMinor: holdingsTotal,
      );
      highConcentration = topPct >= Decimal.fromInt(40);
      final rawTicker = items.first.ticker;
      final compactTicker = rawTicker.length > 10
          ? '${rawTicker.substring(0, 10)}…'
          : rawTicker;
      topWeightLabel =
          'Top 1: $compactTicker (${MoneyFormatter.formatDecimal(topPct, maxFractionDigits: 1)}%)';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'P&L by Asset',
              style: AppTypography.labelLg(color: colors.onSurfaceMuted),
            ),
            if (topWeightLabel != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: LedgerBadge(
                  label: topWeightLabel,
                  variant: highConcentration
                      ? LedgerBadgeVariant.warning
                      : LedgerBadgeVariant.neutral,
                  tabular: true,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (items.isEmpty)
          LedgerCard(
            child: Text(
              'No asset P&L data yet.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            ),
          )
        else
          LedgerCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, thickness: 1, color: colors.outline),
                  _AssetPlTile(
                    item: items[i],
                    holdingsTotalMinor: holdingsTotal,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _AssetPlTile extends StatelessWidget {
  const _AssetPlTile({
    required this.item,
    required this.holdingsTotalMinor,
  });

  final AssetPlItem item;
  final int holdingsTotalMinor;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final totalGain =
        item.unrealizedPlMinor + item.realizedPlMinor + item.dividendsMinor;
    final isGain = totalGain >= 0;
    final weightPct = holdingsTotalMinor > 0 && item.marketValueMinor > 0
        ? DecimalMath.computeReturnPercent(
            profitLossMinor: item.marketValueMinor,
            costBasisMinor: holdingsTotalMinor,
          )
        : null;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.ticker,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyMd(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (weightPct != null) ...[
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        '· ${MoneyFormatter.formatDecimal(weightPct, maxFractionDigits: 1)}% weight',
                        style: AppTypography.labelSm(
                          color: colors.onSurfaceMuted,
                          tabular: true,
                        ),
                      ),
                    ],
                  ],
                ),
                MoneyText(
                  'Unrealized ${MoneyFormatter.formatCompactMinorUnits(item.unrealizedPlMinor, item.currency, showPlusSign: true)} · Realized ${MoneyFormatter.formatCompactMinorUnits(item.realizedPlMinor + item.dividendsMinor, item.currency, showPlusSign: true)}',
                  style: AppTypography.bodySm(
                    color: colors.onSurfaceMuted,
                    tabular: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          LedgerBadge(
            label:
                '${MoneyFormatter.formatDecimal(item.returnPercent, maxFractionDigits: 2, showPlusSign: true)}%',
            variant: isGain ? LedgerBadgeVariant.gain : LedgerBadgeVariant.loss,
            tabular: true,
          ),
        ],
      ),
    );
  }
}
