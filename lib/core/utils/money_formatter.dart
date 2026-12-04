import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/utils/currency_spec.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';

/// Precision money & unit formatting helpers with zero `double` conversion.
abstract final class MoneyFormatter {
  /// Formats minor units (e.g., `150000` IDR -> `Rp 150,000`, `-1250` USD -> `-$12.50`).
  static String formatMinorUnits(
    int minorUnits,
    String currencyCode, {
    bool showSymbol = true,
    bool showPlusSign = false,
  }) {
    final spec = CurrencySpec.of(currencyCode);
    final decimalValue = DecimalMath.minorUnitsToDecimal(minorUnits, spec.code);
    final formattedNumber = formatDecimal(
      decimalValue,
      minFractionDigits: spec.minorDigits,
      maxFractionDigits: spec.minorDigits,
      showPlusSign: showPlusSign,
    );

    if (!showSymbol) return formattedNumber;

    if (formattedNumber.startsWith('-')) {
      return '-${spec.symbol}${spec.code == 'IDR' ? ' ' : ''}${formattedNumber.substring(1)}';
    }
    if (formattedNumber.startsWith('+')) {
      return '+${spec.symbol}${spec.code == 'IDR' ? ' ' : ''}${formattedNumber.substring(1)}';
    }
    return '${spec.symbol}${spec.code == 'IDR' ? ' ' : ''}$formattedNumber';
  }

  /// Formats a [Decimal] string cleanly with thousand separators and bounded
  /// fractional digits without converting to `double`.
  static String formatDecimal(
    Decimal value, {
    int minFractionDigits = 0,
    int maxFractionDigits = 8,
    bool showPlusSign = false,
  }) {
    final isNegative = value < Decimal.zero;
    final absStr = value.abs().toString();
    final parts = absStr.split('.');
    final intPart = parts[0];
    var fracPart = parts.length > 1 ? parts[1] : '';

    if (fracPart.length > maxFractionDigits) {
      fracPart = fracPart.substring(0, maxFractionDigits);
    }
    if (minFractionDigits == 0) {
      fracPart = fracPart.replaceFirst(RegExp(r'0+$'), '');
    } else if (fracPart.length < minFractionDigits) {
      fracPart = fracPart.padRight(minFractionDigits, '0');
    }

    final groupedInt = _groupThousands(intPart);
    final sign = isNegative
        ? '-'
        : (showPlusSign && value > Decimal.zero ? '+' : '');

    return fracPart.isEmpty ? '$sign$groupedInt' : '$sign$groupedInt.$fracPart';
  }

  static String _groupThousands(String digits) {
    if (digits.length <= 3) return digits;
    final buffer = StringBuffer();
    final rem = digits.length % 3;
    if (rem > 0) {
      buffer.write(digits.substring(0, rem));
      if (digits.length > rem) buffer.write(',');
    }
    for (var i = rem; i < digits.length; i += 3) {
      if (i > rem) buffer.write(',');
      buffer.write(digits.substring(i, i + 3));
    }
    return buffer.toString();
  }
}
