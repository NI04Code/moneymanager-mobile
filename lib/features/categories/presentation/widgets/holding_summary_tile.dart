import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/edit_asset_dialog.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset_holding_summary.dart';

/// Account-grouped Scoped Holdings list styled after Stockbit's portfolio table.
class ScopedHoldingsSectionList extends StatelessWidget {
  const ScopedHoldingsSectionList({
    super.key,
    required this.holdings,
    this.baseCurrency,
    this.fxTable,
  });

  final List<AssetHoldingSummary> holdings;
  final String? baseCurrency;
  final FxRateTable? fxTable;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final groups = <({
      String accountId,
      String accountName,
      String currency,
      List<AssetHoldingSummary> items,
    })>[];
    final indexByAccount = <String, int>{};

    for (final h in holdings) {
      final idx = indexByAccount[h.position.accountId];
      if (idx == null) {
        indexByAccount[h.position.accountId] = groups.length;
        groups.add((
          accountId: h.position.accountId,
          accountName: h.accountName,
          currency: h.position.currency,
          items: [h],
        ));
      } else {
        groups[idx].items.add(h);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var gIdx = 0; gIdx < groups.length; gIdx++) ...[
          if (gIdx > 0) const SizedBox(height: AppSpacing.md),
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  groups[gIdx].accountName,
                  style: AppTypography.labelLg(color: colors.onSurface),
                ),
                Text(
                  '${groups[gIdx].items.length} '
                  '${groups[gIdx].items.length == 1 ? 'asset' : 'assets'} · '
                  '${groups[gIdx].currency}',
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                ),
              ],
            ),
          ),
          LedgerCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                const _StockbitHoldingsHeader(),
                Divider(height: 1, thickness: 1, color: colors.outline),
                for (var i = 0; i < groups[gIdx].items.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, thickness: 1, color: colors.outline),
                  HoldingSummaryTile(
                    holding: groups[gIdx].items[i],
                    baseCurrency: baseCurrency,
                    fxTable: fxTable,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StockbitHoldingsHeader extends StatelessWidget {
  const _StockbitHoldingsHeader();

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final style = AppTypography.labelSm(color: colors.onSurfaceMuted);
    return Container(
      color: colors.surfaceSunken,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Code', style: style),
                Text('Qty', style: style),
              ],
            ),
          ),
          Expanded(
            flex: 25,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Invested', style: style),
                Text('Avg Price', style: style),
              ],
            ),
          ),
          Expanded(
            flex: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Market', style: style),
                Text('Current Price', style: style),
              ],
            ),
          ),
          Expanded(
            flex: 25,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('P&L', style: style),
                Text('Gain', style: style),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HoldingSummaryTile extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final posCur = holding.position.currency.toUpperCase();
    final assetCur = holding.asset.currency.toUpperCase();
    final targetCur = (baseCurrency ?? posCur).toUpperCase();

    final invested = _resolveMinor(
      nativeMinor: holding.investedPrincipalMinor,
      baseMinor: holding.investedPrincipalBaseMinor,
      nativeCur: posCur,
      targetCur: targetCur,
    );
    final market = _resolveMinor(
      nativeMinor: holding.currentMarketValueMinor,
      baseMinor: holding.currentMarketValueBaseMinor,
      nativeCur: posCur,
      targetCur: targetCur,
    );
    final pl = _resolveMinor(
      nativeMinor: holding.unrealizedPlMinor,
      baseMinor: holding.unrealizedPlBaseMinor,
      nativeCur: posCur,
      targetCur: targetCur,
      showPlusSign: true,
    );

    final displayAvg = _convertUnitPrice(
      price: holding.averageCostPerUnit,
      fromCur: posCur,
      toCur: targetCur,
    );
    final displayLast = _convertUnitPrice(
      price: holding.asset.lastPrice,
      fromCur: assetCur,
      toCur: targetCur,
    );

    final isPlGain = pl.minor >= 0;
    final plColor = isPlGain ? colors.gain : colors.loss;
    final priceColor = displayLast > displayAvg
        ? colors.gain
        : displayLast < displayAvg
            ? colors.loss
            : colors.onSurfaceMuted;

    return InkWell(
      onTap: () => showEditAssetDialog(
        context,
        initialTicker: holding.asset.ticker,
        initialName: holding.asset.name,
        onSave: ({required ticker, required name}) async {
          final res = await ref.read(investmentRepositoryProvider).updateAsset(
                assetId: holding.asset.id,
                ticker: ticker,
                name: name,
              );
          return res.fold(
            onSuccess: (_) => null,
            onFailure: (f) => f.message,
          );
        },
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        child: Row(
        children: [
          Expanded(
            flex: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  holding.asset.ticker,
                  style: AppTypography.monoSm(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  MoneyFormatter.formatDecimal(
                    holding.position.unitsHeld,
                    maxFractionDigits: 4,
                  ),
                  style: AppTypography.bodySm(
                    color: colors.onSurfaceMuted,
                    tabular: true,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          _RightMetricCell(
            flex: 25,
            top: invested.text,
            bottom: MoneyFormatter.formatDecimal(
              displayAvg,
              maxFractionDigits: 2,
            ),
            topColor: colors.onSurface,
            bottomColor: colors.onSurfaceMuted,
          ),
          _RightMetricCell(
            flex: 26,
            top: market.text,
            bottom: MoneyFormatter.formatDecimal(
              displayLast,
              maxFractionDigits: 2,
            ),
            topColor: colors.onSurface,
            bottomColor: priceColor,
          ),
          _RightMetricCell(
            flex: 25,
            top: pl.text,
            bottom:
                '${MoneyFormatter.formatDecimal(holding.unrealizedPlPercent, maxFractionDigits: 2, showPlusSign: true)}%',
            topColor: plColor,
            bottomColor: plColor,
          ),
        ],
      ),
      ),
    );
  }

  Decimal _convertUnitPrice({
    required Decimal price,
    required String fromCur,
    required String toCur,
  }) {
    if (fromCur == toCur || fxTable == null) return price;
    final rate = fxTable!.resolveRate(fromCurrency: fromCur, toCurrency: toCur);
    return rate == null ? price : price * rate;
  }

  ({String text, int minor}) _resolveMinor({
    required int nativeMinor,
    required int baseMinor,
    required String nativeCur,
    required String targetCur,
    bool showPlusSign = false,
  }) {
    if (nativeCur == targetCur) {
      return (
        text: MoneyFormatter.formatMinorUnits(
          nativeMinor,
          nativeCur,
          showSymbol: false,
          showPlusSign: showPlusSign,
        ),
        minor: nativeMinor,
      );
    }
    final conv = fxTable?.convertMinor(
      amountMinor: nativeMinor,
      fromCurrency: nativeCur,
      toCurrency: targetCur,
    );
    if (conv != null && !conv.missingRate) {
      return (
        text: MoneyFormatter.formatMinorUnits(
          conv.amountMinor,
          targetCur,
          showSymbol: false,
          showPlusSign: showPlusSign,
        ),
        minor: conv.amountMinor,
      );
    }
    return (
      text: MoneyFormatter.formatMinorUnits(
        baseMinor,
        targetCur,
        showSymbol: false,
        showPlusSign: showPlusSign,
      ),
      minor: baseMinor,
    );
  }
}

class _RightMetricCell extends StatelessWidget {
  const _RightMetricCell({
    required this.flex,
    required this.top,
    required this.bottom,
    required this.topColor,
    required this.bottomColor,
  });

  final int flex;
  final String top;
  final String bottom;
  final Color topColor;
  final Color bottomColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Padding(
        padding: const EdgeInsets.only(left: AppSpacing.xs),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: MoneyText(
                top,
                style: AppTypography.bodySm(
                  color: topColor,
                  fontWeight: FontWeight.w600,
                  tabular: true,
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: MoneyText(
                bottom,
                style: AppTypography.labelSm(
                  color: bottomColor,
                  tabular: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
