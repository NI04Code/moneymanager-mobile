import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/accounts/data/datasources/account_dao.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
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
    if (normalizedCurrency.length < 3) {
      return const Err(ValidationFailure('Currency must be an ISO code.'));
    }

    try {
      final now = DateTime.now().toUtc();
      final id = _ids.nextId();
      await _dao.insertAccount(
        AccountsCompanion.insert(
          id: id,
          name: trimmedName,
          accountType: accountType.dbValue,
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
    String? icon,
    String? colorHex,
    int? sortOrder,
  }) async {
    if (name != null && name.trim().isEmpty) {
      return const Err(ValidationFailure('Account name cannot be empty.'));
    }
    try {
      final existing = await _dao.getById(id);
      if (existing == null) {
        return Err(NotFoundFailure('Account "$id" not found.'));
      }
      await _dao.updateAccountById(
        id,
        AccountsCompanion(
          name: name == null ? const Value.absent() : Value(name.trim()),
          accountType: accountType == null
              ? const Value.absent()
              : Value(accountType.dbValue),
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

  Account _mapRow(AccountRow row) {
    return Account(
      id: row.id,
      name: row.name,
      accountType: AccountType.fromDb(row.accountType),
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
