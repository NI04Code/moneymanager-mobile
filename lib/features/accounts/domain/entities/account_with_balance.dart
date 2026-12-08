import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';

/// Account paired with its live cash balance and (for brokerage accounts)
/// current invested market value & cost basis in native currency minor units.
class AccountWithBalance {
  const AccountWithBalance({
    required this.account,
    required this.cashBalanceMinor,
    this.investedAssetsMinor = 0,
    this.investedCostBasisMinor = 0,
  });

  final Account account;
  final int cashBalanceMinor;
  final int investedAssetsMinor;
  final int investedCostBasisMinor;

  int get totalValueMinor => cashBalanceMinor + investedAssetsMinor;
}
