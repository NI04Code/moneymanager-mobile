import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/di/domain_providers.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_badge.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/features/recurring/domain/repositories/trusted_clock_service.dart';

class TrustedClockBannerConsumer extends ConsumerWidget {
  const TrustedClockBannerConsumer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warning = ref.watch(clockTamperWarningProvider);
    if (warning == null || warning.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: ClockTamperBanner(
        reason: warning,
        onRecheck: () async {
          final check = await ref.read(trustedClockServiceProvider).verifyNow();
          if (check is TrustedClockTampered) {
            ref.read(clockTamperWarningProvider.notifier).state = check.reason;
          } else if (check is TrustedClockOk) {
            ref.read(clockTamperWarningProvider.notifier).state = null;
            await ref.read(recurringRepositoryProvider).runDueAutoPostWorkflows(
                  asOfLocal: check.trustedNowUtc.toLocal(),
                );
          }
        },
      ),
    );
  }
}

class ClockTamperBanner extends StatelessWidget {
  const ClockTamperBanner({
    super.key,
    required this.reason,
    this.onRecheck,
  });

  final String reason;
  final VoidCallback? onRecheck;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return LedgerCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const LedgerBadge(
            label: 'Clock Alert',
            variant: LedgerBadgeVariant.warning,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Recurring auto-post paused',
                  style: AppTypography.bodyMd(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  reason,
                  style: AppTypography.bodySm(
                    color: colors.onSurfaceMuted,
                  ),
                ),
              ],
            ),
          ),
          if (onRecheck != null) ...[
            const SizedBox(width: AppSpacing.xs),
            TextButton(
              onPressed: onRecheck,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              ),
              child: const Text('Re-check'),
            ),
          ],
        ],
      ),
    );
  }
}
