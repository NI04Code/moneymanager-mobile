import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/utils/currency_spec.dart';
import 'package:rational/rational.dart';

/// Pure-Dart precision decimal and integer minor-unit math helpers.
///
/// Floating-point (`double`) is strictly forbidden for all monetary, unit,
/// cost-basis, P/L, and FX calculations.
abstract final class DecimalMath {
  static final Decimal zero = Decimal.zero;
  static final Decimal one = Decimal.one;
  static final Decimal hundred = Decimal.fromInt(100);
  static final Decimal tenThousand = Decimal.fromInt(10000);

  /// Converts an integer minor-unit amount (e.g. `1250` USD cents) into an exact
  /// [Decimal] major-unit representation (`12.50`).
  static Decimal minorUnitsToDecimal(int minorUnits, String currencyCode) {
    final spec = CurrencySpec.of(currencyCode);
    if (spec.minorDigits == 0) {
      return Decimal.fromInt(minorUnits);
    }
    final rational = Decimal.fromInt(minorUnits) / spec.decimalScaleFactor;
    return rational.toDecimal(scaleOnInfinitePrecision: spec.minorDigits);
  }

  /// Converts a [Decimal] major-unit amount into integer minor units using
  /// half-up rounding at the currency's [CurrencySpec.minorDigits] precision.
  static int decimalToMinorUnits(Decimal amount, String currencyCode) {
    final spec = CurrencySpec.of(currencyCode);
    final scaled = amount * spec.decimalScaleFactor;
    return roundHalfUpToInt(scaled);
  }

  /// Rounds a [Decimal] to the nearest integer using financial half-up rounding
  /// (`0.5 -> 1`, `-0.5 -> -1`).
  static int roundHalfUpToInt(Decimal value) {
    if (value == Decimal.zero) return 0;
    final absVal = value.abs();
    final truncated = absVal.truncate();
    final fraction = absVal - truncated;
    final half = Rational.fromInt(1, 2).toDecimal();
    final roundedAbs =
        fraction >= half ? truncated + Decimal.one : truncated;
    final signed = value < Decimal.zero ? -roundedAbs : roundedAbs;
    return signed.toBigInt().toInt();
  }

  /// Rounds a [Rational] quotient to a [Decimal] with [scale] decimal places.
  static Decimal rationalToDecimal(Rational value, {int scale = 12}) {
    return value.toDecimal(scaleOnInfinitePrecision: scale);
  }

  /// Computes exact gross trade value in minor units: `units * unitPrice`.
  static int computeTradeGrossMinor({
    required Decimal units,
    required Decimal unitPrice,
    required String currencyCode,
  }) {
    return decimalToMinorUnits(units * unitPrice, currencyCode);
  }

  /// Computes the cost basis released during an asset sell using Weighted
  /// Average Cost Basis.
  ///
  /// Guarantees that a full liquidation (`unitsSold == unitsHeld`) releases
  /// 100% of [totalCostBasisMinor] with zero rounding residue.
  static int computeWeightedAverageSoldCostBasisMinor({
    required int totalCostBasisMinor,
    required Decimal unitsHeld,
    required Decimal unitsSold,
  }) {
    if (unitsHeld <= Decimal.zero) {
      throw ArgumentError.value(unitsHeld, 'unitsHeld', 'Must be > 0');
    }
    if (unitsSold <= Decimal.zero || unitsSold > unitsHeld) {
      throw ArgumentError.value(
        unitsSold,
        'unitsSold',
        'Must be > 0 and <= unitsHeld ($unitsHeld)',
      );
    }
    if (unitsSold == unitsHeld) {
      return totalCostBasisMinor;
    }

    final ratio = unitsSold / unitsHeld; // Rational
    final releasedRational = Rational.fromInt(totalCostBasisMinor) * ratio;
    return roundHalfUpToInt(
      releasedRational.toDecimal(scaleOnInfinitePrecision: 18),
    );
  }

  /// Computes unrealized P/L percentage: `(unrealizedPl / costBasis) * 100`.
  /// Returns `Decimal.zero` if [costBasisMinor] is 0.
  static Decimal computeReturnPercent({
    required int profitLossMinor,
    required int costBasisMinor,
  }) {
    if (costBasisMinor == 0) return Decimal.zero;
    final pct =
        (Rational.fromInt(profitLossMinor) / Rational.fromInt(costBasisMinor)) *
            Rational.fromInt(100);
    return pct.toDecimal(scaleOnInfinitePrecision: 4);
  }

  /// Converts an integer minor-unit amount in [fromCurrency] to integer minor
  /// units in [toCurrency] using [fxRate] (`1 fromCurrency = fxRate toCurrency`).
  static int convertMinorUnits({
    required int amountMinor,
    required String fromCurrency,
    required String toCurrency,
    required Decimal fxRate,
  }) {
    if (fromCurrency.toUpperCase() == toCurrency.toUpperCase()) {
      return amountMinor;
    }
    final majorFrom = minorUnitsToDecimal(amountMinor, fromCurrency);
    final majorTo = majorFrom * fxRate;
    return decimalToMinorUnits(majorTo, toCurrency);
  }

  /// Splits [totalMinor] across [basisPoints] (summing to `10000`) using
  /// Hamilton's largest-remainder method so `sum(result) == totalMinor` holds
  /// strictly without losing or inventing a single minor unit.
  static List<int> allocateByBasisPoints({
    required int totalMinor,
    required List<int> basisPoints,
  }) {
    if (basisPoints.isEmpty) {
      throw ArgumentError('basisPoints must not be empty');
    }
    final sumBps = basisPoints.fold<int>(0, (acc, v) => acc + v);
    if (sumBps != 10000) {
      throw ArgumentError('basisPoints must sum to 10000 (got $sumBps)');
    }
    for (final bps in basisPoints) {
      if (bps < 0) {
        throw ArgumentError('basisPoints entries must be non-negative');
      }
    }

    final sign = totalMinor < 0 ? -1 : 1;
    final absTotal = totalMinor.abs();

    final floors = List<int>.filled(basisPoints.length, 0);
    final remainders = <({int index, int rem})>[];
    var allocated = 0;

    for (var i = 0; i < basisPoints.length; i++) {
      final numerator = BigInt.from(absTotal) * BigInt.from(basisPoints[i]);
      final floorVal = (numerator ~/ BigInt.from(10000)).toInt();
      final remVal = (numerator % BigInt.from(10000)).toInt();
      floors[i] = floorVal;
      allocated += floorVal;
      remainders.add((index: i, rem: remVal));
    }

    final leftover = absTotal - allocated;
    remainders.sort((a, b) {
      final cmp = b.rem.compareTo(a.rem);
      return cmp != 0 ? cmp : a.index.compareTo(b.index);
    });

    for (var i = 0; i < leftover; i++) {
      floors[remainders[i].index] += 1;
    }

    return floors.map((v) => v * sign).toList(growable: false);
  }
}
