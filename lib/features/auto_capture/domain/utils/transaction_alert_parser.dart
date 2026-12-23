import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/utils/currency_spec.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';

/// Pure-Dart parser extracting structured transaction drafts from Indonesian and
/// English banking / e-wallet notifications, SMS alerts, or pasted receipts.
abstract final class TransactionAlertParser {
  static final RegExp _otpNoiseRegex = RegExp(
    r'\b(otp|kode\s+verifikasi|verification\s+code|kode\s+keamanan|jangan\s+berikan|do\s+not\s+share)\b',
    caseSensitive: false,
  );

  static final RegExp _promoNoiseRegex = RegExp(
    r'\b(diskon|promo|voucher|klaim\s+sekarang|cashback\s+hingga|s/d|hingga\s+rp|gratis\s+ongkir)\b',
    caseSensitive: false,
  );

  static final RegExp _settledVerbRegex = RegExp(
    r'\b(berhasil|sukses|success|successful|selesai|completed|pembayaran|pembelian|dibayar|bayar|transaksi|qris|qr\s*pay|dana\s+masuk|uang\s+masuk|top\s*-?\s*up|isi\s+saldo|transfer|debit(?:ed)?|credit(?:ed)?|paid|spent|charged|received|refund|cashback\s+diterima)\b',
    caseSensitive: false,
  );

  static final RegExp _topUpRegex = RegExp(
    r'\b(top\s*-?\s*up|isi\s+saldo|pengisian\s+saldo|add\s+money)\b',
    caseSensitive: false,
  );

  static final RegExp _depositRegex = RegExp(
    r'\b(dana\s+masuk|uang\s+masuk|saldo\s+masuk|pembayaran\s+diterima|transfer\s+masuk|credit(?:ed)?|received|refund|gaji|payroll|cashback\s+diterima|menerima\s+transfer)\b',
    caseSensitive: false,
  );

  static final RegExp _currencyAmountRegex = RegExp(
    r'(?:(Rp|IDR|USD|SGD|EUR|GBP|AUD|MYR|THB|JPY|KRW|VND|CNY|HKD|CAD|CHF|INR|PHP|RM|S\$|A\$|HK\$|C\$|\$|€|£|¥)\s*([0-9][0-9.,]*)|([0-9][0-9.,]*)\s*(IDR|USD|SGD|EUR|GBP|AUD|MYR|THB|JPY|KRW|VND|CNY|HKD|CAD|CHF|INR|PHP))',
    caseSensitive: false,
  );

  static final RegExp _merchantAfterPrepositionRegex = RegExp(
    r'\b(?:di|at|ke|to|merchant|pada)\s+([A-Za-z0-9][A-Za-z0-9\s&\.\-_\/]{1,42}?)(?=\s+(?:via|menggunakan|dengan|using|from|dari|telah|sudah|berhasil|sukses|sebesar|senilai|rp|idr|usd|\$|on\s+\d|pada\s+\d|[0-9]{2}[:/]|$)|[,;!\.\n]|$)',
    caseSensitive: false,
  );

  static const List<({String pattern, String label})> _knownSources = [
    (pattern: 'gopay', label: 'GoPay'),
    (pattern: 'gojek', label: 'GoPay'),
    (pattern: 'shopeepay', label: 'ShopeePay'),
    (pattern: 'ovo', label: 'OVO'),
    (pattern: 'dana', label: 'DANA'),
    (pattern: 'linkaja', label: 'LinkAja'),
    (pattern: 'bca', label: 'BCA'),
    (pattern: 'mandiri', label: 'Mandiri'),
    (pattern: 'livin', label: 'Mandiri'),
    (pattern: 'brimo', label: 'BRI'),
    (pattern: 'bri', label: 'BRI'),
    (pattern: 'bni', label: 'BNI'),
    (pattern: 'cimb', label: 'CIMB'),
    (pattern: 'octo', label: 'CIMB'),
    (pattern: 'permata', label: 'Permata'),
    (pattern: 'jago', label: 'Bank Jago'),
    (pattern: 'jenius', label: 'Jenius'),
    (pattern: 'seabank', label: 'SeaBank'),
    (pattern: 'blu', label: 'blu by BCA'),
    (pattern: 'hsbc', label: 'HSBC'),
    (pattern: 'dbs', label: 'DBS'),
    (pattern: 'uob', label: 'UOB'),
  ];

