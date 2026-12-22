import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';

/// Wraps the app navigation tree and obscures balances behind a biometric /
/// device-passcode lock overlay whenever `app_lock_enabled` is turned on.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  bool _initializedFromSetting = false;
  bool _locked = false;
  bool _pendingAuthOnResume = false;
  bool _isAuthenticating = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final enabled = ref.read(appLockEnabledProvider).valueOrNull ?? false;
    if (!enabled) return;

    if (state == AppLifecycleState.paused && !_isAuthenticating) {
      if (mounted) {
        setState(() {
          _locked = true;
          _pendingAuthOnResume = true;
          _statusMessage = null;
        });
      }
    } else if (state == AppLifecycleState.resumed &&
        _locked &&
        _pendingAuthOnResume &&
        !_isAuthenticating) {
      _pendingAuthOnResume = false;
      unawaited(_attemptUnlock());
    }
  }

  Future<void> _attemptUnlock() async {
    final service = ref.read(appLockServiceProvider);
    if (service == null || _isAuthenticating || !_locked) return;

    setState(() {
      _isAuthenticating = true;
      _statusMessage = null;
    });

    final ok = await service.authenticate(
      reason: 'Unlock Movest to access your ledger',
    );
    if (!mounted) return;

    setState(() {
      _isAuthenticating = false;
      if (ok) {
        _locked = false;
        _pendingAuthOnResume = false;
      } else {
        _statusMessage = 'Authentication required to unlock Movest.';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final lockAsync = ref.watch(appLockEnabledProvider);
    if (!_initializedFromSetting && lockAsync.hasValue) {
      _initializedFromSetting = true;
      final initialEnabled = lockAsync.valueOrNull ?? false;
      if (initialEnabled) {
        _locked = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_attemptUnlock());
        });
      }
    }

    final enabled = lockAsync.valueOrNull ?? false;
    final showLockOverlay = enabled && _locked;

    return Stack(
      children: [
        widget.child,
        if (showLockOverlay) _buildLockOverlay(context),
      ],
    );
  }

  Widget _buildLockOverlay(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: colors.surface,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.lock_outline,
                      size: 30,
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Movest Locked',
                    style: AppTypography.headlineMd(color: colors.onSurface),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Verify with biometrics or your device passcode to view your finances.',
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySm(color: colors.onSurfaceMuted),
                  ),
                  if (_statusMessage != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      _statusMessage!,
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySm(color: colors.loss),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _isAuthenticating ? null : _attemptUnlock,
                      icon: const Icon(Icons.fingerprint, size: 20),
                      label: Text(
                        _isAuthenticating ? 'Verifying...' : 'Unlock Movest',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
