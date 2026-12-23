import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/security/app_lock_service.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_segmented_control.dart';
import 'package:moneymanager_mobile/core/utils/currency_input_formatter.dart';
import 'package:moneymanager_mobile/core/utils/currency_spec.dart';
import 'package:moneymanager_mobile/features/auto_capture/presentation/screens/capture_inbox_screen.dart';
import 'package:moneymanager_mobile/features/backup/presentation/widgets/backup_dialogs.dart';
import 'package:moneymanager_mobile/features/backup/presentation/widgets/google_drive_backup_card.dart';
import 'package:moneymanager_mobile/features/investments/presentation/screens/asset_registry_screen.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';
import 'package:moneymanager_mobile/features/market_sync/domain/entities/fx_rate.dart';
import 'package:moneymanager_mobile/features/market_sync/presentation/widgets/market_api_keys_card.dart';
import 'package:moneymanager_mobile/features/recurring/presentation/screens/recurring_workflows_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _fxCtrl = TextEditingController(text: '16000');

  @override
  void dispose() {
    _fxCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final baseCurrency = ref.watch(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final themePref = ref.watch(themeModeSettingProvider).valueOrNull ?? 'system';
    final hideDefault =
        ref.watch(hideBalancesDefaultProvider).valueOrNull ?? false;
    final appLockEnabled =
        ref.watch(appLockEnabledProvider).valueOrNull ?? false;
    final lastBackup = ref.watch(lastBackupAtProvider).valueOrNull ?? '';

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _SettingsHeader(onBack: () => Navigator.of(context).pop()),
            Expanded(
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.pageMargin,
                  AppSpacing.lg,
                  AppSpacing.pageMargin,
                  AppSpacing.xl + AppSpacing.screenBottomInset(context),
                ),
                children: [
                  Text(
                    'Base Currency & FX',
                    style: AppTypography.labelLg(color: colors.onSurfaceMuted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  LedgerCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Display Base Currency',
                          style: AppTypography.bodyMd(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Builder(
                          builder: (_) {
                            final options = [
                              ...CurrencySpec.commonDisplayCurrencies,
                              if (!CurrencySpec.commonDisplayCurrencies
                                  .contains(baseCurrency))
                                baseCurrency,
                            ];
                            return DropdownButtonFormField<String>(
                              initialValue: baseCurrency,
                              isExpanded: true,
                              decoration: const InputDecoration(isDense: true),
                              items: options
                                  .map(
                                    (c) => DropdownMenuItem<String>(
                                      value: c,
                                      child: Text(
                                        '$c (${CurrencySpec.of(c).symbol})',
                                      ),
                                    ),
                                  )
                                  .toList(growable: false),
                              onChanged: (next) {
                                if (next != null) {
                                  setBaseCurrencyAndSync(ref, next);
                                }
                              },
                            );
                          },
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Reference FX Override (1 USD → $baseCurrency)',
                          style: AppTypography.bodySm(
                            color: colors.onSurfaceMuted,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _fxCtrl,
                                inputFormatters: const <TextInputFormatter>[
                                  PlainDecimalInputFormatter(),
                                ],
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Manual Rate',
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            FilledButton(
                              onPressed: () => _saveManualFx(baseCurrency),
                              child: const Text('Save'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Text(
                    'Appearance & Privacy',
                    style: AppTypography.labelLg(color: colors.onSurfaceMuted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  LedgerCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Theme',
                          style: AppTypography.bodyMd(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        LedgerSegmentedControl<String>(
                          options: const [
                            LedgerSegmentOption(
                              value: 'system',
                              label: 'System',
                            ),
                            LedgerSegmentOption(value: 'light', label: 'Light'),
                            LedgerSegmentOption(value: 'dark', label: 'Dark'),
                          ],
                          selected: {'system', 'light', 'dark'}.contains(themePref)
                              ? themePref
                              : 'system',
                          onChanged: (next) => ref
                              .read(marketCacheRepositoryProvider)
                              .setSetting('theme_mode', next),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Hide Balances by Default',
                            style: AppTypography.bodyMd(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            'Mask figures on app launch',
                            style: AppTypography.bodySm(
                              color: colors.onSurfaceMuted,
                            ),
                          ),
                          value: hideDefault,
                          onChanged: (val) => ref
                              .read(marketCacheRepositoryProvider)
                              .setSetting(
                                'hide_balances_default',
                                val ? 'true' : 'false',
                              ),
                        ),
                        Divider(height: 1, thickness: 1, color: colors.outline),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            'Biometric / Device App Lock',
                            style: AppTypography.bodyMd(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            'Require biometrics or passcode on launch & resume',
                            style: AppTypography.bodySm(
                              color: colors.onSurfaceMuted,
                            ),
                          ),
                          value: appLockEnabled,
                          onChanged: (val) => _toggleAppLock(val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Text(
                    'Automation',
                    style: AppTypography.labelLg(color: colors.onSurfaceMuted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  LedgerCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            Icons.event_repeat_outlined,
                            color: colors.primary,
                          ),
                          title: const Text('Schedule Recurring Records'),
                          subtitle: const Text(
                            'Scheduled entries & multi-step batches',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const RecurringWorkflowsScreen(),
                            ),
                          ),
                        ),
                        Divider(height: 1, thickness: 1, color: colors.outline),
                        ListTile(
                          leading: Icon(
                            Icons.inbox_outlined,
                            color: colors.primary,
                          ),
                          title: const Text('Auto-Capture & Rules'),
                          subtitle: const Text(
                            'Notifications, 1-tap Paste, & account/category rules',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const CaptureInboxScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Text(
                    'Investments & Assets',
                    style: AppTypography.labelLg(color: colors.onSurfaceMuted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  LedgerCard(
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: Icon(
                        Icons.inventory_2_outlined,
                        color: colors.primary,
                      ),
                      title: const Text('Asset Registry'),
                      subtitle: const Text(
                        'Register, edit, or delete tracked assets',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AssetRegistryScreen(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.section),
                  Text(
                    'Market Data APIs',
                    style: AppTypography.labelLg(color: colors.onSurfaceMuted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const MarketApiKeysCard(),
                  const SizedBox(height: AppSpacing.section),
                  Text(
                    'Backup & Export',
                    style: AppTypography.labelLg(color: colors.onSurfaceMuted),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const GoogleDriveBackupCard(),
                  const SizedBox(height: AppSpacing.sm),
                  LedgerCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            Icons.lock_outline,
                            color: colors.primary,
                          ),
                          title: const Text('Encrypted Local Backup (.db)'),
                          subtitle: Text(
                            lastBackup.isEmpty
                                ? 'No snapshot recorded yet'
                                : 'Last snapshot: $lastBackup',
                          ),
                          trailing: const Text('Back Up'),
                          onTap: () => showEncryptedExportDialog(context, ref),
                        ),
                        Divider(height: 1, thickness: 1, color: colors.outline),
                        ListTile(
                          leading: Icon(Icons.restore, color: colors.primary),
                          title: const Text('Restore from Snapshot'),
                          trailing: const Text('Restore'),
                          onTap: () => showEncryptedImportDialog(context, ref),
                        ),
                        Divider(height: 1, thickness: 1, color: colors.outline),
                        ListTile(
                          leading: Icon(
                            Icons.table_view_outlined,
                            color: colors.primary,
                          ),
                          title: const Text('Export Ledger Data (CSV)'),
                          trailing: const Text('CSV'),
                          onTap: () => exportLedgerCsvAction(context, ref),
                        ),
                        Divider(height: 1, thickness: 1, color: colors.outline),
                        ListTile(
                          leading: Icon(
                            Icons.data_object_outlined,
                            color: colors.primary,
                          ),
                          title: const Text('Export Ledger Data (JSON)'),
                          trailing: const Text('JSON'),
                          onTap: () => exportLedgerJsonAction(context, ref),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveManualFx(String baseCurrency) async {
    final parsed = Decimal.tryParse(_fxCtrl.text.trim());
    if (parsed == null || parsed <= Decimal.zero) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid positive FX rate.')),
      );
      return;
    }
    final res = await ref.read(marketCacheRepositoryProvider).saveFxRates(
          baseCurrency: 'USD',
          rates: {baseCurrency: parsed},
          source: FxRateSource.manual,
        );
    if (!mounted) return;
    res.fold(
      onSuccess: (_) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved 1 USD = $parsed $baseCurrency')),
      ),
      onFailure: (f) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message)),
      ),
    );
  }

  Future<void> _toggleAppLock(bool enable) async {
    final service = ref.read(appLockServiceProvider);
    if (service == null) return;

    final supported = await service.isDeviceSupported();
    if (!mounted) return;
    if (!supported) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Set up a screen lock, fingerprint, or Face ID in device settings first.',
          ),
        ),
      );
      return;
    }

    final ok = await service.authenticate(
      reason: enable
          ? 'Verify identity to enable Movest App Lock'
          : 'Verify identity to disable Movest App Lock',
    );
    if (!mounted || !ok) return;

    await ref.read(marketCacheRepositoryProvider).setSetting(
          AppLockSettingsKeys.appLockEnabled,
          enable ? 'true' : 'false',
        );
  }
}

class _SettingsHeader extends StatelessWidget {
  const _SettingsHeader({required this.onBack});

  final VoidCallback onBack;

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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Preferences & Data',
                style: AppTypography.labelSm(color: colors.onSurfaceMuted),
              ),
              Text(
                'Settings',
                style: AppTypography.headlineMd(color: colors.onSurface),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
