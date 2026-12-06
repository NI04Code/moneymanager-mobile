// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'market_cache_dao.dart';

// ignore_for_file: type=lint
mixin _$MarketCacheDaoMixin on DatabaseAccessor<AppDatabase> {
  $AssetsTable get assets => attachedDatabase.assets;
  $FxRatesTable get fxRates => attachedDatabase.fxRates;
  $AccountsTable get accounts => attachedDatabase.accounts;
  $AppSettingsTable get appSettings => attachedDatabase.appSettings;
  MarketCacheDaoManager get managers => MarketCacheDaoManager(this);
}

class MarketCacheDaoManager {
  final _$MarketCacheDaoMixin _db;
  MarketCacheDaoManager(this._db);
  $$AssetsTableTableManager get assets =>
      $$AssetsTableTableManager(_db.attachedDatabase, _db.assets);
  $$FxRatesTableTableManager get fxRates =>
      $$FxRatesTableTableManager(_db.attachedDatabase, _db.fxRates);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db.attachedDatabase, _db.accounts);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db.attachedDatabase, _db.appSettings);
}
