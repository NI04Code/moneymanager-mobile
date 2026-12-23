import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/utils/money_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/accounts/domain/repositories/account_repository.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/entities/capture_models.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/repositories/auto_capture_repository.dart';
import 'package:moneymanager_mobile/features/auto_capture/domain/utils/transaction_alert_parser.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_account_transfer_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_deposit_usecase.dart';
import 'package:moneymanager_mobile/features/ledger/domain/usecases/record_withdrawal_usecase.dart';

class CaptureProcessOutcome {
  const CaptureProcessOutcome({
    required this.capture,
    required this.autoPosted,
  });

  final CapturedNotification capture;
  final bool autoPosted;
}

class CaptureBatchSummary {
  const CaptureBatchSummary({
    required this.totalScanned,
    required this.inboxAdded,
    required this.autoPosted,
    required this.skippedOrDup,
    this.latestOutcome,
    this.firstError,
    this.decisionSummary,
  });

  final int totalScanned;
  final int inboxAdded;
  final int autoPosted;
  final int skippedOrDup;
  final CaptureProcessOutcome? latestOutcome;
  final String? firstError;
  final String? decisionSummary;

  bool get hasCaptured => inboxAdded > 0 || autoPosted > 0;

  String buildNotificationBody() {
    final latest = latestOutcome?.capture;
    if (latest == null) {
      return 'Tap to review in Auto-Capture Inbox.';
    }
    final label = latest.merchant.isNotEmpty
        ? latest.merchant
        : (latest.appTitle ?? 'Transaction');
    final amount =
        MoneyFormatter.formatMinorUnits(latest.amountMinor, latest.currency);
    final totalCaptured = inboxAdded + autoPosted;
    if (totalCaptured == 1) {
      return '$label · $amount — Tap to open Inbox';
    }
    return '$label · $amount (+${totalCaptured - 1} more) — Tap to open Inbox';
  }
}

/// Parses an incoming alert, applies user Account Alias & Category Keyword rules,
/// deduplicates recent repeats, and either auto-posts to the double-entry
/// ledger (when enabled & both Account and Category match cleanly) or queues it
/// into the Pending Review Inbox.
class ProcessCapturedAlertUseCase {
  const ProcessCapturedAlertUseCase({
    required AutoCaptureRepository captureRepository,
    required AccountRepository accountRepository,
    required RecordWithdrawalUseCase recordWithdrawal,
    required RecordDepositUseCase recordDeposit,
    DateTime Function()? nowUtc,
  })  : _captureRepo = captureRepository,
        _accountRepo = accountRepository,
        _recordWithdrawal = recordWithdrawal,
        _recordDeposit = recordDeposit,
        _nowUtc = nowUtc ?? _defaultNowUtc;

  final AutoCaptureRepository _captureRepo;
  final AccountRepository _accountRepo;
  final RecordWithdrawalUseCase _recordWithdrawal;
  final RecordDepositUseCase _recordDeposit;
  final DateTime Function() _nowUtc;

  static DateTime _defaultNowUtc() => DateTime.now().toUtc();

