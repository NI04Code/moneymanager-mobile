import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_deletion.dart';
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
    AccountSubtype subtype = AccountSubtype.other,
    required String currency,
    String? icon,
    String? colorHex,
    int sortOrder = 0,
  });

  Future<Result<Account, Failure>> updateAccount({
    required String id,
    String? name,
    AccountType? accountType,
    AccountSubtype? subtype,
    String? currency,
    String? icon,
    String? colorHex,
    int? sortOrder,
  });

  Future<Result<void, Failure>> setArchived({
    required String id,
    required bool isArchived,
  });

  /// Inspects ledger entries, open holdings, transfers, and recurring rules tied to [id].
  Future<Result<AccountDeletionImpact, Failure>> inspectDeletionImpact(
    String id,
  );

  /// Archives an account after verifying `cashBalanceMinor == 0` and zero open
  /// holdings; pauses any active recurring workflows referencing [id] and
  /// returns the number of workflows paused.
  Future<Result<int, Failure>> archiveAccount(String id);

  /// Deletes [id]. When [deleteHistory] is false, requires the account to have
  /// zero ledger entries, positions, and trades; when true, atomically removes
  /// all dependent trades, positions, and touching transactions.
  /// Returns the number of recurring workflows paused.
  Future<Result<int, Failure>> deleteAccount({
    required String id,
    bool deleteHistory = false,
  });
}
