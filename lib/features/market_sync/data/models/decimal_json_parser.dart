import 'package:decimal/decimal.dart';

/// Parses raw JSON numeric or string values directly into [Decimal] at the
/// API boundary so floating-point arithmetic is never performed.
abstract final class DecimalJsonParser {
  static Decimal? tryParse(Object? raw) {
    if (raw == null) return null;
    if (raw is int) return Decimal.fromInt(raw);
    if (raw is String) return Decimal.tryParse(raw.trim());
    if (raw is num) {
      if (!raw.isFinite) return null;
      return Decimal.tryParse(raw.toString());
    }
    return null;
  }
}
