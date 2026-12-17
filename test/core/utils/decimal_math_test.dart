import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';

void main() {
  group('DecimalMath', () {
    test('converts IDR and USD minor units deterministically', () {
      expect(
        DecimalMath.minorUnitsToDecimal(1500000, 'IDR'),
        Decimal.parse('1500000'),
      );
      expect(
        DecimalMath.minorUnitsToDecimal(12599, 'USD'),
        Decimal.parse('125.99'),
      );
      expect(
        DecimalMath.decimalToMinorUnits(Decimal.parse('125.995'), 'USD'),
        12600,
      );
      expect(
        DecimalMath.decimalToMinorUnits(Decimal.parse('1452.6'), 'IDR'),
        1453,
      );
    });

    test('computes weighted-average sold cost basis with zero residue on full sell', () {
      final partialSoldCost = DecimalMath.computeWeightedAverageSoldCostBasisMinor(
        totalCostBasisMinor: 1000000,
        unitsHeld: Decimal.parse('100'),
        unitsSold: Decimal.parse('40'),
      );
      expect(partialSoldCost, 400000);

      final fullSoldCost = DecimalMath.computeWeightedAverageSoldCostBasisMinor(
        totalCostBasisMinor: 600001,
        unitsHeld: Decimal.parse('3.12345678'),
        unitsSold: Decimal.parse('3.12345678'),
      );
      expect(fullSoldCost, 600001);
    });

    test('allocates split deposits by basis points with exact sum', () {
      final splits = DecimalMath.allocateByBasisPoints(
        totalMinor: 10001,
        basisPoints: [5000, 2000, 3000],
      );
      expect(splits.fold<int>(0, (a, b) => a + b), 10001);
      expect(splits, [5001, 2000, 3000]);
    });

    test('converts cross-currency minor units using Decimal FX rate', () {
      final idrMinor = DecimalMath.convertMinorUnits(
        amountMinor: 10050, // $100.50
        fromCurrency: 'USD',
        toCurrency: 'IDR',
        fxRate: Decimal.parse('16000'),
      );
      expect(idrMinor, 1608000);
    });
  });

  group('MoneyFormatter ISO prefix style', () {
    test('formats IDR and USD consistently with comma thousands and dot decimals',
        () {
      expect(
        MoneyFormatter.formatMinorUnits(485250000, 'IDR'),
        'IDR 485,250,000',
      );
      expect(
        MoneyFormatter.formatMinorUnits(-95000, 'IDR'),
        '-IDR 95,000',
      );
      expect(
        MoneyFormatter.formatMinorUnits(914025, 'USD'),
        'USD 9,140.25',
      );
      expect(
        MoneyFormatter.formatMinorUnits(124050, 'USD', showPlusSign: true),
        '+USD 1,240.50',
      );
    });
  });
}
