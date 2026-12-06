// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_dao.dart';

// ignore_for_file: type=lint
mixin _$CategoryDaoMixin on DatabaseAccessor<AppDatabase> {
  $CategoriesTable get categories => attachedDatabase.categories;
  $LedgerEntriesTable get ledgerEntries => attachedDatabase.ledgerEntries;
  $AssetLotsOrPositionsTable get assetLotsOrPositions =>
      attachedDatabase.assetLotsOrPositions;
  $AssetsTable get assets => attachedDatabase.assets;
  $FxRatesTable get fxRates => attachedDatabase.fxRates;
  CategoryDaoManager get managers => CategoryDaoManager(this);
}

class CategoryDaoManager {
  final _$CategoryDaoMixin _db;
  CategoryDaoManager(this._db);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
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
