import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/features/investments/domain/entities/asset.dart';
import 'package:moneymanager_mobile/features/investments/presentation/screens/asset_registry_screen.dart';

const _manageAssetsSentinel = '__manage_assets__';

/// Searchable asset selector matching Minimalist Ledger form field styling.
class AssetPickerField extends StatelessWidget {
  const AssetPickerField({
    super.key,
    required this.assets,
    required this.selectedValue,
    required this.newAssetSentinel,
    required this.allowNewAsset,
    required this.onSelected,
    this.label = 'Asset',
  });

  final List<Asset> assets;
  final String? selectedValue;
  final String newAssetSentinel;
  final bool allowNewAsset;
  final ValueChanged<String> onSelected;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isNew = allowNewAsset && selectedValue == newAssetSentinel;
    final selectedAsset = isNew
        ? null
        : assets.cast<Asset?>().firstWhere(
              (a) => a?.id == selectedValue,
              orElse: () => null,
            );
    final enabled = assets.isNotEmpty || allowNewAsset;

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.regular),
      onTap: !enabled
          ? null
          : () async {
              final picked = await showModalBottomSheet<String>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => _AssetPickerSheet(
                  assets: assets,
                  selectedValue: selectedValue,
                  newAssetSentinel: newAssetSentinel,
                  allowNewAsset: allowNewAsset,
                ),
              );
              if (picked == _manageAssetsSentinel) {
                if (context.mounted) {
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AssetRegistryScreen(),
                    ),
                  );
                }
                return;
              }
              if (picked != null) {
                onSelected(picked);
              }
            },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: Icon(
            Icons.unfold_more,
            size: 18,
            color: colors.onSurfaceMuted,
          ),
        ),
        child: isNew
            ? Row(
                children: [
                  Icon(
                    Icons.add_circle_outline,
                    size: 16,
                    color: colors.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      '+ New Asset (enter code & name)',
                      style: AppTypography.bodyMd(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              )
            : selectedAsset != null
                ? Row(
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: selectedAsset.ticker,
                                style: AppTypography.monoSm(
                                  color: colors.onSurface,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              TextSpan(
                                text: ' — ${selectedAsset.name}',
                                style: AppTypography.bodyMd(
                                  color: colors.onSurface,
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      LedgerBadge(
                        label: selectedAsset.assetClass.displayLabel,
                        variant: LedgerBadgeVariant.neutral,
                      ),
                    ],
                  )
                : Text(
                    'Select asset',
                    style: AppTypography.bodyMd(color: colors.onSurfaceMuted),
                  ),
      ),
    );
  }
}

class _AssetPickerSheet extends StatefulWidget {
  const _AssetPickerSheet({
    required this.assets,
    required this.selectedValue,
    required this.newAssetSentinel,
    required this.allowNewAsset,
  });

  final List<Asset> assets;
  final String? selectedValue;
  final String newAssetSentinel;
  final bool allowNewAsset;

  @override
  State<_AssetPickerSheet> createState() => _AssetPickerSheetState();
}

class _AssetPickerSheetState extends State<_AssetPickerSheet> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final tokens = _searchCtrl.text
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList(growable: false);
    final isSearching = tokens.isNotEmpty;

    final filtered = !isSearching
        ? widget.assets
        : widget.assets.where((a) {
            final haystack =
                '${a.ticker} ${a.name} ${a.assetClass.displayLabel} ${a.currency}'
                    .toLowerCase();
            return tokens.every(haystack.contains);
          }).toList(growable: false);

    final showNewOption = widget.allowNewAsset &&
        (!isSearching ||
            tokens.every(
              '+ new asset enter code & name create ticker'.contains,
            ));

    final safePadding = MediaQuery.paddingOf(context);
    final navBottomInset = AppSpacing.sheetNavInset(context);

    return Padding(
      padding: EdgeInsets.only(
        left: safePadding.left,
        right: safePadding.right,
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Asset',
                          style: AppTypography.headlineMd(
                            color: colors.onSurface,
                          ),
                        ),
                        Text(
                          'Search by code, name, or asset type',
                          style: AppTypography.bodySm(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () =>
                        Navigator.pop(context, _manageAssetsSentinel),
                    icon: const Icon(Icons.inventory_2_outlined, size: 16),
                    label: const Text('Manage'),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 20),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.pageMargin,
              ),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search (e.g. BBCA, Antam, Deposito)',
                  prefixIcon: Icon(
                    Icons.search,
                    size: 18,
                    color: colors.onSurfaceMuted,
                  ),
                  suffixIcon: isSearching
                      ? IconButton(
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
            const SizedBox(height: AppSpacing.md),
            Flexible(
              child: filtered.isEmpty && !showNewOption
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        AppSpacing.lg,
                        AppSpacing.pageMargin,
                        AppSpacing.xl,
                      ),
                      child: LedgerCard(
                        variant: LedgerCardVariant.sunken,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Text(
                          'No matching assets found.',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySm(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                      ),
                    )
                  : ListView(
                      shrinkWrap: true,
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.pageMargin,
                        0,
                        AppSpacing.pageMargin,
                        AppSpacing.xl + navBottomInset,
                      ),
                      children: [
                        if (showNewOption) ...[
                          _PickerOptionCard(
                            selected:
                                widget.selectedValue == widget.newAssetSentinel,
                            onTap: () =>
                                Navigator.pop(context, widget.newAssetSentinel),
                            leading: Icon(
                              Icons.add_circle_outline,
                              size: 20,
                              color: colors.primary,
                            ),
                            title: '+ New Asset (enter code & name)',
                            subtitle:
                                'Stock, Gold, Deposito, Mutual Fund, or Other',
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                        for (final asset in filtered) ...[
                          _PickerOptionCard(
                            selected: asset.id == widget.selectedValue,
                            onTap: () => Navigator.pop(context, asset.id),
                            leading: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 108),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surfaceSunken,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.sm),
                                  border: Border.all(
                                    color: colors.outline,
                                    width: 1,
                                  ),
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
                            title: asset.name,
                            subtitle:
                                '${asset.assetClass.displayLabel} · ${asset.currency}',
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerOptionCard extends StatelessWidget {
  const _PickerOptionCard({
    required this.selected,
    required this.onTap,
    required this.leading,
    required this.title,
    required this.subtitle,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget leading;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: selected ? colors.surfaceSunken : colors.surfaceElevated,
      borderRadius: BorderRadius.circular(AppRadius.regular),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.regular),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.regular),
            border: Border.all(
              color: selected ? colors.primary : colors.outline,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              leading,
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.bodyMd(
                        color: colors.onSurface,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      subtitle,
                      style: AppTypography.labelSm(
                        color: colors.onSurfaceMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (selected)
                Icon(Icons.check, size: 18, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
