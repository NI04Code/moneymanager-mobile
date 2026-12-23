import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/database/tables/accounts_table.dart';
import 'package:moneymanager_mobile/core/database/tables/capture_tables.dart';
import 'package:moneymanager_mobile/core/database/tables/categories_table.dart';
import 'package:moneymanager_mobile/core/database/tables/transactions_table.dart';

part 'auto_capture_dao.g.dart';

@DriftAccessor(
  tables: [
    CaptureAccountRules,
    CaptureCategoryRules,
    CapturedNotifications,
    Accounts,
    Categories,
    Transactions,
  ],
)
class AutoCaptureDao extends DatabaseAccessor<AppDatabase>
    with _$AutoCaptureDaoMixin {
  AutoCaptureDao(super.attachedDatabase);

  Stream<List<CapturedNotificationRow>> watchPendingCaptures() {
    return (select(capturedNotifications)
          ..where((t) => t.status.equals('pending'))
          ..orderBy([
            (t) => OrderingTerm.desc(t.receivedAt),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .watch();
  }

  Stream<int> watchPendingCaptureCount() {
    return customSelect(
      "SELECT COUNT(*) AS cnt FROM captured_notifications WHERE status = 'pending';",
      readsFrom: {capturedNotifications},
    ).watchSingle().map((row) => row.read<int>('cnt'));
  }

  Stream<List<CaptureAccountRuleRow>> watchAccountRules() {
    return (select(captureAccountRules)
          ..orderBy([
            (t) => OrderingTerm.desc(t.priority),
            (t) => OrderingTerm.asc(t.aliasPattern),
          ]))
        .watch();
  }

  Stream<List<CaptureCategoryRuleRow>> watchCategoryRules() {
    return (select(captureCategoryRules)
          ..orderBy([
            (t) => OrderingTerm.desc(t.priority),
            (t) => OrderingTerm.asc(t.keywordPattern),
          ]))
        .watch();
  }

  Future<List<CaptureAccountRuleRow>> listActiveAccountRules() {
    return (select(captureAccountRules)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm.desc(t.priority),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .get();
  }

  Future<List<CaptureCategoryRuleRow>> listActiveCategoryRules() {
    return (select(captureCategoryRules)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm.desc(t.priority),
            (t) => OrderingTerm.desc(t.createdAt),
          ]))
        .get();
  }

  Future<void> upsertAccountRule(CaptureAccountRulesCompanion entry) {
    return into(captureAccountRules).insertOnConflictUpdate(entry);
  }

  Future<int> deleteAccountRuleById(String id) {
    return (delete(captureAccountRules)..where((t) => t.id.equals(id))).go();
  }

  Future<void> upsertCategoryRule(CaptureCategoryRulesCompanion entry) {
    return into(captureCategoryRules).insertOnConflictUpdate(entry);
  }

  Future<int> deleteCategoryRuleById(String id) {
    return (delete(captureCategoryRules)..where((t) => t.id.equals(id))).go();
  }

  Future<bool> existsRecentDuplicate({
    required String dedupKey,
    required DateTime windowStartUtc,
  }) async {
    final row = await (select(capturedNotifications)
          ..where(
            (t) =>
                t.dedupKey.equals(dedupKey) &
                t.receivedAt.isBiggerOrEqualValue(
                  windowStartUtc.millisecondsSinceEpoch,
                ) &
                t.status.isNotIn(const ['ignored']),
          )
          ..limit(1))
        .getSingleOrNull();
    return row != null;
  }

  Future<List<CapturedNotificationRow>> listRecentByAmount({
    required int amountMinor,
    required String currency,
    required DateTime windowStartUtc,
  }) {
    return (select(capturedNotifications)
          ..where(
            (t) =>
                t.amountMinor.equals(amountMinor) &
                t.currency.equals(currency.toUpperCase()) &
                t.receivedAt.isBiggerOrEqualValue(
                  windowStartUtc.millisecondsSinceEpoch,
                ) &
                t.status.isNotIn(const ['ignored']),
          )
          ..orderBy([(t) => OrderingTerm.desc(t.receivedAt)])
          ..limit(20))
        .get();
  }

  Future<void> insertCapturedNotification(
    CapturedNotificationsCompanion entry,
  ) {
    return into(capturedNotifications).insert(entry);
  }

  Future<CapturedNotificationRow?> getCapturedById(String id) {
    return (select(capturedNotifications)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<int> updateCapturedById(
    String id,
    CapturedNotificationsCompanion companion,
  ) {
    return (update(capturedNotifications)..where((t) => t.id.equals(id)))
        .write(companion);
  }
}
