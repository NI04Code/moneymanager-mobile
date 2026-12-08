import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/utils/currency_spec.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';

/// Precision money & unit formatting helpers with zero `double` conversion.
///
/// Uses Minimalist Ledger ISO-prefix formatting (`IDR 485.250.000`,
/// `USD 9,140.25`) by default so multi-currency figures align cleanly.
abstract final class MoneyFormatter {
  /// Formats minor units in ISO-prefix style (`150000` IDR -> `IDR 150.000`,
  /// `-1250` USD -> `-USD 12.50`, or compact `-$12.50` when [useSymbol] is true).
  static String formatMinorUnits(
    int minorUnits,
    String currencyCode, {
    bool showSymbol = true,
    bool showPlusSign = false,
    bool useSymbol = false,
  }) {
    final spec = CurrencySpec.of(currencyCode);
    final decimalValue = DecimalMath.minorUnitsToDecimal(minorUnits, spec.code);
    final usesDotThousands = spec.code == 'IDR';
    final formattedNumber = formatDecimal(
      decimalValue,
      minFractionDigits: spec.minorDigits,
      maxFractionDigits: spec.minorDigits,
      showPlusSign: showPlusSign,
      thousandSeparator: usesDotThousands ? '.' : ',',
      decimalSeparator: usesDotThousands ? ',' : '.',
    );

    if (!showSymbol) return formattedNumber;

    final prefix = useSymbol ? spec.symbol : '${spec.code} ';

    if (formattedNumber.startsWith('-')) {
      return '-$prefix${formattedNumber.substring(1)}';
    }
    if (formattedNumber.startsWith('+')) {
      return '+$prefix${formattedNumber.substring(1)}';
    }
    return '$prefix$formattedNumber';
  }

  /// Formats a [Decimal] string cleanly with thousand separators and bounded
  /// fractional digits without converting to `double`.
  static String formatDecimal(
    Decimal value, {
    int minFractionDigits = 0,
    int maxFractionDigits = 8,
    bool showPlusSign = false,
    String thousandSeparator = ',',
    String decimalSeparator = '.',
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

    final groupedInt = _groupThousands(intPart, thousandSeparator);
    final sign = isNegative
        ? '-'
        : (showPlusSign && value > Decimal.zero ? '+' : '');

    return fracPart.isEmpty
        ? '$sign$groupedInt'
        : '$sign$groupedInt$decimalSeparator$fracPart';
  }

  /// Formats an integer minor-unit amount concisely for dense chart/legend
  /// summaries (e.g. `4280000` IDR -> `4.28M`, `150000` -> `150K`) using
  /// pure [Decimal] arithmetic.
  static String formatCompactMinorUnits(
    int minorUnits,
    String currencyCode, {
    bool showPlusSign = false,
  }) {
    final spec = CurrencySpec.of(currencyCode);
    final major = DecimalMath.minorUnitsToDecimal(minorUnits, spec.code);
    final absMajor = major.abs();
    final sign = major < Decimal.zero
        ? '-'
        : (showPlusSign && major > Decimal.zero ? '+' : '');

    final billion = Decimal.fromInt(1000000000);
    final million = Decimal.fromInt(1000000);
    final thousand = Decimal.fromInt(1000);

    if (absMajor >= billion) {
      final scaled = (absMajor / billion).toDecimal(scaleOnInfinitePrecision: 4);
      return '$sign${formatDecimal(scaled, minFractionDigits: 2, maxFractionDigits: 2)}B';
    }
    if (absMajor >= million) {
      final scaled = (absMajor / million).toDecimal(scaleOnInfinitePrecision: 4);
      return '$sign${formatDecimal(scaled, minFractionDigits: 2, maxFractionDigits: 2)}M';
    }
    if (absMajor >= thousand) {
      final scaled = (absMajor / thousand).toDecimal(scaleOnInfinitePrecision: 4);
      return '$sign${formatDecimal(scaled, minFractionDigits: 1, maxFractionDigits: 1)}K';
    }
    return formatMinorUnits(
      minorUnits,
      currencyCode,
      showSymbol: false,
      showPlusSign: showPlusSign,
    );
  }

  static String _groupThousands(String digits, String separator) {
    if (digits.length <= 3) return digits;
    final buffer = StringBuffer();
    final rem = digits.length % 3;
    if (rem > 0) {
      buffer.write(digits.substring(0, rem));
      if (digits.length > rem) buffer.write(separator);
    }
    for (var i = rem; i < digits.length; i += 3) {
      if (i > rem) buffer.write(separator);
      buffer.write(digits.substring(i, i + 3));
    }
    return buffer.toString();
  }
}
