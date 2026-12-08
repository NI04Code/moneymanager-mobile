// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_dao.dart';

// ignore_for_file: type=lint
mixin _$CategoryDaoMixin on DatabaseAccessor<AppDatabase> {
  $AccountsTable get accounts => attachedDatabase.accounts;
  $CategoriesTable get categories => attachedDatabase.categories;
  $TransactionsTable get transactions => attachedDatabase.transactions;
  $LedgerEntriesTable get ledgerEntries => attachedDatabase.ledgerEntries;
  $AssetLotsOrPositionsTable get assetLotsOrPositions =>
      attachedDatabase.assetLotsOrPositions;
  $AssetTradeRecordsTable get assetTradeRecords =>
      attachedDatabase.assetTradeRecords;
  $AssetsTable get assets => attachedDatabase.assets;
  $FxRatesTable get fxRates => attachedDatabase.fxRates;
  $SplitTemplateItemsTable get splitTemplateItems =>
      attachedDatabase.splitTemplateItems;
  CategoryDaoManager get managers => CategoryDaoManager(this);
}

class CategoryDaoManager {
  final _$CategoryDaoMixin _db;
  CategoryDaoManager(this._db);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db.attachedDatabase, _db.accounts);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db.attachedDatabase, _db.transactions);
  $$LedgerEntriesTableTableManager get ledgerEntries =>
      $$LedgerEntriesTableTableManager(_db.attachedDatabase, _db.ledgerEntries);
  $$AssetLotsOrPositionsTableTableManager get assetLotsOrPositions =>
      $$AssetLotsOrPositionsTableTableManager(
          _db.attachedDatabase, _db.assetLotsOrPositions);
  $$AssetTradeRecordsTableTableManager get assetTradeRecords =>
      $$AssetTradeRecordsTableTableManager(
          _db.attachedDatabase, _db.assetTradeRecords);
  $$AssetsTableTableManager get assets =>
      $$AssetsTableTableManager(_db.attachedDatabase, _db.assets);
  $$FxRatesTableTableManager get fxRates =>
      $$FxRatesTableTableManager(_db.attachedDatabase, _db.fxRates);
  $$SplitTemplateItemsTableTableManager get splitTemplateItems =>
      $$SplitTemplateItemsTableTableManager(
          _db.attachedDatabase, _db.splitTemplateItems);
}
