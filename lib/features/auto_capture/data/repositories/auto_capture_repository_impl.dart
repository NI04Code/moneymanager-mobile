import 'package:drift/drift.dart';
import 'package:moneymanager_mobile/core/database/app_database.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/utils/id_generator.dart';
import 'package:moneymanager_mobile/features/auto_capture/data/datasources/auto_capture_dao.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/repositories/auto_capture_repository.dart';

class AutoCaptureRepositoryImpl implements AutoCaptureRepository {
  AutoCaptureRepositoryImpl(this._dao, this._ids);

  final AutoCaptureDao _dao;
  final IdGenerator _ids;

  @override
  Stream<List<CapturedNotification>> watchPendingCaptures() {
    return _dao.watchPendingCaptures().map(
          (rows) => rows.map(_mapCapture).toList(growable: false),
        );
  }

  @override
  Stream<int> watchPendingCaptureCount() => _dao.watchPendingCaptureCount();

  @override
  Stream<List<CaptureAccountRule>> watchAccountRules() {
    return _dao.watchAccountRules().map(
          (rows) => rows.map(_mapAccountRule).toList(growable: false),
        );
  }

  @override
  Stream<List<CaptureCategoryRule>> watchCategoryRules() {
    return _dao.watchCategoryRules().map(
          (rows) => rows.map(_mapCategoryRule).toList(growable: false),
        );
  }

  @override
  Future<Result<List<CaptureAccountRule>, Failure>>
      listActiveAccountRules() async {
    try {
      final rows = await _dao.listActiveAccountRules();
      return Success(rows.map(_mapAccountRule).toList(growable: false));
    } catch (e) {
      return Err(DatabaseFailure('Failed to load account rules: $e', cause: e));
    }
  }

