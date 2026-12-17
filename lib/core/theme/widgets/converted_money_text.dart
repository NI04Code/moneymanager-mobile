import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/money_text.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/fx_converter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/ledger/presentation/providers/ui_state_providers.dart';

/// Resolves primary [baseCurrency] display text and optional secondary
/// `Actual: <native>` text when [nativeCurrency] differs from [baseCurrency].
({String primary, String? actual, bool missingRate}) resolveConvertedMoney({
  required int amountMinor,
  required String nativeCurrency,
  required String baseCurrency,
  FxRateTable? fxTable,
  Decimal? directRateToBase,
  bool showPlusSign = false,
  String? prefix,
}) {
  final from = nativeCurrency.trim().toUpperCase();
  final to = baseCurrency.trim().toUpperCase();
  final lead = prefix ?? '';

  if (to.isEmpty || from == to) {
    return (
      primary: '$lead${MoneyFormatter.formatMinorUnits(
        amountMinor,
        from,
        showPlusSign: showPlusSign,
      )}',
      actual: null,
      missingRate: false,
    );
  }

  int convertedMinor;
  bool missingRate;
  if (directRateToBase != null && directRateToBase > Decimal.zero) {
    convertedMinor = DecimalMath.convertMinorUnits(
      amountMinor: amountMinor,
      fromCurrency: from,
      toCurrency: to,
      fxRate: directRateToBase,
    );
    missingRate = false;
  } else if (fxTable != null) {
    final res = fxTable.convertMinor(
      amountMinor: amountMinor,
      fromCurrency: from,
      toCurrency: to,
    );
    convertedMinor = res.amountMinor;
    missingRate = res.missingRate;
  } else {
    convertedMinor = 0;
    missingRate = amountMinor != 0;
  }

  final primary = missingRate
      ? '$lead$to --'
      : '$lead${MoneyFormatter.formatMinorUnits(
          convertedMinor,
          to,
          showPlusSign: showPlusSign,
        )}';

  final actual = 'Actual: ${MoneyFormatter.formatMinorUnits(
    amountMinor,
    from,
    showPlusSign: showPlusSign,
  )}';

  return (
    primary: primary,
    actual: actual,
    missingRate: missingRate,
  );
}

/// Renders an amount converted to [baseCurrency], with `Actual: <native>`
/// displayed beneath whenever [nativeCurrency] differs from [baseCurrency].
class ConvertedMoneyText extends ConsumerWidget {
  const ConvertedMoneyText({
    super.key,
    required this.amountMinor,
    required this.nativeCurrency,
    required this.baseCurrency,
    this.fxTable,
    this.directRateToBase,
    this.showPlusSign = false,
    this.prefix,
    this.primaryStyle,
    this.actualStyle,
    this.crossAxisAlignment = CrossAxisAlignment.end,
    this.textAlign,
    this.shrinkToFit = false,
  });

  final int amountMinor;
  final String nativeCurrency;
  final String baseCurrency;
  final FxRateTable? fxTable;
  final Decimal? directRateToBase;
  final bool showPlusSign;
  final String? prefix;
  final TextStyle? primaryStyle;
  final TextStyle? actualStyle;
  final CrossAxisAlignment crossAxisAlignment;
  final TextAlign? textAlign;
  final bool shrinkToFit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.appColors;
    final isPrivate = ref.watch(privacyModeProvider);
    final resolved = resolveConvertedMoney(
      amountMinor: amountMinor,
      nativeCurrency: nativeCurrency,
      baseCurrency: baseCurrency,
      fxTable: fxTable,
      directRateToBase: directRateToBase,
      showPlusSign: showPlusSign,
      prefix: prefix,
    );

    final fitAlign = crossAxisAlignment == CrossAxisAlignment.end
        ? Alignment.centerRight
        : crossAxisAlignment == CrossAxisAlignment.center
            ? Alignment.center
            : Alignment.centerLeft;

    if (resolved.actual == null || isPrivate) {
      return MoneyText(
        resolved.primary,
        style: primaryStyle,
        textAlign: textAlign,
        shrinkToFit: shrinkToFit,
        fitAlignment: fitAlign,
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: crossAxisAlignment,
      children: [
        MoneyText(
          resolved.primary,
          style: primaryStyle,
          textAlign: textAlign,
          shrinkToFit: shrinkToFit,
          fitAlignment: fitAlign,
        ),
        const SizedBox(height: 1),
        MoneyText(
          resolved.actual!,
          style: actualStyle ??
              AppTypography.labelSm(
                color: colors.onSurfaceMuted,
                tabular: true,
              ),
          textAlign: textAlign,
          shrinkToFit: shrinkToFit,
          fitAlignment: fitAlign,
        ),
      ],
    );
  }
}
