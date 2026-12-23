import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/datasources/account_dao.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_deletion.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account_with_balance.dart';
import 'package:moneymanager_mobile/features/accounts/domain/repositories/account_repository.dart';

class AccountRepositoryImpl implements AccountRepository {
  AccountRepositoryImpl(this._dao, this._ids);

  final AccountDao _dao;
  final IdGenerator _ids;

  @override
  Stream<List<AccountWithBalance>> watchAccountsWithBalances({
    bool includeArchived = false,
  }) {
    return _dao
        .watchAccountsWithBalances(includeArchived: includeArchived)
        .map(
          (rows) => rows
              .map(
                (r) => AccountWithBalance(
                  account: _mapRow(r.account),
                  cashBalanceMinor: r.cashBalanceMinor,
                  investedAssetsMinor: r.investedAssetsMinor,
                  investedCostBasisMinor: r.investedCostBasisMinor,
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<Result<Account?, Failure>> getById(String id) async {
    try {
      final row = await _dao.getById(id);
      return Success(row == null ? null : _mapRow(row));
    } catch (e) {
      return Err(DatabaseFailure('Failed to load account: $e', cause: e));
    }
  }

  @override
  Future<Result<Account, Failure>> createAccount({
    required String name,
    required AccountType accountType,
    AccountSubtype subtype = AccountSubtype.other,
    required String currency,
    String? icon,
    String? colorHex,
    int sortOrder = 0,
  }) async {
    final trimmedName = name.trim();
    final normalizedCurrency = currency.trim().toUpperCase();
    if (trimmedName.isEmpty) {
      return const Err(ValidationFailure('Account name cannot be empty.'));
    }
    if (trimmedName.length > 20) {
      return const Err(
        ValidationFailure('Account name cannot exceed 20 characters.'),
      );
    }
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(normalizedCurrency)) {
      return const Err(
        ValidationFailure(
          'Currency must be a valid 3-letter ISO code (e.g. IDR, USD).',
        ),
      );
    }

    try {
      final now = DateTime.now().toUtc();
      final id = _ids.nextId();
      await _dao.insertAccount(
        AccountsCompanion.insert(
          id: id,
          name: trimmedName,
          accountType: accountType.dbValue,
          subtype: Value(subtype.dbValue),
          currency: normalizedCurrency,
          icon: Value(icon),
          colorHex: Value(colorHex),
          sortOrder: Value(sortOrder),
          createdAt: now,
          updatedAt: now,
        ),
      );
      final inserted = await _dao.getById(id);
      return Success(_mapRow(inserted!));
    } catch (e) {
      return Err(DatabaseFailure('Failed to create account: $e', cause: e));
    }
  }

  @override
  Future<Result<Account, Failure>> updateAccount({
    required String id,
    String? name,
    AccountType? accountType,
    AccountSubtype? subtype,
    String? currency,
    String? icon,
    String? colorHex,
    int? sortOrder,
  }) async {
    final trimmedName = name?.trim();
    if (trimmedName != null && trimmedName.isEmpty) {
      return const Err(ValidationFailure('Account name cannot be empty.'));
    }
    if (trimmedName != null && trimmedName.length > 20) {
      return const Err(
        ValidationFailure('Account name cannot exceed 20 characters.'),
      );
    }
    final normalizedCurrency = currency?.trim().toUpperCase();
    if (normalizedCurrency != null &&
        !RegExp(r'^[A-Z]{3}$').hasMatch(normalizedCurrency)) {
      return const Err(
        ValidationFailure(
          'Currency must be a valid 3-letter ISO code (e.g. IDR, USD).',
        ),
      );
    }
    try {
      final existing = await _dao.getById(id);
      if (existing == null) {
        return Err(NotFoundFailure('Account "$id" not found.'));
      }
      final changingType =
          accountType != null && accountType.dbValue != existing.accountType;
      final changingCurrency =
          normalizedCurrency != null && normalizedCurrency != existing.currency;
      if (changingType || changingCurrency) {
        final impact = await _dao.inspectAccountDeletionImpact(id);
        final isEmpty = impact.ledgerEntryCount == 0 &&
            impact.positionRowCount == 0 &&
            impact.tradeRecordCount == 0;
        if (!isEmpty) {
          return const Err(
            ValidationFailure(
              'Cannot change account type or currency once transactions or positions exist.',
            ),
          );
        }
      }
      await _dao.updateAccountById(
        id,
        AccountsCompanion(
          name: name == null ? const Value.absent() : Value(name.trim()),
          accountType: accountType == null
              ? const Value.absent()
              : Value(accountType.dbValue),
          subtype: subtype == null
              ? const Value.absent()
              : Value(subtype.dbValue),
          currency: normalizedCurrency == null
              ? const Value.absent()
              : Value(normalizedCurrency),
          icon: icon == null ? const Value.absent() : Value(icon),
          colorHex: colorHex == null ? const Value.absent() : Value(colorHex),
          sortOrder:
              sortOrder == null ? const Value.absent() : Value(sortOrder),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
      final updated = await _dao.getById(id);
      return Success(_mapRow(updated!));
    } catch (e) {
      return Err(DatabaseFailure('Failed to update account: $e', cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> setArchived({
    required String id,
    required bool isArchived,
  }) async {
    try {
      final count = await _dao.updateAccountById(
        id,
        AccountsCompanion(
          isArchived: Value(isArchived),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
      if (count == 0) {
        return Err(NotFoundFailure('Account "$id" not found.'));
      }
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure('Failed to archive account: $e', cause: e));
    }
  }

  @override
  Future<Result<AccountDeletionImpact, Failure>> inspectDeletionImpact(
    String id,
  ) async {
    try {
      final existing = await _dao.getById(id);
      if (existing == null) {
        return Err(NotFoundFailure('Account "$id" not found.'));
      }
      final raw = await _dao.inspectAccountDeletionImpact(id);
      return Success(
        AccountDeletionImpact(
          accountId: id,
          cashBalanceMinor: raw.cashBalanceMinor,
          ledgerEntryCount: raw.ledgerEntryCount,
          transactionCount: raw.transactionCount,
          crossAccountTransferCount: raw.crossAccountTransferCount,
          openPositionCount: raw.openPositionCount,
          positionRowCount: raw.positionRowCount,
          tradeRecordCount: raw.tradeRecordCount,
          recurringStepCount: raw.recurringStepCount,
        ),
      );
    } catch (e) {
      return Err(
        DatabaseFailure('Failed to inspect account usage: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<int, Failure>> archiveAccount(String id) async {
    try {
      final existing = await _dao.getById(id);
      if (existing == null) {
        return Err(NotFoundFailure('Account "$id" not found.'));
      }
      final impact = await _dao.inspectAccountDeletionImpact(id);
      if (impact.openPositionCount > 0) {
        return const Err(
          ValidationFailure(
            'Sell or move all open asset holdings before archiving this account.',
          ),
        );
      }
      if (impact.cashBalanceMinor != 0) {
        return const Err(
          ValidationFailure(
            'Transfer or zero out the remaining cash balance before archiving this account.',
          ),
        );
      }
      final paused = await _dao.archiveAccountAtomically(id);
      return Success(paused);
    } catch (e) {
      return Err(DatabaseFailure('Failed to archive account: $e', cause: e));
    }
  }

  @override
  Future<Result<int, Failure>> deleteAccount({
    required String id,
    bool deleteHistory = false,
  }) async {
    try {
      final existing = await _dao.getById(id);
      if (existing == null) {
        return Err(NotFoundFailure('Account "$id" not found.'));
      }
      final impact = await _dao.inspectAccountDeletionImpact(id);
      final isEmpty = impact.ledgerEntryCount == 0 &&
          impact.positionRowCount == 0 &&
          impact.tradeRecordCount == 0;
      if (!deleteHistory && !isEmpty) {
        return const Err(
          ValidationFailure(
            'Account has recorded transactions or positions. Archive it or confirm deleting its history.',
          ),
        );
      }
      final paused = await _dao.deleteAccountAtomically(
        id: id,
        deleteHistory: deleteHistory,
      );
      return Success(paused);
    } catch (e) {
      return Err(DatabaseFailure('Failed to delete account: $e', cause: e));
    }
  }

  Account _mapRow(AccountRow row) {
    return Account(
      id: row.id,
      name: row.name,
      accountType: AccountType.fromDb(row.accountType),
      subtype: AccountSubtype.fromDb(row.subtype),
      currency: row.currency,
      icon: row.icon,
      colorHex: row.colorHex,
      isArchived: row.isArchived,
      sortOrder: row.sortOrder,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }
}
