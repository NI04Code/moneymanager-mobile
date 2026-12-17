import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/config/env_config.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/repositories/market_cache_repository.dart';

/// Optional user-configured free API keys for official US & global stock quotes.
class MarketApiKeysCard extends ConsumerStatefulWidget {
  const MarketApiKeysCard({super.key});

  @override
  ConsumerState<MarketApiKeysCard> createState() => _MarketApiKeysCardState();
}

class _MarketApiKeysCardState extends ConsumerState<MarketApiKeysCard> {
  final _finnhubCtrl = TextEditingController();
  final _twelveDataCtrl = TextEditingController();
  final _eodhdCtrl = TextEditingController();
  bool _initialized = false;
  bool _saving = false;
  bool _obscure = true;

  @override
  void dispose() {
    _finnhubCtrl.dispose();
    _twelveDataCtrl.dispose();
    _eodhdCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialKeys() async {
    if (_initialized) return;
    _initialized = true;
    final keyStore = ref.read(marketApiKeyStoreProvider);
    final keys = await keyStore.readAllKeys([
      MarketApiSettingKeys.finnhubApiKey,
      MarketApiSettingKeys.twelveDataApiKey,
      MarketApiSettingKeys.eodhdApiKey,
    ]);
    if (!mounted) return;
    _finnhubCtrl.text = keys[MarketApiSettingKeys.finnhubApiKey] ?? '';
    _twelveDataCtrl.text = keys[MarketApiSettingKeys.twelveDataApiKey] ?? '';
    _eodhdCtrl.text = keys[MarketApiSettingKeys.eodhdApiKey] ?? '';
  }

  @override
  void initState() {
    super.initState();
    unawaited(_loadInitialKeys());
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final hasEnvFinnhub = EnvConfig.envValueForSetting(
      MarketApiSettingKeys.finnhubApiKey,
    ).isNotEmpty;
    final hasEnvTwelveData = EnvConfig.envValueForSetting(
      MarketApiSettingKeys.twelveDataApiKey,
    ).isNotEmpty;
    final hasEnvEodhd = EnvConfig.envValueForSetting(
      MarketApiSettingKeys.eodhdApiKey,
    ).isNotEmpty;

    return LedgerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Official Stock API Keys (Optional)',
                  style: AppTypography.bodyMd(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              IconButton(
                tooltip: _obscure ? 'Show keys' : 'Hide keys',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                  color: colors.onSurfaceMuted,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ],
          ),
          Text(
            'Bring your own free keys (stored encrypted in device Keystore / '
            'Keychain, excluded from backups). '
            'US: Finnhub (60/min) → Twelve Data (800/day) → EODHD → Yahoo. '
            'IDX (.JK): EODHD (20/day) → Yahoo.',
            style: AppTypography.bodySm(color: colors.onSurfaceMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          _ApiKeyField(
            controller: _finnhubCtrl,
            label: 'Finnhub API Key',
            hint: hasEnvFinnhub
                ? 'Dev override active (leave blank to use build key)'
                : 'Paste your free key (60 req/min, US stocks)',
            obscure: _obscure,
          ),
          const SizedBox(height: AppSpacing.sm),
          _ApiKeyField(
            controller: _twelveDataCtrl,
            label: 'Twelve Data API Key',
            hint: hasEnvTwelveData
                ? 'Dev override active (leave blank to use build key)'
                : 'Paste your free key (800 req/day, US/Global)',
            obscure: _obscure,
          ),
          const SizedBox(height: AppSpacing.sm),
          _ApiKeyField(
            controller: _eodhdCtrl,
            label: 'EODHD API Key',
            hint: hasEnvEodhd
                ? 'Dev override active (leave blank to use build key)'
                : 'Paste your free key (20 req/day, EOD incl. IDX .JK)',
            obscure: _obscure,
          ),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: _saving ? null : _saveKeys,
              child: Text(_saving ? 'Saving...' : 'Save & Sync'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveKeys() async {
    setState(() => _saving = true);
    try {
      final keyStore = ref.read(marketApiKeyStoreProvider);
      await keyStore.writeAllKeys({
        MarketApiSettingKeys.finnhubApiKey: _finnhubCtrl.text,
        MarketApiSettingKeys.twelveDataApiKey: _twelveDataCtrl.text,
        MarketApiSettingKeys.eodhdApiKey: _eodhdCtrl.text,
      });
      unawaited(ref.read(priceSyncServiceProvider).syncIfStale(force: true));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('API keys encrypted on device. Refreshing quotes...'),
        ),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

class _ApiKeyField extends StatelessWidget {
  const _ApiKeyField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.obscure,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        return TextField(
          controller: controller,
          obscureText: obscure,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            isDense: true,
            suffixIcon: value.text.trim().isEmpty
                ? null
                : IconButton(
                    tooltip: 'Clear key',
                    icon: const Icon(Icons.close, size: 16),
                    onPressed: controller.clear,
                  ),
          ),
        );
      },
    );
  }
}
