import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/analytics_shared_widgets.dart';

class InvestmentHealthCard extends StatelessWidget {
  const InvestmentHealthCard({super.key, required this.summary});

  final InvestmentAnalyticsSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final allInPct = summary.allInReturnPercent;
    final isNetGain = summary.organicGainMinor >= 0;
    final pctLabel =
        '${MoneyFormatter.formatDecimal(allInPct, maxFractionDigits: 2, showPlusSign: true)}%';

    final deployedPct = summary.deployedPercent;
    final cashPct = summary.totalMarketValueMinor > 0
        ? Decimal.fromInt(100) - deployedPct
        : Decimal.zero;
    final deployedFlex = summary.assetsMarketValueMinor.clamp(0, 1 << 30);
    final cashFlex = summary.totalBuyingPowerMinor.clamp(0, 1 << 30);

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Portfolio Health & Returns',
                  style: AppTypography.titleMd(color: colors.onSurface),
                ),
              ),
              LedgerBadge(
                label: pctLabel,
                variant:
                    isNetGain ? LedgerBadgeVariant.gain : LedgerBadgeVariant.loss,
                tabular: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AnalyticsTripletStrip(
            baseCurrency: summary.baseCurrency,
            firstLabel: 'Total Value',
            firstMinor: summary.assetsMarketValueMinor,
            firstColor: colors.onSurface,
            firstShowPlus: false,
            secondLabel: 'Invested',
            secondMinor: summary.totalCostBasisMinor,
            secondColor: colors.onSurface,
            thirdLabel: 'Buying Power',
            thirdMinor: summary.totalBuyingPowerMinor,
            thirdColor: colors.primary,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Deployed ${MoneyFormatter.formatDecimal(deployedPct, maxFractionDigits: 1)}%',
                style: AppTypography.labelSm(
                  color: colors.onSurfaceMuted,
                  tabular: true,
                ),
              ),
              Text(
                'Idle Cash ${MoneyFormatter.formatDecimal(cashPct, maxFractionDigits: 1)}%',
                style: AppTypography.labelSm(
                  color: colors.onSurfaceMuted,
                  tabular: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xs),
            child: SizedBox(
              height: 6,
              child: (deployedFlex + cashFlex) == 0
                  ? Container(color: colors.surfaceSunken)
                  : Row(
                      children: [
                        if (deployedFlex > 0)
                          Expanded(
                            flex: deployedFlex,
                            child: Container(color: colors.primary),
                          ),
                        if (cashFlex > 0)
                          Expanded(
                            flex: cashFlex,
                            child: Container(color: colors.onSurfaceFaint),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _ReturnCell(
                  label: 'Unrealized P/L',
                  amountMinor: summary.unrealizedPlMinor,
                  currency: summary.baseCurrency,
                  showPlusSign: true,
                  color: summary.unrealizedPlMinor >= 0
                      ? colors.gain
                      : colors.loss,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ReturnCell(
                  label: 'Realized P/L',
                  amountMinor: summary.realizedPlMinor,
                  currency: summary.baseCurrency,
                  showPlusSign: true,
                  color: summary.realizedPlMinor >= 0
                      ? colors.gain
                      : colors.loss,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: _ReturnCell(
                  label: 'Dividends',
                  amountMinor: summary.totalDividendsMinor,
                  currency: summary.baseCurrency,
                  showPlusSign: summary.totalDividendsMinor > 0,
                  color: summary.totalDividendsMinor > 0
                      ? colors.gain
                      : colors.onSurfaceMuted,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ReturnCell(
                  label: 'Fees & Taxes',
                  amountMinor: -summary.totalFeesPaidMinor,
                  currency: summary.baseCurrency,
                  showPlusSign: false,
                  color: summary.totalFeesPaidMinor > 0
                      ? colors.loss
                      : colors.onSurfaceMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReturnCell extends StatelessWidget {
  const _ReturnCell({
    required this.label,
    required this.amountMinor,
    required this.currency,
    required this.showPlusSign,
    required this.color,
  });

  final String label;
  final int amountMinor;
  final String currency;
  final bool showPlusSign;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: BorderRadius.circular(AppRadius.regular),
        border: Border.all(color: colors.outline, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.labelSm(color: colors.onSurfaceMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          MoneyText(
            MoneyFormatter.formatCompactMinorUnits(
              amountMinor,
              currency,
              showPlusSign: showPlusSign,
            ),
            style: AppTypography.bodySm(
              color: color,
              fontWeight: FontWeight.w600,
              tabular: true,
            ),
          ),
        ],
      ),
    );
  }
}