  @override
  Future<Result<List<CaptureCategoryRule>, Failure>>
      listActiveCategoryRules() async {
    try {
      final rows = await _dao.listActiveCategoryRules();
      return Success(rows.map(_mapCategoryRule).toList(growable: false));
    } catch (e) {
      return Err(
        DatabaseFailure('Failed to load category rules: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<CaptureAccountRule, Failure>> saveAccountRule({
    required String aliasPattern,
    required CaptureMatchTarget matchTarget,
    required String accountId,
    int priority = 0,
  }) async {
    final trimmed = aliasPattern.trim();
    if (trimmed.isEmpty || trimmed.length > 120) {
      return const Err(
        ValidationFailure('Alias pattern must be between 1 and 120 characters.'),
      );
    }
    try {
      final existing = (await _dao.listActiveAccountRules())
          .where(
            (r) =>
                r.aliasPattern.toLowerCase() == trimmed.toLowerCase() &&
                r.matchTarget == matchTarget.dbValue,
          )
          .firstOrNull;
      final now = DateTime.now().toUtc();
      final id = existing?.id ?? _ids.nextId();
      await _dao.upsertAccountRule(
        CaptureAccountRulesCompanion.insert(
          id: id,
          aliasPattern: trimmed,
          matchTarget: Value(matchTarget.dbValue),
          accountId: accountId,
          priority: Value(priority),
          isActive: const Value(true),
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
        ),
      );
      final saved = (await _dao.listActiveAccountRules())
          .firstWhere((r) => r.id == id);
      return Success(_mapAccountRule(saved));
    } catch (e) {
      return Err(DatabaseFailure('Failed to save account rule: $e', cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> deleteAccountRule(String id) async {
    try {
      await _dao.deleteAccountRuleById(id);
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure('Failed to delete account rule: $e', cause: e));
    }
  }

  @override
  Future<Result<CaptureCategoryRule, Failure>> saveCategoryRule({
    required String keywordPattern,
    required String categoryId,
    int priority = 0,
  }) async {
    final trimmed = keywordPattern.trim();
    if (trimmed.isEmpty || trimmed.length > 120) {
      return const Err(
        ValidationFailure(
          'Keyword pattern must be between 1 and 120 characters.',
        ),
      );
    }
    try {
      final existing = (await _dao.listActiveCategoryRules())
          .where((r) => r.keywordPattern.toLowerCase() == trimmed.toLowerCase())
          .firstOrNull;
      final now = DateTime.now().toUtc();
      final id = existing?.id ?? _ids.nextId();
      await _dao.upsertCategoryRule(
        CaptureCategoryRulesCompanion.insert(
          id: id,
          keywordPattern: trimmed,
          categoryId: categoryId,
          priority: Value(priority),
          isActive: const Value(true),
          createdAt: existing?.createdAt ?? now,
          updatedAt: now,
        ),
      );
      final saved = (await _dao.listActiveCategoryRules())
          .firstWhere((r) => r.id == id);
      return Success(_mapCategoryRule(saved));
    } catch (e) {
      return Err(DatabaseFailure('Failed to save category rule: $e', cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> deleteCategoryRule(String id) async {
    try {
      await _dao.deleteCategoryRuleById(id);
      return const Success(null);
    } catch (e) {
      return Err(
        DatabaseFailure('Failed to delete category rule: $e', cause: e),
      );
    }
  }

  @override
  Future<Result<bool, Failure>> existsRecentDuplicate({
    required String dedupKey,
    required DateTime windowStartUtc,
  }) async {
    try {
      final exists = await _dao.existsRecentDuplicate(
        dedupKey: dedupKey,
        windowStartUtc: windowStartUtc,
      );
      return Success(exists);
    } catch (e) {
      return Err(DatabaseFailure('Duplicate check failed: $e', cause: e));
    }
  }

  @override
  Future<Result<List<CapturedNotification>, Failure>> listRecentByAmount({
    required int amountMinor,
    required String currency,
    required DateTime windowStartUtc,
  }) async {
    try {
      final rows = await _dao.listRecentByAmount(
        amountMinor: amountMinor,
        currency: currency,
        windowStartUtc: windowStartUtc,
      );
      return Success(rows.map(_mapCapture).toList(growable: false));
    } catch (e) {
      return Err(DatabaseFailure('Failed to query recent captures: $e', cause: e));
    }
  }

  @override
  Future<Result<CapturedNotification, Failure>> enqueueCapture({
    required RawIncomingAlert raw,
    required ParsedAlertDraft parsed,
    CaptureStatus status = CaptureStatus.pending,
    String? postedTransactionId,
    String? fromAccountId,
  }) async {
    try {
      final now = DateTime.now().toUtc();
      final id = _ids.nextId();
      await _dao.insertCapturedNotification(
        CapturedNotificationsCompanion.insert(
          id: id,
          sourceType: parsed.sourceType.dbValue,
          packageName: Value(parsed.packageName),
          appTitle: Value(parsed.appTitle),
          rawText: parsed.rawText,
          detectedTxType: parsed.detectedTxType.dbValue,
          amountMinor: parsed.amountMinor,
          currency: parsed.currency,
          merchant: Value(parsed.merchant),
          matchedAccountId: Value(parsed.matchedAccountId),
          matchedCategoryId: Value(parsed.matchedCategoryId),
          fromAccountId: Value(fromAccountId),
          status: Value(status.dbValue),
          postedTransactionId: Value(postedTransactionId),
          dedupKey: Value(parsed.dedupKey),
          receivedAt: parsed.receivedAt,
          createdAt: now,
          updatedAt: now,
        ),
      );
      final row = await _dao.getCapturedById(id);
      return Success(_mapCapture(row!));
    } catch (e) {
      return Err(DatabaseFailure('Failed to save captured alert: $e', cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> markCapturePosted({
    required String captureId,
    required String transactionId,
    String? matchedAccountId,
    String? matchedCategoryId,
    String? fromAccountId,
    CapturedTxType? finalTxType,
  }) async {
    try {
      await _dao.updateCapturedById(
        captureId,
        CapturedNotificationsCompanion(
          status: Value(CaptureStatus.posted.dbValue),
          postedTransactionId: Value(transactionId),
          matchedAccountId: matchedAccountId == null
              ? const Value.absent()
              : Value(matchedAccountId),
          matchedCategoryId: matchedCategoryId == null
              ? const Value.absent()
              : Value(matchedCategoryId),
          fromAccountId:
              fromAccountId == null ? const Value.absent() : Value(fromAccountId),
          detectedTxType: finalTxType == null
              ? const Value.absent()
              : Value(finalTxType.dbValue),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure('Failed to update capture state: $e', cause: e));
    }
  }

  @override
  Future<Result<void, Failure>> markCaptureIgnored(String captureId) async {
    try {
      await _dao.updateCapturedById(
        captureId,
        CapturedNotificationsCompanion(
          status: Value(CaptureStatus.ignored.dbValue),
          updatedAt: Value(DateTime.now().toUtc()),
        ),
      );
      return const Success(null);
    } catch (e) {
      return Err(DatabaseFailure('Failed to ignore capture: $e', cause: e));
    }
  }

  CaptureAccountRule _mapAccountRule(CaptureAccountRuleRow r) {
    return CaptureAccountRule(
      id: r.id,
      aliasPattern: r.aliasPattern,
      matchTarget: CaptureMatchTarget.fromDb(r.matchTarget),
      accountId: r.accountId,
      priority: r.priority,
      isActive: r.isActive,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );
  }

  CaptureCategoryRule _mapCategoryRule(CaptureCategoryRuleRow r) {
    return CaptureCategoryRule(
      id: r.id,
      keywordPattern: r.keywordPattern,
      categoryId: r.categoryId,
      priority: r.priority,
      isActive: r.isActive,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );
  }

  CapturedNotification _mapCapture(CapturedNotificationRow r) {
    return CapturedNotification(
      id: r.id,
      sourceType: CaptureSourceType.fromDb(r.sourceType),
      packageName: r.packageName,
      appTitle: r.appTitle,
      rawText: r.rawText,
      detectedTxType: CapturedTxType.fromDb(r.detectedTxType),
      amountMinor: r.amountMinor,
      currency: r.currency,
      merchant: r.merchant,
      matchedAccountId: r.matchedAccountId,
      matchedCategoryId: r.matchedCategoryId,
      fromAccountId: r.fromAccountId,
      status: CaptureStatus.fromDb(r.status),
      postedTransactionId: r.postedTransactionId,
      dedupKey: r.dedupKey,
      receivedAt: r.receivedAt,
      createdAt: r.createdAt,
      updatedAt: r.updatedAt,
    );
  }
}
