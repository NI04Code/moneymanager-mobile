// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'auto_capture_dao.dart';

// ignore_for_file: type=lint
mixin _$AutoCaptureDaoMixin on DatabaseAccessor<AppDatabase> {
  $CaptureAccountRulesTable get captureAccountRules =>
      attachedDatabase.captureAccountRules;
  $CaptureCategoryRulesTable get captureCategoryRules =>
      attachedDatabase.captureCategoryRules;
  $CapturedNotificationsTable get capturedNotifications =>
      attachedDatabase.capturedNotifications;
  $AccountsTable get accounts => attachedDatabase.accounts;
  $CategoriesTable get categories => attachedDatabase.categories;
  $TransactionsTable get transactions => attachedDatabase.transactions;
  AutoCaptureDaoManager get managers => AutoCaptureDaoManager(this);
}

class AutoCaptureDaoManager {
  final _$AutoCaptureDaoMixin _db;
  AutoCaptureDaoManager(this._db);
  $$CaptureAccountRulesTableTableManager get captureAccountRules =>
      $$CaptureAccountRulesTableTableManager(
          _db.attachedDatabase, _db.captureAccountRules);
  $$CaptureCategoryRulesTableTableManager get captureCategoryRules =>
      $$CaptureCategoryRulesTableTableManager(
          _db.attachedDatabase, _db.captureCategoryRules);
  $$CapturedNotificationsTableTableManager get capturedNotifications =>
      $$CapturedNotificationsTableTableManager(
          _db.attachedDatabase, _db.capturedNotifications);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db.attachedDatabase, _db.accounts);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db.attachedDatabase, _db.transactions);
}
