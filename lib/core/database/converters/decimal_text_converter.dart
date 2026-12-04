import 'package:decimal/decimal.dart';
import 'package:drift/drift.dart';

/// Stores arbitrary-precision [Decimal] values in SQLite `TEXT` columns so
/// floating-point (`REAL` / `double`) is never used for quantities, prices,
/// or FX rates.
class DecimalTextConverter extends TypeConverter<Decimal, String> {
  const DecimalTextConverter();

  @override
  Decimal fromSql(String fromDb) {
    return Decimal.parse(fromDb);
  }

  @override
  String toSql(Decimal value) {
    return value.toString();
  }
}
