enum AccountType {
  bank('bank'),
  ewallet('ewallet'),
  broker('broker'),
  cash('cash');

  const AccountType(this.dbValue);
  final String dbValue;

  static AccountType fromDb(String value) {
    return AccountType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => throw ArgumentError('Unknown AccountType: $value'),
    );
  }
}

/// Pure-Dart domain entity representing a cash container ("where money is").
class Account {
  const Account({
    required this.id,
    required this.name,
    required this.accountType,
    required this.currency,
    this.icon,
    this.colorHex,
    this.isArchived = false,
    this.sortOrder = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final AccountType accountType;
  final String currency;
  final String? icon;
  final String? colorHex;
  final bool isArchived;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
}