  static const Set<String> _emailPackages = {
    'com.google.android.gm',
    'com.google.android.apps.inbox',
    'com.microsoft.office.outlook',
    'com.yahoo.mobile.client.android.mail',
    'com.samsung.android.email.provider',
    'com.fsck.k9',
    'me.bluemail.mail',
    'com.readdle.spark',
    'ch.protonmail.android',
    'com.apple.mobilemail',
  };

  /// Returns `true` when [packageName] identifies an email client app whose
  /// transaction receipt notifications often duplicate direct e-wallet/bank
  /// push alerts.
  static bool isEmailClientPackage(String? packageName) {
    final pkg = (packageName ?? '').trim().toLowerCase();
    if (pkg.isEmpty) return false;
    if (_emailPackages.contains(pkg)) return true;
    return pkg.endsWith('.mail') ||
        pkg.endsWith('.email') ||
        pkg.contains('webmail');
  }

  /// Attempts to parse [raw] into a structured draft. Returns `null` when the
  /// notification is non-transactional noise (e.g. OTPs, promos without a
  /// settled transaction) or has no positive parseable amount.
  static ParsedAlertDraft? parse(
    RawIncomingAlert raw, {
    String defaultCurrency = 'IDR',
  }) {
    final combined = [
      if ((raw.appTitle ?? '').trim().isNotEmpty) raw.appTitle!.trim(),
      raw.rawText.trim(),
    ].join(' — ').trim();
    if (combined.isEmpty) return null;

    if (_otpNoiseRegex.hasMatch(combined)) return null;

    final isBackgroundAndroid =
        raw.sourceType == CaptureSourceType.androidNotification;
    if (isBackgroundAndroid) {
      if (_promoNoiseRegex.hasMatch(combined) &&
          !_settledVerbRegex.hasMatch(combined)) {
        return null;
      }
      if (!_settledVerbRegex.hasMatch(combined) &&
          !_currencyAmountRegex.hasMatch(combined)) {
        return null;
      }
    }

    final parsedMoney = _extractAmountAndCurrency(
          raw.rawText,
          defaultCurrency: defaultCurrency,
          allowBareNumber: !isBackgroundAndroid,
        ) ??
        _extractAmountAndCurrency(
          combined,
          defaultCurrency: defaultCurrency,
          allowBareNumber: !isBackgroundAndroid,
        );
    if (parsedMoney == null || parsedMoney.amountMinor <= 0) {
      return null;
    }

    final txType = _classifyTxType(combined);
    final merchant = _extractMerchant(raw, combined);
    final accountHint = _extractAccountHint(
      packageName: raw.packageName,
      appTitle: raw.appTitle,
      body: raw.rawText,
    );

    final normSource =
        (accountHint ?? raw.packageName ?? raw.appTitle ?? 'manual')
            .trim()
            .toLowerCase();
    final normMerchant = merchant.trim().toLowerCase();
    final sigInput =
        '${parsedMoney.currency}|${parsedMoney.amountMinor}|$normSource|$normMerchant|${txType.dbValue}';

    return ParsedAlertDraft(
      sourceType: raw.sourceType,
      packageName: raw.packageName,
      appTitle: raw.appTitle,
      rawText: raw.rawText.trim(),
      detectedTxType: txType,
      amountMinor: parsedMoney.amountMinor,
      currency: parsedMoney.currency,
      merchant: merchant,
      accountHint: accountHint,
      dedupKey: _fnv1aHex(sigInput),
      receivedAt: raw.receivedAt.toUtc(),
    );
  }

