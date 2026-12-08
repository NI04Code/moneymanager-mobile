import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';

/// Monetary display text that respects global [privacyModeProvider] masking
/// (`••••••`) and enforces strict `tabularFigures`.
class MoneyText extends ConsumerWidget {
  const MoneyText(
    this.formattedValue, {
    super.key,
    this.style,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
    this.textAlign,
  });

  final String formattedValue;
  final TextStyle? style;
  final int maxLines;
  final TextOverflow overflow;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPrivate = ref.watch(privacyModeProvider);
    final baseStyle = style ?? AppTypography.bodyMd(tabular: true);
    final effectiveStyle = baseStyle.copyWith(
      fontFeatures: AppTypography.tabularFeatures,
    );

    return Text(
      isPrivate ? '••••••' : formattedValue,
      style: effectiveStyle,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
    );
  }
}