  Future<Result<CaptureProcessOutcome?, Failure>> execute(
    RawIncomingAlert raw, {
    required bool autoPostMatched,
    String defaultCurrency = 'IDR',
  }) async {
    final parsedBase = TransactionAlertParser.parse(
      raw,
      defaultCurrency: defaultCurrency,
    );
    if (parsedBase == null) {
      return const Success(null);
    }

    final accRulesRes = await _captureRepo.listActiveAccountRules();
    final catRulesRes = await _captureRepo.listActiveCategoryRules();
    final enriched = TransactionAlertParser.applyRules(
      draft: parsedBase,
      accountRules: accRulesRes.valueOrNull ?? const [],
      categoryRules: catRulesRes.valueOrNull ?? const [],
    );

    final dupWindow = enriched.receivedAt.subtract(const Duration(minutes: 3));
    final dupRes = await _captureRepo.existsRecentDuplicate(
      dedupKey: enriched.dedupKey,
      windowStartUtc: dupWindow,
    );
    if (dupRes case Success(:final value) when value) {
      return const Success(null);
    }

    final crossSourceWindow =
        enriched.receivedAt.subtract(const Duration(minutes: 60));
    final recentSameAmountRes = await _captureRepo.listRecentByAmount(
      amountMinor: enriched.amountMinor,
      currency: enriched.currency,
      windowStartUtc: crossSourceWindow,
    );
    if (recentSameAmountRes case Success(:final value)) {
      if (_hasCrossSourceDuplicate(
        incoming: enriched,
        recentCaptures: value,
      )) {
        return const Success(null);
      }
    }

    // Verify matched account exists and matches currency before any auto-post.
    Account? matchedAccount;
    if (enriched.matchedAccountId != null) {
      final accRes = await _accountRepo.getById(enriched.matchedAccountId!);
      matchedAccount = accRes.valueOrNull;
    }

    final canAutoPost = autoPostMatched &&
        enriched.isReadyForAutoPost &&
        matchedAccount != null &&
        matchedAccount.currency.toUpperCase() ==
            enriched.currency.toUpperCase();

    if (canAutoPost) {
      final extRef = 'capture_${enriched.dedupKey}_${_nowUtc().millisecondsSinceEpoch}';
      final title = enriched.merchant.isNotEmpty
          ? enriched.merchant
          : (enriched.appTitle ?? 'Auto-Captured Alert');
      final note = enriched.rawText;

      if (enriched.detectedTxType == CapturedTxType.withdrawal) {
        final txRes = await _recordWithdrawal.execute(
          RecordWithdrawalCommand(
            accountId: matchedAccount.id,
            lines: [
              CategorySplitAllocation(
                categoryId: enriched.matchedCategoryId!,
                amountMinor: enriched.amountMinor,
              ),
            ],
            occurredAt: enriched.receivedAt,
            description: title,
            note: note,
            externalRef: extRef,
          ),
        );
        if (txRes case Success(:final value)) {
          final saved = await _captureRepo.enqueueCapture(
            raw: raw,
            parsed: enriched,
            status: CaptureStatus.posted,
            postedTransactionId: value.id,
          );
          return switch (saved) {
            Success(:final value) => Success(
                CaptureProcessOutcome(capture: value, autoPosted: true),
              ),
            Err(:final failure) => Err(failure),
          };
        }
      } else if (enriched.detectedTxType == CapturedTxType.deposit) {
        final txRes = await _recordDeposit.execute(
          RecordDepositCommand(
            accountId: matchedAccount.id,
            amountMinor: enriched.amountMinor,
            occurredAt: enriched.receivedAt,
            description: title,
            note: note,
            externalRef: extRef,
          ),
        );
        if (txRes case Success(:final value)) {
          final saved = await _captureRepo.enqueueCapture(
            raw: raw,
            parsed: enriched,
            status: CaptureStatus.posted,
            postedTransactionId: value.id,
          );
          return switch (saved) {
            Success(:final value) => Success(
                CaptureProcessOutcome(capture: value, autoPosted: true),
              ),
            Err(:final failure) => Err(failure),
          };
        }
      }
    }

    final queuedRes = await _captureRepo.enqueueCapture(
      raw: raw,
      parsed: enriched,
      status: CaptureStatus.pending,
    );
    return switch (queuedRes) {
      Success(:final value) => Success(
          CaptureProcessOutcome(capture: value, autoPosted: false),
        ),
      Err(:final failure) => Err(failure),
    };
  }