  /// Matches rules against [draft] and populates `matchedAccountId` and
  /// `matchedCategoryId` without modifying unverified rules.
  static ParsedAlertDraft applyRules({
    required ParsedAlertDraft draft,
    required List<CaptureAccountRule> accountRules,
    required List<CaptureCategoryRule> categoryRules,
  }) {
    String? accountId = draft.matchedAccountId;
    final pkgLower = (draft.packageName ?? '').trim().toLowerCase();
    final textLower = [
      draft.appTitle ?? '',
      draft.rawText,
      draft.accountHint ?? '',
    ].join(' ').toLowerCase();

    final sortedAcc = List<CaptureAccountRule>.from(accountRules)
      ..sort((a, b) => b.priority.compareTo(a.priority));
    for (final rule in sortedAcc) {
      if (!rule.isActive) continue;
      final pattern = rule.aliasPattern.trim().toLowerCase();
      if (pattern.isEmpty) continue;
      final matches = switch (rule.matchTarget) {
        CaptureMatchTarget.packageName =>
          pkgLower.isNotEmpty && pkgLower.contains(pattern),
        CaptureMatchTarget.text => textLower.contains(pattern),
        CaptureMatchTarget.any =>
          (pkgLower.isNotEmpty && pkgLower.contains(pattern)) ||
              textLower.contains(pattern),
      };
      if (matches) {
        accountId = rule.accountId;
        break;
      }
    }

    String? categoryId = draft.matchedCategoryId;
    final merchantAndRaw =
        '${draft.merchant} ${draft.rawText}'.toLowerCase();
    final sortedCat = List<CaptureCategoryRule>.from(categoryRules)
      ..sort((a, b) => b.priority.compareTo(a.priority));
    for (final rule in sortedCat) {
      if (!rule.isActive) continue;
      final kw = rule.keywordPattern.trim().toLowerCase();
      if (kw.isNotEmpty && merchantAndRaw.contains(kw)) {
        categoryId = rule.categoryId;
        break;
      }
    }

    return draft.copyWith(
      matchedAccountId: accountId,
      matchedCategoryId: categoryId,
    );
  }

  static CapturedTxType _classifyTxType(String text) {
    if (_topUpRegex.hasMatch(text)) {
      return CapturedTxType.topUp;
    }
    if (_depositRegex.hasMatch(text)) {
      return CapturedTxType.deposit;
    }
    return CapturedTxType.withdrawal;
  }

  static ({int amountMinor, String currency})? _extractAmountAndCurrency(
    String text, {
    required String defaultCurrency,
    required bool allowBareNumber,
  }) {
    final match = _currencyAmountRegex.firstMatch(text);
    if (match != null) {
      final token = (match.group(1) ?? match.group(4) ?? '').trim();
      final numStr = (match.group(2) ?? match.group(3) ?? '').trim();
      final currency = _mapCurrencyToken(token, defaultCurrency: defaultCurrency);
      final decimal = _parseLocalizedAmount(numStr, currency);
      if (decimal == null || decimal <= Decimal.zero) return null;
      return (
        amountMinor: DecimalMath.decimalToMinorUnits(decimal, currency),
        currency: currency,
      );
    }

    if (!allowBareNumber) return null;
    final bareMatch = RegExp(r'\b([0-9]{1,3}(?:[.,][0-9]{3})+|[0-9]{4,9})\b')
        .firstMatch(text);
    if (bareMatch == null) return null;
    final decimal = _parseLocalizedAmount(
      bareMatch.group(1)!,
      defaultCurrency,
    );
    if (decimal == null || decimal <= Decimal.zero) return null;
    return (
      amountMinor: DecimalMath.decimalToMinorUnits(decimal, defaultCurrency),
      currency: defaultCurrency.toUpperCase(),
    );
  }

