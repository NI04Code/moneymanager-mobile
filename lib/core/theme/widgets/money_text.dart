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
    this.shrinkToFit = false,
    this.fitAlignment,
  });

  final String formattedValue;
  final TextStyle? style;
  final int maxLines;
  final TextOverflow overflow;
  final TextAlign? textAlign;

  /// When true, wraps the single-line value in `FittedBox(BoxFit.scaleDown)`
  /// so large figures scale smoothly instead of truncating with `...`.
  ///
  /// Requires a bounded max-width parent (e.g. stretched [Column], [Expanded],
  /// or [ConstrainedBox]).
  final bool shrinkToFit;
  final AlignmentGeometry? fitAlignment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPrivate = ref.watch(privacyModeProvider);
    final baseStyle = style ?? AppTypography.bodyMd(tabular: true);
    final effectiveStyle = baseStyle.copyWith(
      fontFeatures: AppTypography.tabularFeatures,
    );
    final content = isPrivate ? '••••••' : formattedValue;

    if (shrinkToFit) {
      final align = fitAlignment ??
          (textAlign == TextAlign.end || textAlign == TextAlign.right
              ? Alignment.centerRight
              : textAlign == TextAlign.center
                  ? Alignment.center
                  : Alignment.centerLeft);
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: align,
        child: Text(
          content,
          style: effectiveStyle,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.visible,
          textAlign: textAlign,
        ),
      );
    }

    return Text(
      content,
      style: effectiveStyle,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
    );
  }
}
