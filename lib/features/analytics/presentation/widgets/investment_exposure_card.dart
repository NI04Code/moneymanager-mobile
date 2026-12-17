import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/features/analytics/domain/entities/segregated_analytics.dart';
import 'package:moneymanager_mobile/features/analytics/presentation/widgets/analytics_shared_widgets.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/analytics_summary.dart';

enum _ExposureMode { category, account, currency, assetClass }

class InvestmentExposureCard extends StatefulWidget {
  const InvestmentExposureCard({
    super.key,
    required this.summary,
    required this.palette,
  });

  final InvestmentAnalyticsSummary summary;
  final List<Color> palette;

  @override
  State<InvestmentExposureCard> createState() => _InvestmentExposureCardState();
}

class _InvestmentExposureCardState extends State<InvestmentExposureCard> {
  _ExposureMode _mode = _ExposureMode.category;

  List<AllocationBreakdownItem> get _activeItems => switch (_mode) {
        _ExposureMode.category => widget.summary.portfolioAllocation,
        _ExposureMode.account => widget.summary.accountAllocation,
        _ExposureMode.currency => widget.summary.currencyAllocation,
        _ExposureMode.assetClass => widget.summary.assetClassAllocation,
      };

  static const _tabs = [
    (mode: _ExposureMode.category, label: 'Category'),
    (mode: _ExposureMode.account, label: 'Account'),
    (mode: _ExposureMode.currency, label: 'Currency'),
    (mode: _ExposureMode.assetClass, label: 'Class'),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final items = _activeItems;

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Portfolio Exposure',
                style: AppTypography.titleMd(color: colors.onSurface),
              ),
              Text(
                items.isEmpty ? '0.0%' : '100.0%',
                style: AppTypography.labelSm(
                  color: colors.onSurfaceMuted,
                  tabular: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: colors.surfaceSunken,
              borderRadius: BorderRadius.circular(AppRadius.regular),
              border: Border.all(color: colors.outline, width: 1),
            ),
            child: Row(
              children: _tabs.map((tab) {
                final selected = tab.mode == _mode;
                return Expanded(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      onTap: () => setState(() => _mode = tab.mode),
                      child: AnimatedContainer(
                        duration: AppDurations.stateChange,
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.sm,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected
                              ? colors.surfaceElevated
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: selected
                              ? Border.all(color: colors.outline, width: 1)
                              : null,
                        ),
                        child: Text(
                          tab.label,
                          style: AppTypography.labelSm(
                            color: selected
                                ? colors.primary
                                : colors.onSurfaceMuted,
                          ).copyWith(
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(growable: false),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AnalyticsSegmentedBar(items: items, palette: widget.palette),
          const SizedBox(height: AppSpacing.md),
          if (items.isEmpty)
            Text(
              'No open investment holdings yet.',
              style: AppTypography.bodySm(color: colors.onSurfaceMuted),
            )
          else
            Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, thickness: 1, color: colors.outline),
                  AnalyticsBreakdownTile(
                    item: items[i],
                    dotColor: widget.palette[i % widget.palette.length],
                    baseCurrency: widget.summary.baseCurrency,
                    showCapRatio: false,
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}