  /// Processes a drained batch of raw notifications and returns aggregate
  /// counts plus user-facing notification/diagnostic copy.
  Future<CaptureBatchSummary> executeBatch(
    List<RawIncomingAlert> events, {
    required bool autoPostMatched,
    String defaultCurrency = 'IDR',
  }) async {
    var inboxAdded = 0;
    var autoPosted = 0;
    var skippedOrDup = 0;
    CaptureProcessOutcome? latestOutcome;
    String? firstError;
    String? decisionSummary;

    for (final raw in events) {
      final res = await execute(
        raw,
        autoPostMatched: autoPostMatched,
        defaultCurrency: defaultCurrency,
      );
      switch (res) {
        case Err(:final failure):
          firstError ??= failure.message;
          decisionSummary =
              'Error on ${raw.packageName ?? "alert"}: ${failure.message}';
        case Success(:final value):
          if (value == null) {
            skippedOrDup++;
            decisionSummary =
                'Skipped/deduped ${raw.packageName ?? "alert"}: '
                '"${raw.appTitle ?? ''} ${raw.rawText}".'.trim();
          } else {
            latestOutcome = value;
            if (value.autoPosted) {
              autoPosted++;
              decisionSummary =
                  'Auto-posted ${value.capture.merchant} (${MoneyFormatter.formatMinorUnits(value.capture.amountMinor, value.capture.currency)})';
            } else {
              inboxAdded++;
              decisionSummary =
                  'Queued ${value.capture.merchant} (${MoneyFormatter.formatMinorUnits(value.capture.amountMinor, value.capture.currency)}) to Inbox';
            }
          }
      }
    }

    return CaptureBatchSummary(
      totalScanned: events.length,
      inboxAdded: inboxAdded,
      autoPosted: autoPosted,
      skippedOrDup: skippedOrDup,
      latestOutcome: latestOutcome,
      firstError: firstError,
      decisionSummary: decisionSummary,
    );
  }

  static bool _hasCrossSourceDuplicate({
    required ParsedAlertDraft incoming,
    required List<CapturedNotification> recentCaptures,
  }) {
    if (recentCaptures.isEmpty) return false;
    final incomingIsEmail =
        TransactionAlertParser.isEmailClientPackage(incoming.packageName);
    final incomingPkg = (incoming.packageName ?? '').trim().toLowerCase();
    final incomingMerchant = incoming.merchant.trim().toLowerCase();

    for (final existing in recentCaptures) {
      if (existing.detectedTxType != incoming.detectedTxType) continue;
      final gap = incoming.receivedAt.difference(existing.receivedAt).abs();
      final existingIsEmail =
          TransactionAlertParser.isEmailClientPackage(existing.packageName);

      // Skip email receipt copies (e.g. Gmail copy of an OVO/bank alert) within 60 minutes.
      if (incomingIsEmail != existingIsEmail &&
          gap <= const Duration(minutes: 60)) {
        return true;
      }

      // Skip cross-app duplicate notifications (e.g. SMS + banking app) within 15 minutes
      // when they agree on account or merchant identity.
      final existingPkg = (existing.packageName ?? '').trim().toLowerCase();
      if (incomingPkg.isNotEmpty &&
          existingPkg.isNotEmpty &&
          incomingPkg != existingPkg &&
          gap <= const Duration(minutes: 15)) {
        final sameAccount = incoming.matchedAccountId != null &&
            incoming.matchedAccountId == existing.matchedAccountId;
        final existingMerchant = existing.merchant.trim().toLowerCase();
        final overlappingMerchant = incomingMerchant.isNotEmpty &&
            existingMerchant.isNotEmpty &&
            (incomingMerchant.contains(existingMerchant) ||
                existingMerchant.contains(incomingMerchant));
        if (sameAccount || overlappingMerchant) {
          return true;
        }
      }
    }
    return false;
  }
}

class ApproveCapturedAlertCommand {
  const ApproveCapturedAlertCommand({
    required this.captureId,
    required this.finalTxType,
    required this.accountId,
    this.fromAccountId,
    this.categoryId,
    required this.amountMinor,
    required this.occurredAt,
    required this.description,
    this.note,
    this.saveAccountAliasPattern,
    this.saveAccountMatchTarget = CaptureMatchTarget.any,
    this.saveCategoryKeywordPattern,
  });

  final String captureId;

  /// Final resolved type: [CapturedTxType.withdrawal], [CapturedTxType.deposit],
  /// or [CapturedTxType.accountTransfer].
  final CapturedTxType finalTxType;
  final String accountId;
  final String? fromAccountId;
  final String? categoryId;
  final int amountMinor;
  final DateTime occurredAt;
  final String description;
  final String? note;
  final String? saveAccountAliasPattern;
  final CaptureMatchTarget saveAccountMatchTarget;
  final String? saveCategoryKeywordPattern;
}

