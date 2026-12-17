import 'package:decimal/decimal.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/core/utils/currency_input_formatter.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';

void main() {
  group('MoneyFormatter editable helpers', () {
    test('formats editable amounts uniformly with comma thousands and dot decimals', () {
      expect(MoneyFormatter.formatEditableMinorUnits(1000000, 'IDR'), '1,000,000');
      expect(MoneyFormatter.formatEditableMinorUnits(500025, 'USD'), '5,000.25');
      expect(MoneyFormatter.formatEditableMinorUnits(500000, 'USD'), '5,000');
      expect(MoneyFormatter.formatEditableMinorUnits(5000, 'JPY'), '5,000');
      expect(
        MoneyFormatter.formatEditableDecimal(
          Decimal.parse('6082.34'),
          'IDR',
          maxFractionDigits: 8,
        ),
        '6,082.34',
      );
    });

    test('parses comma-grouped currency strings back to exact Decimal', () {
      expect(
        MoneyFormatter.parseDecimalInput('1,000,000', currencyCode: 'IDR'),
        Decimal.fromInt(1000000),
      );
      expect(
        MoneyFormatter.parseDecimalInput('6,082.34', currencyCode: 'IDR'),
        Decimal.parse('6082.34'),
      );
      expect(
        MoneyFormatter.parseDecimalInput('1543.25', currencyCode: 'IDR'),
        Decimal.parse('1543.25'),
      );
      expect(
        MoneyFormatter.parseDecimalInput('5,000.25', currencyCode: 'USD'),
        Decimal.parse('5000.25'),
      );
      expect(
        MoneyFormatter.parseDecimalInput('5,000', currencyCode: 'JPY'),
        Decimal.fromInt(5000),
      );
      expect(MoneyFormatter.parseDecimalInput('  '), isNull);
    });
  });

  group('CurrencyAmountInputFormatter', () {
    test('groups IDR digits with commas and strips decimals by default', () {
      const formatter = CurrencyAmountInputFormatter(currencyCode: 'IDR');
      final res = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '1000000',
          selection: TextSelection.collapsed(offset: 7),
        ),
      );
      expect(res.text, '1,000,000');
      expect(res.selection.baseOffset, 9);

      final pastedDot = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '5,000.25',
          selection: TextSelection.collapsed(offset: 8),
        ),
      );
      expect(pastedDot.text, '5,000');
    });

    test('allows decimal unit price in IDR using comma thousands and dot decimals', () {
      const formatter = CurrencyAmountInputFormatter(
        currencyCode: 'IDR',
        allowDecimal: true,
        maxFractionDigits: 8,
      );
      final res = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '6082.34',
          selection: TextSelection.collapsed(offset: 7),
        ),
      );
      expect(res.text, '6,082.34');
    });

    test('groups USD digits with commas and keeps fractional precision', () {
      const formatter = CurrencyAmountInputFormatter(currencyCode: 'USD');
      final res = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: '5000.25',
          selection: TextSelection.collapsed(offset: 7),
        ),
      );
      expect(res.text, '5,000.25');
      expect(res.selection.baseOffset, 8);
    });

    test('preserves cursor on mid-string insert and backspace across comma separator', () {
      const usdFormatter = CurrencyAmountInputFormatter(currencyCode: 'USD');
      final inserted = usdFormatter.formatEditUpdate(
        const TextEditingValue(
          text: '5,000',
          selection: TextSelection.collapsed(offset: 1),
        ),
        const TextEditingValue(
          text: '52,000',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      expect(inserted.text, '52,000');
      expect(inserted.selection.baseOffset, 2);

      const idrFormatter = CurrencyAmountInputFormatter(currencyCode: 'IDR');
      final backspaced = idrFormatter.formatEditUpdate(
        const TextEditingValue(
          text: '12,000',
          selection: TextSelection.collapsed(offset: 3),
        ),
        const TextEditingValue(
          text: '12000',
          selection: TextSelection.collapsed(offset: 2),
        ),
      );
      expect(backspaced.text, '1,000');
      expect(backspaced.selection.baseOffset, 1);
    });

    test('reformats cleanly when switching currencies without 100x blowup', () {
      final idrToUsd = CurrencyAmountInputFormatter.reformatForCurrencyChange(
        currentValue: const TextEditingValue(text: '1,000,000'),
        fromCurrency: 'IDR',
        toCurrency: 'USD',
      );
      expect(idrToUsd.text, '1,000,000');

      final usdToIdr = CurrencyAmountInputFormatter.reformatForCurrencyChange(
        currentValue: const TextEditingValue(text: '5,000.25'),
        fromCurrency: 'USD',
        toCurrency: 'IDR',
      );
      expect(usdToIdr.text, '5,000');
    });

    test('strips currency words and prefixes such as Rp 1000000', () {
      const formatter = CurrencyAmountInputFormatter(currencyCode: 'IDR');
      final prefixed = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: 'Rp 1000000',
          selection: TextSelection.collapsed(offset: 10),
        ),
      );
      expect(prefixed.text, '1,000,000');

      final word = formatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: 'hello',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      expect(word.text, '');
    });
  });

  group('PlainDecimalInputFormatter', () {
    test('strips non-numeric characters and restricts multiple decimals', () {
      const decFormatter = PlainDecimalInputFormatter();
      final wordRes = decFormatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: 'hello',
          selection: TextSelection.collapsed(offset: 5),
        ),
      );
      expect(wordRes.text, '');

      final prefixedRes = decFormatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: 'Rp 0.15.2',
          selection: TextSelection.collapsed(offset: 9),
        ),
      );
      expect(prefixedRes.text, '0.152');

      const intFormatter = PlainDecimalInputFormatter(allowDecimal: false);
      final intRes = intFormatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(
          text: 'abc12.5',
          selection: TextSelection.collapsed(offset: 7),
        ),
      );
      expect(intRes.text, '125');
    });
  });
}
