import 'package:flutter_test/flutter_test.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/utils/transaction_alert_parser.dart';

void main() {
  test('parses IDR e-wallet purchase and applies account/category rules', () {
    final raw = RawIncomingAlert(
      sourceType: CaptureSourceType.androidNotification,
      packageName: 'com.gojek.app',
      appTitle: 'GoPay',
      rawText:
          'Pembayaran QRIS Rp 45.000 di GRABFOOD-JAKARTA via GoPay berhasil.',
      receivedAt: DateTime.utc(2026, 12, 22, 6, 10),
    );

    final parsed = TransactionAlertParser.parse(raw);
    expect(parsed, isNotNull);
    expect(parsed!.amountMinor, 45000);
    expect(parsed.currency, 'IDR');
    expect(parsed.detectedTxType, CapturedTxType.withdrawal);
    expect(parsed.merchant, 'Grabfood Jakarta');
    expect(parsed.accountHint, 'GoPay');

    final matched = TransactionAlertParser.applyRules(
      draft: parsed,
      accountRules: [
        CaptureAccountRule(
          id: 'r-acc-1',
          aliasPattern: 'com.gojek.app',
          matchTarget: CaptureMatchTarget.packageName,
          accountId: 'acc-dompet',
          createdAt: DateTime.utc(2026, 12, 20),
          updatedAt: DateTime.utc(2026, 12, 20),
        ),
      ],
      categoryRules: [
        CaptureCategoryRule(
          id: 'r-cat-1',
          keywordPattern: 'grabfood',
          categoryId: 'cat-jajan',
          createdAt: DateTime.utc(2026, 12, 20),
          updatedAt: DateTime.utc(2026, 12, 20),
        ),
      ],
    );

    expect(matched.matchedAccountId, 'acc-dompet');
    expect(matched.matchedCategoryId, 'cat-jajan');
    expect(matched.isReadyForAutoPost, isTrue);
  });

  test('parses USD decimal amount and detects top-up as requiring review', () {
    final usdAlert = TransactionAlertParser.parse(
      RawIncomingAlert(
        sourceType: CaptureSourceType.paste,
        rawText: r'Card charged $12.50 at Whole Foods',
        receivedAt: DateTime.utc(2026, 12, 22, 6, 15),
      ),
    );
    expect(usdAlert, isNotNull);
    expect(usdAlert!.currency, 'USD');
    expect(usdAlert.amountMinor, 1250);
    expect(usdAlert.detectedTxType, CapturedTxType.withdrawal);

    final topUpAlert = TransactionAlertParser.parse(
      RawIncomingAlert(
        sourceType: CaptureSourceType.androidNotification,
        packageName: 'com.bca',
        appTitle: 'BCA mobile',
        rawText: 'Top up GoPay sebesar Rp 250.000,00 berhasil.',
        receivedAt: DateTime.utc(2026, 12, 22, 6, 20),
      ),
    );
    expect(topUpAlert, isNotNull);
    expect(topUpAlert!.amountMinor, 250000);
    expect(topUpAlert.detectedTxType, CapturedTxType.topUp);
    expect(topUpAlert.isTopUp, isTrue);
    expect(topUpAlert.isReadyForAutoPost, isFalse);
  });

  test('ignores OTP and promo notifications on background Android listener', () {
    final otp = TransactionAlertParser.parse(
      RawIncomingAlert(
        sourceType: CaptureSourceType.androidNotification,
        packageName: 'com.bca',
        rawText: 'Kode OTP Anda 839210 senilai Rp 1.000.000 jangan berikan!',
        receivedAt: DateTime.utc(2026, 12, 22, 6, 25),
      ),
    );
    expect(otp, isNull);

    final promo = TransactionAlertParser.parse(
      RawIncomingAlert(
        sourceType: CaptureSourceType.androidNotification,
        packageName: 'com.gojek.app',
        rawText: 'Diskon 50% hingga Rp 25.000 khusus hari ini!',
        receivedAt: DateTime.utc(2026, 12, 22, 6, 26),
      ),
    );
    expect(promo, isNull);
  });

  test('parses OVO payment alert with Rp9.000 and telah berhasil cleanly', () {
    final ovo = TransactionAlertParser.parse(
      RawIncomingAlert(
        sourceType: CaptureSourceType.androidNotification,
        packageName: 'ovo.id',
        appTitle: 'OVO',
        rawText:
            'Yay, pembayaran sebesar Rp9.000 di FMI SINARMAS PLAZA telah berhasil 🥳✨',
        receivedAt: DateTime.utc(2026, 12, 22, 8, 56),
      ),
    );

    expect(ovo, isNotNull);
    expect(ovo!.amountMinor, 9000);
    expect(ovo.currency, 'IDR');
    expect(ovo.detectedTxType, CapturedTxType.withdrawal);
    expect(ovo.merchant, 'Fmi Sinarmas Plaza');
    expect(ovo.accountHint, 'OVO');
  });

  test('parses Calendar-style alert when transaction text sits in appTitle and body is event time', () {
    final cal = TransactionAlertParser.parse(
      RawIncomingAlert(
        sourceType: CaptureSourceType.androidNotification,
        packageName: 'com.google.android.calendar',
        appTitle:
            'Yay, pembayaran sebesar Rp9.000 di FMI SINARMAS PLAZA telah berhasil',
        rawText: 'Today, 4:40 – 5:40 PM',
        receivedAt: DateTime.utc(2026, 12, 22, 9, 40),
      ),
    );

    expect(cal, isNotNull);
    expect(cal!.amountMinor, 9000);
    expect(cal.currency, 'IDR');
    expect(cal.detectedTxType, CapturedTxType.withdrawal);
    expect(cal.merchant, 'Fmi Sinarmas Plaza');
  });
}
