import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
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
    final assetsAsync = ref.watch(allAssetsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Batch Price / NAV Update'),
        actions: [
          FilterChip(
            label: const Text('Manual Only'),
            selected: _manualOnly,
            onSelected: (v) => setState(() => _manualOnly = v),
          ),
          const SizedBox(width: 8),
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
                        a.priceSource == PriceSource.manual ||
                        a.isManualOverride,
                  )
                  .toList(growable: false)
              : assets;

          if (visible.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'No manual/Reksadana assets found. Toggle "Manual Only" off to override auto-synced assets.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: visible.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final asset = visible[index];
                    final ctrl = _controllers.putIfAbsent(
                      asset.id,
                      () => TextEditingController(
                        text: asset.lastPrice.toString(),
                      ),
                    );
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    asset.ticker,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${asset.name} (${asset.currency})',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: ctrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: InputDecoration(
                                  labelText: 'Price (${asset.currency})',
                                  isDense: true,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.save_outlined),
                      label: Text(
                        _saving ? 'Saving...' : 'Save Batch Prices',
                      ),
                      onPressed: _saving ? null : () => _saveAll(visible),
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
      final parsed = Decimal.tryParse(raw);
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
