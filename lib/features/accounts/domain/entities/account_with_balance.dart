import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';

/// Account paired with its live cash balance in native currency minor units.
class AccountWithBalance {
  const AccountWithBalance({
    required this.account,
    required this.cashBalanceMinor,
  });

  final Account account;
  final int cashBalanceMinor;
}
