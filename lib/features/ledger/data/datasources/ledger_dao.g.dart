// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'ledger_dao.dart';

// ignore_for_file: type=lint
mixin _$LedgerDaoMixin on DatabaseAccessor<AppDatabase> {
  $TransactionsTable get transactions => attachedDatabase.transactions;
  $LedgerEntriesTable get ledgerEntries => attachedDatabase.ledgerEntries;
  $AccountsTable get accounts => attachedDatabase.accounts;
  $CategoriesTable get categories => attachedDatabase.categories;
  $AssetsTable get assets => attachedDatabase.assets;
  $AssetLotsOrPositionsTable get assetLotsOrPositions =>
      attachedDatabase.assetLotsOrPositions;
  $AssetTradeRecordsTable get assetTradeRecords =>
      attachedDatabase.assetTradeRecords;
  $FxRatesTable get fxRates => attachedDatabase.fxRates;
  $SplitTemplatesTable get splitTemplates => attachedDatabase.splitTemplates;
  $SplitTemplateItemsTable get splitTemplateItems =>
      attachedDatabase.splitTemplateItems;
  $AppSettingsTable get appSettings => attachedDatabase.appSettings;
  LedgerDaoManager get managers => LedgerDaoManager(this);
}

class LedgerDaoManager {
  final _$LedgerDaoMixin _db;
  LedgerDaoManager(this._db);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db.attachedDatabase, _db.transactions);
  $$LedgerEntriesTableTableManager get ledgerEntries =>
      $$LedgerEntriesTableTableManager(_db.attachedDatabase, _db.ledgerEntries);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db.attachedDatabase, _db.accounts);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$AssetsTableTableManager get assets =>
      $$AssetsTableTableManager(_db.attachedDatabase, _db.assets);
  $$AssetLotsOrPositionsTableTableManager get assetLotsOrPositions =>
      $$AssetLotsOrPositionsTableTableManager(
          _db.attachedDatabase, _db.assetLotsOrPositions);
  $$AssetTradeRecordsTableTableManager get assetTradeRecords =>
      $$AssetTradeRecordsTableTableManager(
          _db.attachedDatabase, _db.assetTradeRecords);
  $$FxRatesTableTableManager get fxRates =>
      $$FxRatesTableTableManager(_db.attachedDatabase, _db.fxRates);
  $$SplitTemplatesTableTableManager get splitTemplates =>
      $$SplitTemplatesTableTableManager(
          _db.attachedDatabase, _db.splitTemplates);
  $$SplitTemplateItemsTableTableManager get splitTemplateItems =>
      $$SplitTemplateItemsTableTableManager(
          _db.attachedDatabase, _db.splitTemplateItems);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db.attachedDatabase, _db.appSettings);
}
