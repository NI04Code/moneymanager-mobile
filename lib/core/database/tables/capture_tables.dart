import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/converters/epoch_millis_converter.dart';
import 'package:moneymanager_mobile/core/database/tables/accounts_table.dart';
import 'package:moneymanager_mobile/core/database/tables/categories_table.dart';
import 'package:moneymanager_mobile/core/database/tables/transactions_table.dart';

/// Maps notification source apps / package names / text aliases to an [Accounts]
/// record so e-wallet and e-banking alerts resolve cleanly even when app names
/// differ from user account names.
@DataClassName('CaptureAccountRuleRow')
class CaptureAccountRules extends Table {
  @override
  String get tableName => 'capture_account_rules';

  TextColumn get id => text()();
  TextColumn get aliasPattern => text().withLength(min: 1, max: 120)();

  /// One of: 'any', 'package', 'text'.
  TextColumn get matchTarget => text().withDefault(const Constant('any'))();

  TextColumn get accountId => text()
      .references(Accounts, #id, onDelete: KeyAction.cascade)();

  IntColumn get priority => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get createdAt => integer().map(const EpochMillisConverter())();
  IntColumn get updatedAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        "CHECK (match_target IN ('any', 'package', 'text'))",
        'CHECK (length(trim(alias_pattern)) >= 1)',
      ];
}

/// Maps merchant or description keywords (e.g. 'grabfood') to custom user
/// [Categories] (e.g. 'Jajan').
@DataClassName('CaptureCategoryRuleRow')
class CaptureCategoryRules extends Table {
  @override
  String get tableName => 'capture_category_rules';

  TextColumn get id => text()();
  TextColumn get keywordPattern => text().withLength(min: 1, max: 120)();

  TextColumn get categoryId => text()
      .references(Categories, #id, onDelete: KeyAction.cascade)();

  IntColumn get priority => integer().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get createdAt => integer().map(const EpochMillisConverter())();
  IntColumn get updatedAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        'CHECK (length(trim(keyword_pattern)) >= 1)',
      ];
}

/// Local review/audit queue of parsed Android notifications, pasted alerts, and
/// shared texts awaiting confirmation or already posted to [Transactions].
@DataClassName('CapturedNotificationRow')
class CapturedNotifications extends Table {
  @override
  String get tableName => 'captured_notifications';

  TextColumn get id => text()();

  /// One of: 'android_notification', 'paste', 'share'.
  TextColumn get sourceType => text()();

  TextColumn get packageName => text().nullable()();
  TextColumn get appTitle => text().nullable()();
  TextColumn get rawText => text()();

  /// One of: 'withdrawal', 'deposit', 'top_up', 'account_transfer'.
  TextColumn get detectedTxType => text()();

  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().withLength(min: 3, max: 6)();
  TextColumn get merchant => text().withDefault(const Constant(''))();

  TextColumn get matchedAccountId => text()
      .nullable()
      .references(Accounts, #id, onDelete: KeyAction.setNull)();

  TextColumn get matchedCategoryId => text()
      .nullable()
      .references(Categories, #id, onDelete: KeyAction.setNull)();

  TextColumn get fromAccountId => text()
      .nullable()
      .references(Accounts, #id, onDelete: KeyAction.setNull)();

  /// One of: 'pending', 'posted', 'ignored'.
  TextColumn get status => text().withDefault(const Constant('pending'))();

  TextColumn get postedTransactionId => text()
      .nullable()
      .references(Transactions, #id, onDelete: KeyAction.setNull)();

  TextColumn get dedupKey => text().nullable()();
  IntColumn get receivedAt => integer().map(const EpochMillisConverter())();
  IntColumn get createdAt => integer().map(const EpochMillisConverter())();
  IntColumn get updatedAt => integer().map(const EpochMillisConverter())();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
        "CHECK (source_type IN ('android_notification', 'paste', 'share'))",
        "CHECK (detected_tx_type IN ('withdrawal', 'deposit', 'top_up', 'account_transfer'))",
        'CHECK (amount_minor > 0)',
        'CHECK (length(trim(currency)) >= 3)',
        "CHECK (status IN ('pending', 'posted', 'ignored'))",
      ];
}
