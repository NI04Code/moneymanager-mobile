// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'investment_dao.dart';

// ignore_for_file: type=lint
mixin _$InvestmentDaoMixin on DatabaseAccessor<AppDatabase> {
  $AssetsTable get assets => attachedDatabase.assets;
  $AssetLotsOrPositionsTable get assetLotsOrPositions =>
      attachedDatabase.assetLotsOrPositions;
  $AssetTradeRecordsTable get assetTradeRecords =>
      attachedDatabase.assetTradeRecords;
  $AccountsTable get accounts => attachedDatabase.accounts;
  $CategoriesTable get categories => attachedDatabase.categories;
  $LedgerEntriesTable get ledgerEntries => attachedDatabase.ledgerEntries;
  $FxRatesTable get fxRates => attachedDatabase.fxRates;
  InvestmentDaoManager get managers => InvestmentDaoManager(this);
}

class InvestmentDaoManager {
  final _$InvestmentDaoMixin _db;
  InvestmentDaoManager(this._db);
  $$AssetsTableTableManager get assets =>
      $$AssetsTableTableManager(_db.attachedDatabase, _db.assets);
  $$AssetLotsOrPositionsTableTableManager get assetLotsOrPositions =>
      $$AssetLotsOrPositionsTableTableManager(
          _db.attachedDatabase, _db.assetLotsOrPositions);
  $$AssetTradeRecordsTableTableManager get assetTradeRecords =>
      $$AssetTradeRecordsTableTableManager(
          _db.attachedDatabase, _db.assetTradeRecords);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db.attachedDatabase, _db.accounts);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$LedgerEntriesTableTableManager get ledgerEntries =>
      $$LedgerEntriesTableTableManager(_db.attachedDatabase, _db.ledgerEntries);
  $$FxRatesTableTableManager get fxRates =>
      $$FxRatesTableTableManager(_db.attachedDatabase, _db.fxRates);
}
