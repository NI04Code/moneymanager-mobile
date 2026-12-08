import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/converted_money_text.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_holding_summary.dart';

class HoldingSummaryTile extends StatelessWidget {
  const HoldingSummaryTile({
    super.key,
    required this.holding,
    this.baseCurrency,
    this.fxTable,
  });

  final AssetHoldingSummary holding;
  final String? baseCurrency;
  final FxRateTable? fxTable;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isGain = holding.unrealizedPlMinor >= 0;
    final cur = holding.position.currency;
    final isManual = holding.asset.priceSource == PriceSource.manual ||
        holding.asset.isManualOverride;

    return Padding(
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
                child: Row(
                  children: [
                    Text(
                      holding.asset.ticker,
                      style: AppTypography.monoSm(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        '${holding.asset.name} · ${holding.accountName}',
                        style: AppTypography.bodySm(color: colors.onSurfaceMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ConvertedMoneyText(
                amountMinor: holding.currentMarketValueMinor,
                nativeCurrency: cur,
                baseCurrency: baseCurrency ?? cur,
                fxTable: fxTable,
                crossAxisAlignment: CrossAxisAlignment.end,
                primaryStyle: AppTypography.bodyMd(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w500,
                  tabular: true,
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
                    Flexible(
                      child: Text(
                        '${MoneyFormatter.formatDecimal(holding.position.unitsHeld, maxFractionDigits: 4)}u · '
                        'Avg ${MoneyFormatter.formatDecimal(holding.averageCostPerUnit, maxFractionDigits: 2)} · '
                        'Last ${MoneyFormatter.formatDecimal(holding.asset.lastPrice, maxFractionDigits: 2)}',
                        style: AppTypography.bodySm(
                          color: colors.onSurfaceMuted,
                          tabular: true,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    LedgerBadge(
                      label: isManual ? 'MANUAL' : 'AUTO',
                      variant: isManual
                          ? LedgerBadgeVariant.warning
                          : LedgerBadgeVariant.neutral,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              LedgerBadge(
                label:
                    '${MoneyFormatter.formatDecimal(holding.unrealizedPlPercent, maxFractionDigits: 1, showPlusSign: true)}%',
                variant:
                    isGain ? LedgerBadgeVariant.gain : LedgerBadgeVariant.loss,
                tabular: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
