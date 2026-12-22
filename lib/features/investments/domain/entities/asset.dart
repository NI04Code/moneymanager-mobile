import 'package:decimal/decimal.dart';

enum InvestmentEntryArchetype {
  /// Exchange-traded securities (`stock`, `etf`, `crypto`).
  marketSecurity,

  /// Weight / NAV manual assets (`commodity` such as Gold, `mutual_fund`).
  unitManual,

  /// Fixed-par principal instruments (`deposito`, `bond`, `other`).
  principalOnly,
}

enum AssetMarket {
  idx('idx'),
  usGlobal('us_global');

  const AssetMarket(this.dbValue);
  final String dbValue;

  String get displayLabel => switch (this) {
        AssetMarket.idx => 'IDX (.JK)',
        AssetMarket.usGlobal => 'US / Global',
      };

  String get defaultCurrency => switch (this) {
        AssetMarket.idx => 'IDR',
        AssetMarket.usGlobal => 'USD',
      };

  /// Strips `.JK` when switching a ticker to [AssetMarket.usGlobal].
  String normalizeTicker(String ticker) {
    final trimmed = ticker.trim().toUpperCase();
    if (this == AssetMarket.usGlobal && trimmed.endsWith('.JK')) {
      return trimmed.substring(0, trimmed.length - 3);
    }
    return trimmed;
  }

  static AssetMarket fromDb(String value) {
    return AssetMarket.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => AssetMarket.idx,
    );
  }

  static List<({String value, String label})> get editOptions =>
      AssetMarket.values
          .map((m) => (value: m.dbValue, label: m.displayLabel))
          .toList(growable: false);
}

enum AssetClass {
  stock('stock'),
  etf('etf'),
  crypto('crypto'),
  mutualFund('mutual_fund'),
  bond('bond'),
  commodity('commodity'),
  deposito('deposito'),
  other('other');

  const AssetClass(this.dbValue);
  final String dbValue;

  InvestmentEntryArchetype get archetype => switch (this) {
        AssetClass.stock ||
        AssetClass.etf ||
        AssetClass.crypto =>
          InvestmentEntryArchetype.marketSecurity,
        AssetClass.commodity ||
        AssetClass.mutualFund =>
          InvestmentEntryArchetype.unitManual,
        AssetClass.deposito ||
        AssetClass.bond ||
        AssetClass.other =>
          InvestmentEntryArchetype.principalOnly,
      };

  String get displayLabel => switch (this) {
        AssetClass.stock => 'Stock',
        AssetClass.etf => 'ETF',
        AssetClass.crypto => 'Crypto',
        AssetClass.commodity => 'Gold / Commodity',
        AssetClass.mutualFund => 'Mutual Fund',
        AssetClass.deposito => 'Deposito',
        AssetClass.bond => 'Bond / SBN',
        AssetClass.other => 'Other',
      };

  String get codePrefix => switch (this) {
        AssetClass.stock => 'STK',
        AssetClass.etf => 'ETF',
        AssetClass.crypto => 'CRY',
        AssetClass.commodity => 'GOLD',
        AssetClass.mutualFund => 'MF',
        AssetClass.deposito => 'DEP',
        AssetClass.bond => 'BND',
        AssetClass.other => 'OTH',
      };

  String get defaultUnitLabel => switch (this) {
        AssetClass.stock || AssetClass.etf => 'shares',
        AssetClass.crypto => 'coins',
        AssetClass.commodity => 'g',
        AssetClass.mutualFund => 'UP',
        AssetClass.deposito || AssetClass.bond || AssetClass.other => '',
      };

  PriceSource get defaultPriceSource => switch (this) {
        AssetClass.stock || AssetClass.etf => PriceSource.yahoo,
        AssetClass.crypto => PriceSource.coingecko,
        AssetClass.commodity ||
        AssetClass.mutualFund ||
        AssetClass.deposito ||
        AssetClass.bond ||
        AssetClass.other =>
          PriceSource.manual,
      };

  bool get isManualValuationByDefault =>
      archetype != InvestmentEntryArchetype.marketSecurity;

  bool get shouldSuggestCode =>
      archetype != InvestmentEntryArchetype.marketSecurity;

  bool get supportsMarketSelection =>
      this == AssetClass.stock || this == AssetClass.etf;

  /// Pure-Dart structurally-typed metadata options shared across edit UIs.
  static List<
      ({
        String value,
        String label,
        bool showMarketSelector,
        bool showUnitLabel,
        bool showRateAndMaturity,
        String? defaultUnitLabel,
      })> get editOptions => AssetClass.values
      .map(
        (c) => (
          value: c.dbValue,
          label: c.displayLabel,
          showMarketSelector: c.supportsMarketSelection,
          showUnitLabel: c.archetype == InvestmentEntryArchetype.unitManual,
          showRateAndMaturity:
              c == AssetClass.deposito || c == AssetClass.bond,
          defaultUnitLabel:
              c.defaultUnitLabel.isEmpty ? null : c.defaultUnitLabel,
        ),
      )
      .toList(growable: false);

