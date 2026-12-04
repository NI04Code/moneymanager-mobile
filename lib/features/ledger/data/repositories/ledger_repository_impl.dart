import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/ledger/data/datasources/ledger_dao.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/cash_flow_summary.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/split_template.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';

class LedgerRepositoryImpl implements LedgerRepository {
  LedgerRepositoryImpl(this._dao, this._ids);

  final LedgerDao _dao;
  final IdGenerator _ids;

  @override
  Future<Result<LedgerTransaction, Failure>> recordDeposit(
    RecordDepositCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertDeposit(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> recordWithdrawal(
    RecordWithdrawalCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertWithdrawal(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> recordAccountTransfer(
    RecordAccountTransferCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertAccountTransfer(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> recordCategoryReallocation(
    RecordCategoryReallocationCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertCategoryReallocation(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> recordAssetBuy(
    RecordAssetBuyCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertAssetBuy(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> recordAssetSell(
    RecordAssetSellCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertAssetSell(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction, Failure>> recordDividend(
    RecordDividendCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertDividend(command, _ids);
      return _mapBundle(bundle);
    });
  }

  @override
  Future<Result<LedgerTransaction?, Failure>> recordBalanceAdjustment(
    RecordBalanceAdjustmentCommand command,
  ) {
    return _guard(() async {
      final bundle = await _dao.insertBalanceAdjustment(command, _ids);
      return bundle == null ? null : _mapBundle(bundle);
    });
  }

  @override
  Future<Result<int, Failure>> getAccountCategoryCashBalanceMinor({
    required String accountId,
    required String categoryId,
  }) {
    return _guard(
      () => _dao.getAccountCategoryCashBalanceMinor(
        accountId: accountId,
        categoryId: categoryId,
      ),
    );
  }

  @override
  Stream<List<LedgerTransaction>> watchRecentTransactions({int limit = 50}) {
    return _dao
        .watchRecentTransactions(limit: limit)
        .map((bundles) => bundles.map(_mapBundle).toList(growable: false));
  }

  @override
  Stream<CashFlowSummary> watchCashFlowSummary({
    required DateTime from,
    required DateTime to,
    required String baseCurrency,
  }) {
    final normalizedBase = baseCurrency.trim().toUpperCase();
    return _dao
        .watchCashFlowTotals(
          from: from,
          to: to,
          baseCurrency: normalizedBase,
        )
        .map(
          (totals) => CashFlowSummary(
            baseCurrency: normalizedBase,
            totalInflowMinor: totals.inflowMinor,
            totalOutflowMinor: totals.outflowMinor,
          ),
        );
  }

  @override
  Stream<List<SplitTemplate>> watchSplitTemplates({bool activeOnly = true}) {
    return _dao.watchSplitTemplates(activeOnly: activeOnly).map(
          (list) => list
              .map(
                (pair) => SplitTemplate(
                  id: pair.template.id,
                  name: pair.template.name,
                  defaultAccountId: pair.template.defaultAccountId,
                  isActive: pair.template.isActive,
                  items: pair.items
                      .map(
                        (i) => SplitTemplateItem(
                          id: i.id,
                          templateId: i.templateId,
                          categoryId: i.categoryId,
                          allocationBps: i.allocationBps,
                          sortOrder: i.sortOrder,
                        ),
                      )
                      .toList(growable: false),
                  createdAt: pair.template.createdAt,
                  updatedAt: pair.template.updatedAt,
                ),
              )
              .toList(growable: false),
        );
  }

  @override
  Future<Result<SplitTemplate?, Failure>> getSplitTemplateById(String id) {
    return _guard(() async {
      final pair = await _dao.getSplitTemplateById(id);
      if (pair == null) return null;
      return SplitTemplate(
        id: pair.template.id,
        name: pair.template.name,
        defaultAccountId: pair.template.defaultAccountId,
        isActive: pair.template.isActive,
        items: pair.items
            .map(
              (i) => SplitTemplateItem(
                id: i.id,
                templateId: i.templateId,
                categoryId: i.categoryId,
                allocationBps: i.allocationBps,
                sortOrder: i.sortOrder,
              ),
            )
            .toList(growable: false),
        createdAt: pair.template.createdAt,
        updatedAt: pair.template.updatedAt,
      );
    });
  }

  @override
  Future<Result<SplitTemplate, Failure>> saveSplitTemplate({
    String? id,
    required String name,
    String? defaultAccountId,
    required List<SplitTemplateItemInput> items,
  }) {
    return _guard(() async {
      final trimmedName = name.trim();
      if (trimmedName.isEmpty) {
        throw const LedgerFailureException(
          ValidationFailure('Split template name cannot be empty.'),
        );
      }
      final pair = await _dao.upsertSplitTemplate(
        id: id,
        name: trimmedName,
        defaultAccountId: defaultAccountId,
        items: items
            .map(
              (i) => (
                categoryId: i.categoryId,
                allocationBps: i.allocationBps,
                sortOrder: i.sortOrder,
              ),
            )
            .toList(growable: false),
        ids: _ids,
      );
      return SplitTemplate(
        id: pair.template.id,
        name: pair.template.name,
        defaultAccountId: pair.template.defaultAccountId,
        isActive: pair.template.isActive,
        items: pair.items
            .map(
              (i) => SplitTemplateItem(
                id: i.id,
                templateId: i.templateId,
                categoryId: i.categoryId,
                allocationBps: i.allocationBps,
                sortOrder: i.sortOrder,
              ),
            )
            .toList(growable: false),
        createdAt: pair.template.createdAt,
        updatedAt: pair.template.updatedAt,
      );
    });
  }

  Future<Result<T, Failure>> _guard<T>(Future<T> Function() action) async {
    try {
      final value = await action();
      return Success(value);
    } on LedgerFailureException catch (e) {
      return Err(e.failure);
    } catch (e) {
      return Err(DatabaseFailure('Ledger write failed: $e', cause: e));
    }
  }

  LedgerTransaction _mapBundle(PersistedTransactionBundle bundle) {
    final tx = bundle.transaction;
    return LedgerTransaction(
      id: tx.id,
      txType: TransactionType.fromDb(tx.txType),
      occurredAt: tx.occurredAt,
      description: tx.description,
      note: tx.note,
      baseCurrency: tx.baseCurrency,
      txCurrency: tx.txCurrency,
      fxRateToBase: tx.fxRateToBase,
      externalRef: tx.externalRef,
      createdAt: tx.createdAt,
      entries: bundle.entries
          .map(
            (e) => LedgerEntry(
              id: e.id,
              transactionId: e.transactionId,
              accountId: e.accountId,
              categoryId: e.categoryId,
              entryRole: LedgerEntryRole.fromDb(e.entryRole),
              amountMinor: e.amountMinor,
              currency: e.currency,
              fxRateToBase: e.fxRateToBase,
              memo: e.memo,
              createdAt: e.createdAt,
            ),
          )
          .toList(growable: false),
    );
  }
}
