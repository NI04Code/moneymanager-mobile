import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/edit_asset_dialog.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_filter_pill.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';

enum _AssetClassFilter {
  all('All'),
  stocks('Stocks'),
  etfs('ETFs'),
  crypto('Crypto'),
  unitManual('Gold / NAV'),
  fixedIncome('Fixed Income');

  const _AssetClassFilter(this.label);
  final String label;

  bool matches(Asset asset) => switch (this) {
        _AssetClassFilter.all => true,
        _AssetClassFilter.stocks => asset.assetClass == AssetClass.stock,
        _AssetClassFilter.etfs => asset.assetClass == AssetClass.etf,
        _AssetClassFilter.crypto => asset.assetClass == AssetClass.crypto,
        _AssetClassFilter.unitManual => asset.isWeightOrNav,
        _AssetClassFilter.fixedIncome => asset.isPrincipalBased,
      };
}

class AssetRegistryScreen extends ConsumerStatefulWidget {
  const AssetRegistryScreen({super.key});

  @override
  ConsumerState<AssetRegistryScreen> createState() =>
      _AssetRegistryScreenState();
}

class _AssetRegistryScreenState extends ConsumerState<AssetRegistryScreen> {
  final _searchCtrl = TextEditingController();
  _AssetClassFilter _filter = _AssetClassFilter.all;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final assetsAsync = ref.watch(allAssetsProvider);
    final impacts =
        ref.watch(assetDeletionImpactsProvider).valueOrNull ?? const {};
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final allAssets = assetsAsync.valueOrNull ?? const <Asset>[];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _AssetRegistryHeader(
              onBack: () => Navigator.of(context).pop(),
              onAdd: () => _openCreateAssetDialog(allAssets, baseCurrency),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.md,
                AppSpacing.pageMargin,
                AppSpacing.xs,
              ),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search assets by code, name, or type...',
                  prefixIcon: Icon(
                    Icons.search,
                    size: 18,
                    color: colors.onSurfaceMuted,
                  ),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                          icon: const Icon(Icons.clear, size: 16),
                        )
                      : null,
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pageMargin,
                ),
                children: [
                  for (final f in _AssetClassFilter.values) ...[
                    Center(
                      child: LedgerFilterPill(
                        label: f.label,
                        selected: _filter == f,
                        onTap: () => setState(() => _filter = f),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                ],
              ),
            ),
            Expanded(
              child: assetsAsync.when(
                skipLoadingOnReload: true,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.pageMargin),
                    child: LedgerCard(
                      child: Text(
                        'Failed to load assets: $e',
                        style: AppTypography.bodySm(color: colors.loss),
                      ),
                    ),
                  ),
                ),
                data: (assets) {
                  final tokens = _searchCtrl.text
                      .trim()
                      .toLowerCase()
                      .split(RegExp(r'\s+'))
                      .where((t) => t.isNotEmpty)
                      .toList(growable: false);
                  final filtered = assets.where((a) {
                    if (!_filter.matches(a)) return false;
                    if (tokens.isEmpty) return true;
                    final haystack =
                        '${a.ticker} ${a.name} ${a.assetClass.displayLabel} ${a.currency}'
                            .toLowerCase();
                    return tokens.every(haystack.contains);
                  }).toList(growable: false);

                  if (assets.isEmpty) {
                    return ListView(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        AppSpacing.lg,
                        AppSpacing.pageMargin,
                        AppSpacing.xl + AppSpacing.screenBottomInset(context),
                      ),
                      children: [
                        LedgerCard(
                          child: Column(
                            children: [
                              Icon(
                                Icons.inventory_2_outlined,
                                size: 32,
                                color: colors.onSurfaceMuted,
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Text(
                                'No assets registered yet',
                                style: AppTypography.titleMd(
                                  color: colors.onSurface,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                'Pre-register stocks, ETFs, crypto, Gold, or Depositos before recording trades.',
                                textAlign: TextAlign.center,
                                style: AppTypography.bodySm(
                                  color: colors.onSurfaceMuted,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.md),
                              FilledButton.icon(
                                onPressed: () => _openCreateAssetDialog(
                                  assets,
                                  baseCurrency,
                                ),
                                icon: const Icon(Icons.add, size: 18),
                                label: const Text('Register Asset'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }

                  if (filtered.isEmpty) {
                    return ListView(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        AppSpacing.lg,
                        AppSpacing.pageMargin,
                        AppSpacing.xl + AppSpacing.screenBottomInset(context),
                      ),
                      children: [
                        LedgerCard(
                          variant: LedgerCardVariant.sunken,
                          child: Text(
                            'No registered assets match your filter.',
                            textAlign: TextAlign.center,
                            style: AppTypography.bodySm(
                              color: colors.onSurfaceMuted,
                            ),
                          ),
                        ),
                      ],
                    );
                  }

                  return ListView.separated(
                    padding: EdgeInsets.fromLTRB(
                      AppSpacing.pageMargin,
                      AppSpacing.sm,
                      AppSpacing.pageMargin,
                      AppSpacing.xl + AppSpacing.screenBottomInset(context),
                    ),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (_, index) {
                      final asset = filtered[index];
                      final impact = impacts[asset.id] ??
                          AssetDeletionImpact(assetId: asset.id);
                      return _AssetRegistryCard(
                        asset: asset,
                        impact: impact,
                        onEdit: () => _openEditAsset(asset),
                        onDelete: () => _handleDeleteAsset(asset, impact),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCreateAssetDialog(
    List<Asset> existingAssets,
    String baseCurrency,
  ) {
    final normBase = baseCurrency.trim().toUpperCase();
    final existingCodes = existingAssets
        .map((a) => a.ticker.trim().toUpperCase())
        .where((c) => c.isNotEmpty)
        .toSet();
    final defaultMarket =
        normBase == 'IDR' ? AssetMarket.idx : AssetMarket.usGlobal;

    return showCreateAssetDialog(
      context,
      assetClassOptions: AssetClass.editOptions,
      marketOptions: AssetMarket.editOptions,
      defaultBaseCurrency: normBase,
      initialAssetClassValue: AssetClass.stock.dbValue,
      initialMarketValue: defaultMarket.dbValue,
      existingTickers: existingCodes,
      suggestTicker: (classVal, name) {
        final cls = AssetClass.fromDb(classVal);
        if (!cls.shouldSuggestCode) return '';
        return AssetCodeSuggester.suggest(
          assetClass: cls,
          name: name,
          existingCodes: existingCodes,
        );
      },
      onCreate: ({
        required ticker,
        required name,
        required assetClassValue,
        marketValue,
        initialPrice,
        unitLabel,
        interestRateBps,
        maturityDate,
      }) async {
        final assetClass = AssetClass.fromDb(assetClassValue);
        final pickedMarket = assetClass.supportsMarketSelection
            ? AssetMarket.fromDb(marketValue ?? defaultMarket.dbValue)
            : null;
        final normalizedTicker = pickedMarket == null
            ? ticker.trim().toUpperCase()
            : pickedMarket.normalizeTicker(ticker);
        final effectiveCurrency =
            pickedMarket?.defaultCurrency ?? normBase;
        final effectivePrice = assetClass.archetype ==
                InvestmentEntryArchetype.principalOnly
            ? Decimal.one
            : initialPrice;

        final res = await ref.read(investmentRepositoryProvider).createAsset(
              ticker: normalizedTicker,
              name: name,
              assetClass: assetClass,
              currency: effectiveCurrency,
              priceSource: assetClass.defaultPriceSource,
              initialPrice: effectivePrice,
              isManualOverride: assetClass.isManualValuationByDefault,
              unitLabel: unitLabel,
              interestRateBps: interestRateBps,
              maturityDate: maturityDate?.toUtc(),
            );
        return res.fold(
          onSuccess: (_) => null,
          onFailure: (f) => f.message,
        );
      },
    );
  }

  Future<void> _openEditAsset(Asset asset) {
    final showUnitLabel =
        asset.archetype == InvestmentEntryArchetype.unitManual;
    final showRateAndMaturity = asset.assetClass == AssetClass.deposito ||
        asset.assetClass == AssetClass.bond;
    return showEditAssetDialog(
      context,
      initialTicker: asset.ticker,
      initialName: asset.name,
      initialAssetClassValue: asset.assetClass.dbValue,
      assetClassOptions: AssetClass.editOptions,
      initialMarketValue: asset.inferredMarket.dbValue,
      marketOptions: AssetMarket.editOptions,
      showMarketSelector: asset.assetClass.supportsMarketSelection,
      showUnitLabelField: showUnitLabel,
      showRateAndMaturityFields: showRateAndMaturity,
      initialUnitLabel: asset.unitLabel ??
          (asset.effectiveUnitLabel.isEmpty ? null : asset.effectiveUnitLabel),
      initialInterestRateBps: asset.interestRateBps,
      initialMaturityDate: asset.maturityDate,
      onSave: ({required ticker, required name}) async {
        final res = await ref.read(investmentRepositoryProvider).updateAsset(
              assetId: asset.id,
              ticker: ticker,
              name: name,
            );
        return res.fold(
          onSuccess: (_) => null,
          onFailure: (f) => f.message,
        );
      },
      onSaveWithMetadata: ({
        required ticker,
        required name,
        assetClassValue,
        marketValue,
        unitLabel,
        interestRateBps,
        maturityDate,
        clearUnitLabel = false,
        clearInterestRateBps = false,
        clearMaturityDate = false,
      }) async {
        final nextClass = assetClassValue == null
            ? asset.assetClass
            : AssetClass.fromDb(assetClassValue);
        final pickedMarket = nextClass.supportsMarketSelection &&
                marketValue != null
            ? AssetMarket.fromDb(marketValue)
            : null;
        final normalizedTicker = pickedMarket == null
            ? ticker
            : pickedMarket.normalizeTicker(ticker);
        final res = await ref.read(investmentRepositoryProvider).updateAsset(
              assetId: asset.id,
              ticker: normalizedTicker,
              name: name,
              assetClass: assetClassValue == null ? null : nextClass,
              currency: pickedMarket?.defaultCurrency,
              clearExternalId: pickedMarket != null,
              unitLabel: unitLabel,
              interestRateBps: interestRateBps,
              maturityDate: maturityDate,
              clearUnitLabel: clearUnitLabel,
              clearInterestRateBps: clearInterestRateBps,
              clearMaturityDate: clearMaturityDate,
            );
        return res.fold(
          onSuccess: (_) => null,
          onFailure: (f) => f.message,
        );
      },
    );
  }

  Future<void> _handleDeleteAsset(
    Asset asset,
    AssetDeletionImpact impact,
  ) async {
    if (impact.isInUse) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cannot delete ${asset.ticker}: already used in ${impact.describeUsage()}.',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Asset?'),
        content: Text(
          'Remove ${asset.ticker} — ${asset.name} from your registered assets?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final res = await ref.read(investmentRepositoryProvider).deleteAsset(
          asset.id,
        );
    if (!mounted) return;
    res.fold(
      onSuccess: (_) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted ${asset.ticker}.')),
      ),
      onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message)),
      ),
    );
  }
}

class _AssetRegistryHeader extends StatelessWidget {
  const _AssetRegistryHeader({
    required this.onBack,
    required this.onAdd,
  });

  final VoidCallback onBack;
  final VoidCallback onAdd;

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
              width: 44,
              height: 44,
              child: Icon(Icons.arrow_back, size: 18, color: colors.onSurface),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Investment Catalog',
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                ),
                Text(
                  'Asset Registry',
                  style: AppTypography.headlineMd(color: colors.onSurface),
                ),
              ],
            ),
          ),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Add'),
          ),
        ],
      ),
    );
  }
}