/// Posts a reviewed item from the Pending Capture Inbox (supporting Expense,
/// Income/Deposit, or Top-Up → Account Transfer) and optionally remembers the
/// Account Alias & Category Keyword rules for future captures.
class ApproveCapturedNotificationUseCase {
  const ApproveCapturedNotificationUseCase({
    required AutoCaptureRepository captureRepository,
    required RecordWithdrawalUseCase recordWithdrawal,
    required RecordDepositUseCase recordDeposit,
    required RecordAccountTransferUseCase recordTransfer,
  })  : _captureRepo = captureRepository,
        _recordWithdrawal = recordWithdrawal,
        _recordDeposit = recordDeposit,
        _recordTransfer = recordTransfer;

  final AutoCaptureRepository _captureRepo;
  final RecordWithdrawalUseCase _recordWithdrawal;
  final RecordDepositUseCase _recordDeposit;
  final RecordAccountTransferUseCase _recordTransfer;

  Future<Result<String, Failure>> execute(
    ApproveCapturedAlertCommand cmd,
  ) async {
    if (cmd.amountMinor <= 0) {
      return const Err(ValidationFailure('Amount must be greater than zero.'));
    }

    final extRef = 'capture_${cmd.captureId}';
    late final String postedTxId;

    switch (cmd.finalTxType) {
      case CapturedTxType.withdrawal:
        if ((cmd.categoryId ?? '').trim().isEmpty) {
          return const Err(
            ValidationFailure('Select an expense category before posting.'),
          );
        }
        final res = await _recordWithdrawal.execute(
          RecordWithdrawalCommand(
            accountId: cmd.accountId,
            lines: [
              CategorySplitAllocation(
                categoryId: cmd.categoryId!,
                amountMinor: cmd.amountMinor,
              ),
            ],
            occurredAt: cmd.occurredAt,
            description: cmd.description,
            note: cmd.note,
            externalRef: extRef,
          ),
        );
        if (res case Err(:final failure)) return Err(failure);
        postedTxId = res.valueOrNull!.id;

      case CapturedTxType.deposit:
      case CapturedTxType.topUp:
        final res = await _recordDeposit.execute(
          RecordDepositCommand(
            accountId: cmd.accountId,
            amountMinor: cmd.amountMinor,
            splits: (cmd.categoryId ?? '').trim().isNotEmpty
                ? [
                    CategorySplitAllocation(
                      categoryId: cmd.categoryId!,
                      amountMinor: cmd.amountMinor,
                    ),
                  ]
                : const [],
            occurredAt: cmd.occurredAt,
            description: cmd.description,
            note: cmd.note,
            externalRef: extRef,
          ),
        );
        if (res case Err(:final failure)) return Err(failure);
        postedTxId = res.valueOrNull!.id;

      case CapturedTxType.accountTransfer:
        final sourceId = (cmd.fromAccountId ?? '').trim();
        if (sourceId.isEmpty) {
          return const Err(
            ValidationFailure('Select the source account for this transfer.'),
          );
        }
        final res = await _recordTransfer.execute(
          RecordAccountTransferCommand(
            fromAccountId: sourceId,
            toAccountId: cmd.accountId,
            fromAmountMinor: cmd.amountMinor,
            toAmountMinor: cmd.amountMinor,
            occurredAt: cmd.occurredAt,
            description: cmd.description,
            note: cmd.note,
          ),
        );
        if (res case Err(:final failure)) return Err(failure);
        postedTxId = res.valueOrNull!.id;
    }

    final markRes = await _captureRepo.markCapturePosted(
      captureId: cmd.captureId,
      transactionId: postedTxId,
      matchedAccountId: cmd.accountId,
      matchedCategoryId: cmd.categoryId,
      fromAccountId: cmd.fromAccountId,
      finalTxType: cmd.finalTxType,
    );
    if (markRes case Err(:final failure)) return Err(failure);

    final alias = (cmd.saveAccountAliasPattern ?? '').trim();
    if (alias.isNotEmpty) {
      await _captureRepo.saveAccountRule(
        aliasPattern: alias,
        matchTarget: cmd.saveAccountMatchTarget,
        accountId: cmd.accountId,
      );
    }

    final kw = (cmd.saveCategoryKeywordPattern ?? '').trim();
    final catId = (cmd.categoryId ?? '').trim();
    if (kw.isNotEmpty && catId.isNotEmpty) {
      await _captureRepo.saveCategoryRule(
        keywordPattern: kw,
        categoryId: catId,
      );
    }

    return Success(postedTxId);
  }
}
