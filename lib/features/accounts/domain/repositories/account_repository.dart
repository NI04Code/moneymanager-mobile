import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';

/// Domain contract for managing cash containers ("where money lives").
abstract interface class AccountRepository {
  Stream<List<AccountWithBalance>> watchAccountsWithBalances({
    bool includeArchived = false,
  });

  Future<Result<Account?, Failure>> getById(String id);

  Future<Result<Account, Failure>> createAccount({
    required String name,
    required AccountType accountType,
    required String currency,
    String? icon,
    String? colorHex,
    int sortOrder = 0,
  });

  Future<Result<Account, Failure>> updateAccount({
    required String id,
    String? name,
    AccountType? accountType,
    String? icon,
    String? colorHex,
    int? sortOrder,
  });

  Future<Result<void, Failure>> setArchived({
    required String id,
    required bool isArchived,
  });
}