  static AssetClass fromDb(String value) {
    return AssetClass.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => throw ArgumentError('Unknown AssetClass: $value'),
    );
  }
}

/// Deterministic, human-readable code builder for non-exchange assets.
abstract final class AssetCodeSuggester {
  static String suggest({
    required AssetClass assetClass,
    required String name,
    Iterable<String> existingCodes = const [],
  }) {
    final cleaned = name
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (cleaned.isEmpty) return '';

    final prefix = assetClass.codePrefix;
    final body = cleaned.startsWith('$prefix-')
        ? cleaned.substring(prefix.length + 1)
        : (cleaned == prefix ? '' : cleaned);
    final rawBase = body.isEmpty ? prefix : '$prefix-$body';
    final base = _clipSlug(rawBase, maxLength: Asset.maxTickerLength);

    final taken = existingCodes
        .map((c) => c.trim().toUpperCase())
        .where((c) => c.isNotEmpty)
        .toSet();
    if (!taken.contains(base)) return base;

    for (var n = 2; n < 1000; n++) {
      final suffix = '-$n';
      final truncated = _clipSlug(
        base,
        maxLength: Asset.maxTickerLength - suffix.length,
      );
      final candidate = '$truncated$suffix';
      if (!taken.contains(candidate)) return candidate;
    }
    return base;
  }

  static String _clipSlug(String input, {required int maxLength}) {
    if (input.length <= maxLength) return input;
    return input.substring(0, maxLength).replaceAll(RegExp(r'-+$'), '');
  }
}

enum PriceSource {
  yahoo('yahoo'),
  finnhub('finnhub'),
  twelveData('twelve_data'),
  eodhd('eodhd'),
  coingecko('coingecko'),
  manual('manual');

  const PriceSource(this.dbValue);
  final String dbValue;

  static PriceSource fromDb(String value) {
    return PriceSource.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => throw ArgumentError('Unknown PriceSource: $value'),
    );
  }
}

class Asset {
  static const int maxTickerLength = 10;

  const Asset({
    required this.id,
    required this.ticker,
    required this.name,
    required this.assetClass,
    required this.currency,
    required this.priceSource,
    this.externalId,
    required this.lastPrice,
    this.lastPriceAt,
    this.isManualOverride = false,
    this.unitLabel,
    this.interestRateBps,
    this.maturityDate,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String ticker;
  final String name;
  final AssetClass assetClass;
  final String currency;
  final PriceSource priceSource;
  final String? externalId;
  final Decimal lastPrice;
  final DateTime? lastPriceAt;
  final bool isManualOverride;

  /// Optional unit label override (e.g., `'g'`, `'oz'`, `'UP'`).
  final String? unitLabel;

  /// Optional annual interest rate in basis points (e.g., `450` = `4.50% p.a.`).
  final int? interestRateBps;

  /// Optional maturity date for fixed-term instruments like Deposito or Bonds.
  final DateTime? maturityDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  InvestmentEntryArchetype get archetype => assetClass.archetype;
  bool get isPrincipalBased =>
      archetype == InvestmentEntryArchetype.principalOnly;
  bool get isWeightOrNav => archetype == InvestmentEntryArchetype.unitManual;

  AssetMarket get inferredMarket {
    final ext = externalId?.trim().toUpperCase() ?? '';
    final sym = ticker.trim().toUpperCase();
    if (ext.endsWith('.JK') || sym.endsWith('.JK')) {
      return AssetMarket.idx;
    }
    return currency.trim().toUpperCase() == 'IDR'
        ? AssetMarket.idx
        : AssetMarket.usGlobal;
  }

  String get effectiveUnitLabel {
    final custom = unitLabel?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return assetClass.defaultUnitLabel;
  }
}

/// Counts referencing records preventing permanent deletion of an [Asset].
class AssetDeletionImpact {
  const AssetDeletionImpact({
    required this.assetId,
    this.positionCount = 0,
    this.tradeRecordCount = 0,
    this.recurringStepCount = 0,
  });

  final String assetId;
  final int positionCount;
  final int tradeRecordCount;
  final int recurringStepCount;

  bool get isInUse =>
      positionCount > 0 || tradeRecordCount > 0 || recurringStepCount > 0;

  bool get canDelete => !isInUse;

  String describeUsage() {
    final parts = <String>[
      if (tradeRecordCount > 0)
        '$tradeRecordCount ${tradeRecordCount == 1 ? 'trade' : 'trades'}',
      if (positionCount > 0)
        '$positionCount ${positionCount == 1 ? 'holding record' : 'holding records'}',
      if (recurringStepCount > 0)
        '$recurringStepCount ${recurringStepCount == 1 ? 'recurring step' : 'recurring steps'}',
    ];
    return parts.join(', ');
  }
}