  static String _mapCurrencyToken(
    String rawToken, {
    required String defaultCurrency,
  }) {
    final upper = rawToken.trim().toUpperCase();
    return switch (upper) {
      'RP' || 'IDR' => 'IDR',
      r'$' || 'USD' => 'USD',
      r'S$' || 'SGD' => 'SGD',
      '€' || 'EUR' => 'EUR',
      '£' || 'GBP' => 'GBP',
      r'A$' || 'AUD' => 'AUD',
      'RM' || 'MYR' => 'MYR',
      '฿' || 'THB' => 'THB',
      '¥' || 'JPY' => 'JPY',
      'CNY' => 'CNY',
      r'HK$' || 'HKD' => 'HKD',
      r'C$' || 'CAD' => 'CAD',
      'CHF' => 'CHF',
      'KRW' => 'KRW',
      'VND' => 'VND',
      'INR' => 'INR',
      'PHP' => 'PHP',
      _ => defaultCurrency.trim().toUpperCase(),
    };
  }

  static Decimal? _parseLocalizedAmount(String raw, String currency) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9.,]'), '');
    if (cleaned.isEmpty) return null;

    final spec = CurrencySpec.of(currency);
    final lastDot = cleaned.lastIndexOf('.');
    final lastComma = cleaned.lastIndexOf(',');

    if (spec.minorDigits == 0) {
      // Strip Indonesian trailing ,00 or .00 decimals (e.g. Rp 45.000,00 -> 45000).
      var normalized = cleaned;
      if (lastComma >= 0 && cleaned.length - lastComma - 1 == 2) {
        normalized = cleaned.substring(0, lastComma);
      } else if (lastDot >= 0 &&
          lastComma == -1 &&
          cleaned.length - lastDot - 1 == 2) {
        normalized = cleaned.substring(0, lastDot);
      }
      final digits = normalized.replaceAll(RegExp(r'[.,]'), '');
      return Decimal.tryParse(digits);
    }

    // Decimal currency: last separator with 1..2 trailing digits is decimal mark.
    if (lastDot > lastComma && cleaned.length - lastDot - 1 <= spec.minorDigits) {
      final intPart = cleaned.substring(0, lastDot).replaceAll(RegExp(r'[.,]'), '');
      final fracPart = cleaned.substring(lastDot + 1);
      return Decimal.tryParse('$intPart.$fracPart');
    }
    if (lastComma > lastDot &&
        cleaned.length - lastComma - 1 <= spec.minorDigits) {
      final intPart =
          cleaned.substring(0, lastComma).replaceAll(RegExp(r'[.,]'), '');
      final fracPart = cleaned.substring(lastComma + 1);
      return Decimal.tryParse('$intPart.$fracPart');
    }
    return Decimal.tryParse(cleaned.replaceAll(RegExp(r'[.,]'), ''));
  }

  static String _extractMerchant(RawIncomingAlert raw, String combined) {
    final match = _merchantAfterPrepositionRegex.firstMatch(raw.rawText) ??
        ((raw.appTitle ?? '').trim().isNotEmpty
            ? _merchantAfterPrepositionRegex.firstMatch(raw.appTitle!)
            : null) ??
        _merchantAfterPrepositionRegex.firstMatch(combined);
    if (match != null) {
      final extracted = _titleCase(
        match.group(1)!.replaceAll(RegExp(r'[-_]+'), ' ').trim(),
      );
      if (extracted.isNotEmpty) return extracted;
    }
    if ((raw.appTitle ?? '').trim().isNotEmpty) {
      return raw.appTitle!.trim();
    }
    final cleaned = combined
        .replaceAll(_currencyAmountRegex, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.length <= 48) return cleaned;
    return cleaned.substring(0, 48).trim();
  }

  static String? _extractAccountHint({
    String? packageName,
    String? appTitle,
    required String body,
  }) {
    final haystack = '${packageName ?? ''} ${appTitle ?? ''} $body'.toLowerCase();
    for (final src in _knownSources) {
      if (haystack.contains(src.pattern)) {
        return src.label;
      }
    }
    final title = appTitle?.trim();
    if (title != null && title.isNotEmpty) return title;
    final pkg = packageName?.trim();
    if (pkg != null && pkg.isNotEmpty) return pkg;
    return null;
  }

  static String _titleCase(String input) {
    final words = input.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return words.map((w) {
      if (w.length == 1) return w.toUpperCase();
      return '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}';
    }).join(' ');
  }

  static String _fnv1aHex(String input) {
    var hash = 0x811c9dc5;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }
}
