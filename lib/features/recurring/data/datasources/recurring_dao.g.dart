// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'recurring_dao.dart';

// ignore_for_file: type=lint
mixin _$RecurringDaoMixin on DatabaseAccessor<AppDatabase> {
  $RecurringWorkflowsTable get recurringWorkflows =>
      attachedDatabase.recurringWorkflows;
  $RecurringWorkflowStepsTable get recurringWorkflowSteps =>
      attachedDatabase.recurringWorkflowSteps;
  $AccountsTable get accounts => attachedDatabase.accounts;
  $AssetsTable get assets => attachedDatabase.assets;
  RecurringDaoManager get managers => RecurringDaoManager(this);
}

class RecurringDaoManager {
  final _$RecurringDaoMixin _db;
  RecurringDaoManager(this._db);
  $$RecurringWorkflowsTableTableManager get recurringWorkflows =>
      $$RecurringWorkflowsTableTableManager(
          _db.attachedDatabase, _db.recurringWorkflows);
  $$RecurringWorkflowStepsTableTableManager get recurringWorkflowSteps =>
      $$RecurringWorkflowStepsTableTableManager(
          _db.attachedDatabase, _db.recurringWorkflowSteps);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db.attachedDatabase, _db.accounts);
  $$AssetsTableTableManager get assets =>
      $$AssetsTableTableManager(_db.attachedDatabase, _db.assets);
}
