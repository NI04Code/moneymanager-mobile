// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'segregated_analytics_dao.dart';

// ignore_for_file: type=lint
mixin _$SegregatedAnalyticsDaoMixin on DatabaseAccessor<AppDatabase> {
  $AccountsTable get accounts => attachedDatabase.accounts;
  $CategoriesTable get categories => attachedDatabase.categories;
  $TransactionsTable get transactions => attachedDatabase.transactions;
  $LedgerEntriesTable get ledgerEntries => attachedDatabase.ledgerEntries;
  $AssetLotsOrPositionsTable get assetLotsOrPositions =>
      attachedDatabase.assetLotsOrPositions;
  $AssetsTable get assets => attachedDatabase.assets;
  $FxRatesTable get fxRates => attachedDatabase.fxRates;
  SegregatedAnalyticsDaoManager get managers =>
      SegregatedAnalyticsDaoManager(this);
}

class SegregatedAnalyticsDaoManager {
  final _$SegregatedAnalyticsDaoMixin _db;
  SegregatedAnalyticsDaoManager(this._db);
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
  $$AssetsTableTableManager get assets =>
      $$AssetsTableTableManager(_db.attachedDatabase, _db.assets);
  $$FxRatesTableTableManager get fxRates =>
      $$FxRatesTableTableManager(_db.attachedDatabase, _db.fxRates);
}
