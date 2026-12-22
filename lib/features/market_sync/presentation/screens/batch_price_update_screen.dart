import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_filter_pill.dart';
import 'package:moneymanager_mobile/core/utils/currency_input_formatter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';

class BatchPriceUpdateScreen extends ConsumerStatefulWidget {
  const BatchPriceUpdateScreen({super.key});

  @override
  ConsumerState<BatchPriceUpdateScreen> createState() =>
      _BatchPriceUpdateScreenState();
}

class _BatchPriceUpdateScreenState
    extends ConsumerState<BatchPriceUpdateScreen> {
  final Map<String, TextEditingController> _controllers = {};
  bool _manualOnly = true;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final assetsAsync = ref.watch(allAssetsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Update Valuations'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: LedgerFilterPill(
              label: 'Manual Only',
              selected: _manualOnly,
              onTap: () => setState(() => _manualOnly = !_manualOnly),
            ),
          ),
        ],
      ),
      body: assetsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading assets: $e')),
        data: (assets) {
          final visible = _manualOnly
              ? assets
                  .where(
                    (a) =>
                        (a.priceSource == PriceSource.manual ||
                            a.isManualOverride) &&
                        a.assetClass != AssetClass.deposito,
                  )
                  .toList(growable: false)
              : assets;

          if (visible.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: LedgerCard(
                  child: Text(
                    'No Gold / NAV / manual assets found. Toggle "Manual Only" off to view all assets.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySm(color: colors.onSurfaceMuted),
                  ),
                ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.pageMargin),
                  children: [
                    LedgerCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            decoration: BoxDecoration(
                              color: colors.surfaceSunken,
                              border: Border(
                                bottom: BorderSide(
                                  color: colors.outline,
                                  width: 1,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    'Asset',
                                    style: AppTypography.labelSm(
                                      color: colors.onSurfaceMuted,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'Prev NAV',
                                    textAlign: TextAlign.right,
                                    style: AppTypography.labelSm(
                                      color: colors.onSurfaceMuted,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    'New NAV',
                                    textAlign: TextAlign.right,
                                    style: AppTypography.labelSm(
                                      color: colors.onSurfaceMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          for (var i = 0; i < visible.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: colors.outline,
                              ),
                            _BatchAssetRow(
                              asset: visible[i],
                              controller: _controllers.putIfAbsent(
                                visible[i].id,
                                () => TextEditingController(
                                  text: MoneyFormatter.formatEditableDecimal(
                                    visible[i].lastPrice,
                                    visible[i].currency,
                                    maxFractionDigits: 8,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(AppSpacing.pageMargin),
                decoration: BoxDecoration(
                  color: colors.surfaceElevated,
                  border: Border(
                    top: BorderSide(color: colors.outline, width: 1),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saving ? null : () => _saveAll(visible),
                      child: Text(
                        _saving ? 'Saving...' : 'Save All & Recalculate',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _saveAll(List<Asset> visibleAssets) async {
    final updates = <String, Decimal>{};
    for (final asset in visibleAssets) {
      final raw = _controllers[asset.id]?.text.trim() ?? '';
      final parsed = MoneyFormatter.parseDecimalInput(
        raw,
        currencyCode: asset.currency,
      );
      if (parsed == null || parsed < Decimal.zero) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invalid price for ${asset.ticker}.')),
        );
        return;
      }
      if (parsed != asset.lastPrice) {
        updates[asset.id] = parsed;
      }
    }

    if (updates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No price changes to save.')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final res =
          await ref.read(batchManualPriceUpdateUseCaseProvider).execute(updates);
      if (!mounted) return;
      res.fold(
        onSuccess: (count) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Updated $count asset price(s).')),
        ),
        onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(f.message)),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _BatchAssetRow extends StatelessWidget {
  const _BatchAssetRow({
    required this.asset,
    required this.controller,
  });

  final Asset asset;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  asset.ticker,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.monoSm(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  asset.isWeightOrNav && asset.effectiveUnitLabel.isNotEmpty
                      ? '${asset.name} (${asset.currency}/${asset.effectiveUnitLabel})'
                      : '${asset.name} (${asset.currency})',
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              MoneyFormatter.formatDecimal(
                asset.lastPrice,
                maxFractionDigits: 2,
              ),
              textAlign: TextAlign.right,
              style: AppTypography.bodySm(
                color: colors.onSurfaceMuted,
                tabular: true,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 2,
            child: TextField(
              controller: controller,
              textAlign: TextAlign.right,
              inputFormatters: <TextInputFormatter>[
                CurrencyAmountInputFormatter(
                  currencyCode: asset.currency,
                  allowDecimal: true,
                  maxFractionDigits: 8,
                ),
              ],
              style: AppTypography.bodySm(
                color: colors.onSurface,
                tabular: true,
              ),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
