import 'package:decimal/decimal.dart';
import 'package:flutter/services.dart';
import 'package:moneymanager_mobile/core/utils/currency_spec.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';

/// Formats editable monetary inputs dynamically using unified `,` thousand
/// separators and `.` decimal points (`1,000,000`, `5,000.25`) across all
/// currencies while preserving cursor position and supporting backspace across
/// auto-inserted separators.
class CurrencyAmountInputFormatter extends TextInputFormatter {
  const CurrencyAmountInputFormatter({
    required this.currencyCode,
    this.allowDecimal,
    this.maxFractionDigits,
  });

  final String currencyCode;

  /// Whether decimal entry is enabled. Defaults to `minorDigits > 0` for
  /// [currencyCode]. Set `true` for asset unit prices across all currencies.
  final bool? allowDecimal;

  /// Maximum fractional digits retained when decimals are enabled. Defaults to
  /// `minorDigits` when positive, or `8` for fractional prices.
  final int? maxFractionDigits;

  bool get _decimalsEnabled =>
      allowDecimal ?? (CurrencySpec.of(currencyCode).minorDigits > 0);

  int get _effectiveMaxFractionDigits {
    if (!_decimalsEnabled) return 0;
    final minor = CurrencySpec.of(currencyCode).minorDigits;
    return maxFractionDigits ?? (minor > 0 ? minor : 8);
  }

  /// Reformats an existing controller value when the owning field switches from
  /// [fromCurrency] to [toCurrency] (e.g. changing account dropdown mid-entry).
  static TextEditingValue reformatForCurrencyChange({
    required TextEditingValue currentValue,
    required String fromCurrency,
    required String toCurrency,
    bool? allowDecimal,
    int? maxFractionDigits,
  }) {
    final trimmed = currentValue.text.trim();
    if (trimmed.isEmpty) return currentValue;
    final parsed = MoneyFormatter.parseDecimalInput(
      trimmed,
      currencyCode: fromCurrency,
    );
    if (parsed == null) return currentValue;

    final targetFormatter = CurrencyAmountInputFormatter(
      currencyCode: toCurrency,
      allowDecimal: allowDecimal,
      maxFractionDigits: maxFractionDigits,
    );
    final effectiveMaxFrac = targetFormatter._effectiveMaxFractionDigits;
    final normalized = effectiveMaxFrac == 0
        ? Decimal.fromInt(DecimalMath.roundHalfUpToInt(parsed))
        : parsed;
    final formatted = MoneyFormatter.formatEditableDecimal(
      normalized,
      toCurrency,
      maxFractionDigits: effectiveMaxFrac,
    );
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    const thouSep = ',';
    const decSep = '.';
    final decimalsEnabled = _decimalsEnabled;
    final maxFrac = _effectiveMaxFractionDigits;

    var rawText = newValue.text;
    var rawCursor = newValue.selection.isValid
        ? newValue.selection.end.clamp(0, rawText.length)
        : rawText.length;

    // Backspace immediately after an auto-inserted comma deletes the
    // preceding digit instead of getting stuck on the re-inserted separator.
    if (oldValue.selection.isCollapsed &&
        newValue.selection.isCollapsed &&
        oldValue.text.length == rawText.length + 1) {
      final delIdx = newValue.selection.baseOffset;
      if (delIdx > 0 &&
          delIdx < oldValue.text.length &&
          oldValue.text[delIdx] == thouSep &&
          oldValue.text.substring(0, delIdx) == rawText.substring(0, delIdx) &&
          oldValue.text.substring(delIdx + 1) == rawText.substring(delIdx)) {
        rawText = rawText.substring(0, delIdx - 1) + rawText.substring(delIdx);
        rawCursor = (delIdx - 1).clamp(0, rawText.length);
      }
    }

    final decimalCharIdx = rawText.indexOf(decSep);

    final intBuf = StringBuffer();
    final fracBuf = StringBuffer();
    var hasDecimal = false;
    var sigBeforeCursor = 0;

    for (var i = 0; i < rawText.length; i++) {
      final ch = rawText[i];
      if (!decimalsEnabled && decimalCharIdx >= 0 && i >= decimalCharIdx) {
        // Ignore pasted fractional suffix on zero-decimal currencies rather
        // than merging decimals into whole units.
        break;
      }

      if (decimalsEnabled && i == decimalCharIdx) {
        hasDecimal = true;
        if (i < rawCursor) sigBeforeCursor++;
        continue;
      }

      if (_isAsciiDigit(ch)) {
        if (hasDecimal) {
          if (fracBuf.length < maxFrac) {
            fracBuf.write(ch);
            if (i < rawCursor) sigBeforeCursor++;
          }
        } else {
          intBuf.write(ch);
          if (i < rawCursor) sigBeforeCursor++;
        }
      }
    }

    var intDigits = intBuf.toString();
    if (intDigits.isEmpty && !hasDecimal) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    if (intDigits.isEmpty && hasDecimal) {
      intDigits = '0';
      sigBeforeCursor++;
    } else if (intDigits.length > 1 && intDigits.startsWith('0')) {
      final stripped = intDigits.replaceFirst(RegExp(r'^0+'), '');
      final nextInt = stripped.isEmpty ? '0' : stripped;
      final removedZeros = intDigits.length - nextInt.length;
      intDigits = nextInt;
      sigBeforeCursor = (sigBeforeCursor - removedZeros).clamp(0, 1 << 20);
    }

    final groupedInt = MoneyFormatter.groupThousands(intDigits, thouSep);
    final formatted = hasDecimal ? '$groupedInt$decSep$fracBuf' : groupedInt;

    var cursorOffset = 0;
    var seenSig = 0;
    while (cursorOffset < formatted.length && seenSig < sigBeforeCursor) {
      if (formatted[cursorOffset] != thouSep) {
        seenSig++;
      }
      cursorOffset++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
    );
  }

  static bool _isAsciiDigit(String ch) {
    final code = ch.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }
}

/// Restricts non-currency numeric fields (units, percentages, FX rates, integer
/// counts) to ASCII digits and an optional single `.` decimal point, stripping
/// letters, words, and currency symbols like `Rp `.
class PlainDecimalInputFormatter extends TextInputFormatter {
  const PlainDecimalInputFormatter({this.allowDecimal = true});

  final bool allowDecimal;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    final rawText = newValue.text;
    final rawCursor = newValue.selection.isValid
        ? newValue.selection.end.clamp(0, rawText.length)
        : rawText.length;

    final buf = StringBuffer();
    var hasDecimal = false;
    var cursorOffset = 0;

    for (var i = 0; i < rawText.length; i++) {
      final ch = rawText[i];
      if (allowDecimal && ch == '.' && !hasDecimal) {
        if (buf.isEmpty) {
          buf.write('0');
          if (i < rawCursor) cursorOffset++;
        }
        hasDecimal = true;
        buf.write('.');
        if (i < rawCursor) cursorOffset++;
        continue;
      }
      final code = ch.codeUnitAt(0);
      if (code >= 48 && code <= 57) {
        buf.write(ch);
        if (i < rawCursor) cursorOffset++;
      }
    }

    final formatted = buf.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
        offset: cursorOffset.clamp(0, formatted.length),
      ),
    );
  }
}
