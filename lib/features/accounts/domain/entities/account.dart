enum AccountType {
  daily('daily'),
  investment('investment');

  const AccountType(this.dbValue);
  final String dbValue;

  static AccountType fromDb(String value) {
    return AccountType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => throw ArgumentError('Unknown AccountType: $value'),
    );
  }
}

/// Descriptive account classification used for icons/labels and matching
/// incoming banking / e-wallet notifications to local accounts.
enum AccountSubtype {
  bank('bank', 'Bank Account'),
  eWallet('e_wallet', 'E-Wallet'),
  creditCard('credit_card', 'Credit Card'),
  cash('cash', 'Cash'),
  brokerage('brokerage', 'Brokerage'),
  other('other', 'Other');

  const AccountSubtype(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static AccountSubtype fromDb(String? value) {
    final normalized = (value ?? '').trim().toLowerCase();
    return AccountSubtype.values.firstWhere(
      (e) => e.dbValue == normalized,
      orElse: () => AccountSubtype.other,
    );
  }
}

/// Pure-Dart domain entity representing a cash container ("where money is").
class Account {
  const Account({
    required this.id,
    required this.name,
    required this.accountType,
    this.subtype = AccountSubtype.other,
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
  final AccountSubtype subtype;
  final String currency;
  final String? icon;
  final String? colorHex;
  final bool isArchived;
  final int sortOrder;
  final DateTime createdAt;
  final DateTime updatedAt;
}