class _AssetRegistryCard extends StatelessWidget {
  const _AssetRegistryCard({
    required this.asset,
    required this.impact,
    required this.onEdit,
    required this.onDelete,
  });

  final Asset asset;
  final AssetDeletionImpact impact;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final subtitleParts = <String>[
      asset.assetClass.displayLabel,
      if (asset.assetClass.supportsMarketSelection)
        asset.inferredMarket.displayLabel,
      asset.currency,
      if (asset.interestRateBps != null)
        '${MoneyFormatter.formatDecimal(DecimalMath.rationalToDecimal(Decimal.fromInt(asset.interestRateBps!) / DecimalMath.hundred, scale: 2), maxFractionDigits: 2)}% p.a.',
    ];
    final priceText = asset.isPrincipalBased
        ? 'Fixed Par'
        : (asset.lastPrice > Decimal.zero
            ? '${asset.currency} ${MoneyFormatter.formatDecimal(asset.lastPrice, maxFractionDigits: 4)}'
            : 'Not priced');

    return LedgerCard(
      onTap: onEdit,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 108),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: colors.surfaceSunken,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: colors.outline, width: 1),
              ),
              child: Text(
                asset.ticker,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.monoSm(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  asset.name,
                  style: AppTypography.bodyMd(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitleParts.join(' · '),
                  style: AppTypography.labelSm(color: colors.onSurfaceMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    MoneyText(
                      priceText,
                      style: AppTypography.bodySm(
                        color: colors.onSurfaceMuted,
                        tabular: true,
                      ),
                    ),
                    if (impact.isInUse)
                      const LedgerBadge(
                        label: 'In use',
                        variant: LedgerBadgeVariant.neutral,
                      ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit ${asset.ticker}',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: onEdit,
            icon: Icon(
              Icons.edit_outlined,
              size: 19,
              color: colors.onSurfaceMuted,
            ),
          ),
          IconButton(
            tooltip: impact.isInUse
                ? 'In use (${impact.describeUsage()})'
                : 'Delete ${asset.ticker}',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline,
              size: 19,
              color: impact.isInUse ? colors.onSurfaceFaint : colors.loss,
            ),
          ),
        ],
      ),
    );
  }
}
