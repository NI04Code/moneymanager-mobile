import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';

/// Pure-Dart FX rate lookup & conversion helper built from cached `fx_rates`
/// rows (`1 fromCurrency = rate toCurrency`).
final class FxRateTable {
  FxRateTable(List<({String base, String quote, Decimal rate})> entries) {
    for (final entry in entries) {
      final b = entry.base.toUpperCase();
      final q = entry.quote.toUpperCase();
      if (entry.rate > Decimal.zero) {
        _direct[(b, q)] = entry.rate;
      }
    }
  }

  final Map<(String, String), Decimal> _direct = {};

  /// Resolves `1 fromCurrency = X toCurrency` using direct, inverse, or 1-hop
  /// triangulation. Returns `null` if no cached path exists.
  Decimal? resolveRate({
    required String fromCurrency,
    required String toCurrency,
  }) {
    final from = fromCurrency.toUpperCase();
    final to = toCurrency.toUpperCase();
    if (from == to) return Decimal.one;

    final direct = _direct[(from, to)];
    if (direct != null) return direct;

    final inverse = _direct[(to, from)];
    if (inverse != null && inverse > Decimal.zero) {
      return DecimalMath.rationalToDecimal(
        Decimal.one / inverse,
        scale: 12,
      );
    }

    // 1-hop triangulation via any shared pivot currency (e.g. USD or EUR).
    final pivots = <String>{
      for (final key in _direct.keys) key.$1,
      for (final key in _direct.keys) key.$2,
    };
    for (final pivot in pivots) {
      if (pivot == from || pivot == to) continue;
      final r1 = _directOrInverse(from, pivot);
      final r2 = _directOrInverse(pivot, to);
      if (r1 != null && r2 != null) {
        return r1 * r2;
      }
    }
    return null;
  }

  Decimal? _directOrInverse(String from, String to) {
    final direct = _direct[(from, to)];
    if (direct != null) return direct;
    final inverse = _direct[(to, from)];
    if (inverse != null && inverse > Decimal.zero) {
      return DecimalMath.rationalToDecimal(Decimal.one / inverse, scale: 12);
    }
    return null;
  }

  /// Converts [amountMinor] from [fromCurrency] to [toCurrency] minor units.
  /// Returns `(convertedMinor, usedFallbackMissingRate)`.
  ({int amountMinor, bool missingRate}) convertMinor({
    required int amountMinor,
    required String fromCurrency,
    required String toCurrency,
  }) {
    if (fromCurrency.toUpperCase() == toCurrency.toUpperCase()) {
      return (amountMinor: amountMinor, missingRate: false);
    }
    if (amountMinor == 0) {
      return (amountMinor: 0, missingRate: false);
    }
    final rate = resolveRate(fromCurrency: fromCurrency, toCurrency: toCurrency);
    if (rate == null) {
      return (amountMinor: 0, missingRate: true);
    }
    return (
      amountMinor: DecimalMath.convertMinorUnits(
        amountMinor: amountMinor,
        fromCurrency: fromCurrency,
        toCurrency: toCurrency,
        fxRate: rate,
      ),
      missingRate: false,
    );
  }
}
