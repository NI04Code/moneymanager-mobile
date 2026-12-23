import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/repositories/auto_capture_repository.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/utils/transaction_alert_parser.dart';
import 'package:moneymanager_mobile/features/auto_capture/presentation/widgets/capture_background_access_dialog.dart';
import 'package:moneymanager_mobile/features/auto_capture/presentation/widgets/capture_review_dialog.dart';
import 'package:moneymanager_mobile/features/auto_capture/presentation/widgets/capture_rules_tab.dart';
import 'package:moneymanager_mobile/features/auto_capture/presentation/widgets/capture_status_card.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';

class CaptureInboxScreen extends ConsumerStatefulWidget {
  const CaptureInboxScreen({super.key});

  static const String routeName = '/auto-capture-inbox';
  static bool isCurrentlyOpen = false;

  @override
  ConsumerState<CaptureInboxScreen> createState() => _CaptureInboxScreenState();
}

class _CaptureInboxScreenState extends ConsumerState<CaptureInboxScreen>
    with WidgetsBindingObserver {
  CaptureListenerDiagnostics _diagnostics = const CaptureListenerDiagnostics();
  bool _checkingPermission = true;
  bool _scanningNow = false;
  bool _promptedBackgroundThisVisit = false;

  @override
  void initState() {
    super.initState();
    CaptureInboxScreen.isCurrentlyOpen = true;
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshNativeStatus(triggerDrain: true));
  }

  @override
  void dispose() {
    CaptureInboxScreen.isCurrentlyOpen = false;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshNativeStatus(triggerDrain: true));
    }
  }

  Future<void> _refreshNativeStatus({bool triggerDrain = false}) async {
    final bridge = ref.read(alertCaptureBridgeProvider);
    if (bridge == null || !bridge.supportsBackgroundListener) {
      if (mounted) {
        setState(() {
          _diagnostics = const CaptureListenerDiagnostics();
          _checkingPermission = false;
        });
      }
      return;
    }

    var diag = await bridge.getListenerDiagnostics();
    if (diag.permissionEnabled && diag.readerEnabled && !diag.serviceBound) {
      // Allow requestRebind() triggered on launch/resume a moment to bind.
      await bridge.reconnectAndScanNotifications();
      await Future<void>.delayed(const Duration(milliseconds: 450));
      diag = await bridge.getListenerDiagnostics();
    }

    if (triggerDrain && diag.readerEnabled) {
      await _drainIntoInbox(showFeedback: false);
      diag = await bridge.getListenerDiagnostics();
    }

    if (!mounted) return;
    setState(() {
      _diagnostics = diag;
      _checkingPermission = false;
    });

    if (diag.permissionEnabled &&
        diag.readerEnabled &&
        !diag.serviceBound &&
        !_promptedBackgroundThisVisit) {
      _promptedBackgroundThisVisit = true;
      final dismissed = (await ref.read(marketCacheRepositoryProvider).getSetting(
        AutoCaptureSettingsKeys.backgroundPromptDismissed,
        defaultValue: 'false',
      ))
          .valueOrNull;
      if (dismissed != 'true' && mounted) {
        unawaited(_promptBackgroundAccess(diag));
      }
    }
  }

  Future<void> _promptBackgroundAccess(CaptureListenerDiagnostics diag) async {
    final bridge = ref.read(alertCaptureBridgeProvider);
    if (bridge == null || !mounted) return;
    final action = await showCaptureBackgroundAccessDialog(
      context,
      serviceBound: diag.serviceBound,
      ignoringBatteryOptimizations: diag.ignoringBatteryOptimizations,
    );
    if (!mounted || action == null) return;
    switch (action) {
      case BackgroundAccessDialogAction.openAutostart:
        final oemOpened = await bridge.openAutostartSettings();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                oemOpened
                    ? 'Enable Autostart for Movest, then return to the app.'
                    : 'Open Battery / Autostart in App Info and allow background activity.',
              ),
            ),
          );
        }
      case BackgroundAccessDialogAction.openBattery:
        await bridge.openBatterySettings();
      case BackgroundAccessDialogAction.dontAskAgain:
        await ref.read(marketCacheRepositoryProvider).setSetting(
              AutoCaptureSettingsKeys.backgroundPromptDismissed,
              'true',
            );
      case BackgroundAccessDialogAction.later:
        break;
    }
  }

  Future<void> _toggleReaderEnabled(bool enabled) async {
    await ref.read(marketCacheRepositoryProvider).setSetting(
          AutoCaptureSettingsKeys.readerEnabled,
          enabled ? 'true' : 'false',
        );
    final bridge = ref.read(alertCaptureBridgeProvider);
    if (bridge == null) return;
    var diag = await bridge.setReaderEnabled(enabled);
    if (enabled && diag.permissionEnabled && !diag.serviceBound) {
      await Future<void>.delayed(const Duration(milliseconds: 450));
      diag = await bridge.reconnectAndScanNotifications();
    }
    if (enabled) {
      await _drainIntoInbox(showFeedback: false);
      diag = await bridge.getListenerDiagnostics();
    }
    if (mounted) {
      setState(() => _diagnostics = diag);
    }
  }

  Future<void> _reconnectAndScan() async {
    final bridge = ref.read(alertCaptureBridgeProvider);
    if (bridge == null || _scanningNow) return;
    setState(() => _scanningNow = true);
    try {
      var diag = await bridge.reconnectAndScanNotifications();
      if (diag.permissionEnabled && !diag.serviceBound) {
        await Future<void>.delayed(const Duration(milliseconds: 450));
        diag = await bridge.reconnectAndScanNotifications();
      }
      final summary = await _drainIntoInbox(showFeedback: true);
      diag = await bridge.getListenerDiagnostics();
      if (!mounted) return;
      setState(() {
        _diagnostics = diag;
        _checkingPermission = false;
      });
      if (summary == null) {
        final msg = !diag.permissionEnabled
            ? 'Notification Access is not enabled yet.'
            : (!diag.serviceBound
                ? 'Listener still disconnected by OS. Toggle Movest off & on in Notification Settings.'
                : 'Listener connected. No new transaction notifications found in status bar.');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    } finally {
      if (mounted) setState(() => _scanningNow = false);
    }
  }

  Future<String?> _drainIntoInbox({required bool showFeedback}) async {
    final bridge = ref.read(alertCaptureBridgeProvider);
    final processor = ref.read(processCapturedAlertUseCaseProvider);
    if (bridge == null || processor == null) return null;

    final events = await bridge.drainPendingNotifications();
    if (events.isEmpty) return null;

    final cacheRepo = ref.read(marketCacheRepositoryProvider);
    final autoPostRaw = (await cacheRepo.getSetting(
      AutoCaptureSettingsKeys.autoPostEnabled,
      defaultValue: 'true',
    ))
        .valueOrNull;
    final autoPostMatched = autoPostRaw != 'false';
    final baseCurrency = ref.read(baseCurrencyProvider).valueOrNull ?? 'IDR';

    final summary = await processor.executeBatch(
      events,
      autoPostMatched: autoPostMatched,
      defaultCurrency: baseCurrency,
    );
    if (!mounted) return null;

    if (kDebugMode) {
      if (summary.decisionSummary != null) {
        debugPrint('Auto-capture decision: ${summary.decisionSummary}');
      }
      if (summary.firstError != null) {
        debugPrint('Auto-capture error: ${summary.firstError}');
      }
    }
    if (summary.hasCaptured) {
      await ref
          .read(recurringNotificationServiceProvider)
          .showAutoCaptureAlert(
            pendingCount: summary.inboxAdded,
            autoPostedCount: summary.autoPosted,
            summaryBody: summary.buildNotificationBody(),
          );
    }

    if (!showFeedback || !mounted) return null;
    final msg = summary.firstError != null
        ? 'Capture error: ${summary.firstError}'
        : 'Scanned ${summary.totalScanned} alert(s): ${summary.inboxAdded} added to Inbox, ${summary.autoPosted} auto-posted, ${summary.skippedOrDup} skipped/duplicate.';
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    return msg;
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final rawText = data?.text?.trim() ?? '';
    if (rawText.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Clipboard has no alert text.')),
        );
      }
      return;
    }
    final processor = ref.read(processCapturedAlertUseCaseProvider);
    if (processor == null) return;
    final baseCurrency = ref.read(baseCurrencyProvider).valueOrNull ?? 'IDR';
    final raw = RawIncomingAlert(
      sourceType: CaptureSourceType.paste,
      rawText: rawText,
      receivedAt: DateTime.now().toUtc(),
    );
    final res = await processor.execute(
      raw,
      autoPostMatched: false,
      defaultCurrency: baseCurrency,
    );
    if (!mounted) return;
    switch (res) {
      case Err(:final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(failure.message)),
        );
      case Success(:final value):
        if (value == null) {
          final parsed = TransactionAlertParser.parse(
            raw,
            defaultCurrency: baseCurrency,
          );
          final msg = parsed == null
              ? 'Could not detect a transaction amount in clipboard text.'
              : 'This alert was already captured in the last 3 minutes.';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg)),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Alert added to Pending Inbox.')),
          );
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bridge = ref.watch(alertCaptureBridgeProvider);
    final supportsAndroidListener = bridge?.supportsBackgroundListener ?? false;
    final readerEnabled =
        ref.watch(autoCaptureReaderEnabledProvider).valueOrNull ??
            _diagnostics.readerEnabled;
    final autoPostEnabled =
        ref.watch(autoCaptureAutoPostEnabledProvider).valueOrNull ?? true;
    final pendingAsync = ref.watch(pendingCapturesProvider);
    final accounts = ref
            .watch(accountsWithBalancesProvider)
            .valueOrNull
            ?.map((e) => e.account)
            .toList(growable: false) ??
        const <Account>[];
    final categories =
        ref.watch(allCategoriesProvider).valueOrNull ?? const <Category>[];

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Auto-Capture & Rules'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Pending Inbox'),
              Tab(text: 'Rules'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ListView(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.pageMargin,
                AppSpacing.md,
                AppSpacing.pageMargin,
                AppSpacing.xl + AppSpacing.screenBottomInset(context),
              ),
              children: [
                CaptureStatusCard(
                  supportsAndroidListener: supportsAndroidListener,
                  checkingPermission: _checkingPermission,
                  scanningNow: _scanningNow,
                  diagnostics: _diagnostics,
                  readerEnabled: readerEnabled,
                  autoPostEnabled: autoPostEnabled,
                  onOpenSettings: () =>
                      bridge?.openNotificationAccessSettings(),
                  onReconnect: _reconnectAndScan,
                  onPasteAlert: _pasteFromClipboard,
                  onToggleReader: _toggleReaderEnabled,
                  onToggleAutoPost: (v) => ref
                      .read(marketCacheRepositoryProvider)
                      .setSetting(
                        AutoCaptureSettingsKeys.autoPostEnabled,
                        v ? 'true' : 'false',
                      ),
                ),
                const SizedBox(height: AppSpacing.md),
                pendingAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (e, _) => LedgerCard(
                    child: Text(
                      'Failed to load captures: $e',
                      style: AppTypography.bodySm(color: colors.loss),
                    ),
                  ),
                  data: (items) {
                    if (items.isEmpty) {
                      return LedgerCard(
                        variant: LedgerCardVariant.sunken,
                        child: Text(
                          'No pending alerts to review.',
                          style:
                              AppTypography.bodySm(color: colors.onSurfaceMuted),
                        ),
                      );
                    }
                    return Column(
                      children: [
                        for (final item in items) ...[
                          LedgerCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.merchant.isNotEmpty
                                            ? item.merchant
                                            : (item.appTitle ?? 'Alert'),
                                        style: AppTypography.titleMd(
                                          color: colors.onSurface,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    LedgerBadge(
                                      label: item.detectedTxType.label,
                                      variant: item.detectedTxType ==
                                              CapturedTxType.topUp
                                          ? LedgerBadgeVariant.warning
                                          : LedgerBadgeVariant.neutral,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  MoneyFormatter.formatMinorUnits(
                                    item.amountMinor,
                                    item.currency,
                                  ),
                                  style: AppTypography.titleMd(
                                    color: colors.onSurface,
                                    tabular: true,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  item.rawText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.bodySm(
                                    color: colors.onSurfaceMuted,
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton(
                                      onPressed: () => ref
                                          .read(autoCaptureRepositoryProvider)
                                          ?.markCaptureIgnored(item.id),
                                      child: const Text('Ignore'),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    FilledButton(
                                      onPressed: accounts.isEmpty
                                          ? null
                                          : () => showCaptureReviewDialog(
                                                context,
                                                ref,
                                                capture: item,
                                                accounts: accounts,
                                                categories: categories,
                                              ),
                                      child: const Text('Review & Post'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
            const CaptureRulesTab(),
          ],
        ),
      ),
    );
  }
}
