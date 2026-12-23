enum CaptureSourceType {
  androidNotification('android_notification', 'Android Notification'),
  paste('paste', 'Pasted Text'),
  share('share', 'Shared Text');

  const CaptureSourceType(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static CaptureSourceType fromDb(String value) {
    return CaptureSourceType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => CaptureSourceType.paste,
    );
  }
}

enum CapturedTxType {
  withdrawal('withdrawal', 'Expense'),
  deposit('deposit', 'Income / Deposit'),
  topUp('top_up', 'Top-Up (Needs Choice)'),
  accountTransfer('account_transfer', 'Account Transfer');

  const CapturedTxType(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static CapturedTxType fromDb(String value) {
    return CapturedTxType.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => CapturedTxType.withdrawal,
    );
  }
}

enum CaptureMatchTarget {
  any('any', 'App or Text'),
  packageName('package', 'App Package Only'),
  text('text', 'Alert Text Only');

  const CaptureMatchTarget(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static CaptureMatchTarget fromDb(String value) {
    return CaptureMatchTarget.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => CaptureMatchTarget.any,
    );
  }
}

enum CaptureStatus {
  pending('pending'),
  posted('posted'),
  ignored('ignored');

  const CaptureStatus(this.dbValue);
  final String dbValue;

  static CaptureStatus fromDb(String value) {
    return CaptureStatus.values.firstWhere(
      (e) => e.dbValue == value,
      orElse: () => CaptureStatus.pending,
    );
  }
}

class CaptureAccountRule {
  const CaptureAccountRule({
    required this.id,
    required this.aliasPattern,
    required this.matchTarget,
    required this.accountId,
    this.priority = 0,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String aliasPattern;
  final CaptureMatchTarget matchTarget;
  final String accountId;
  final int priority;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class CaptureCategoryRule {
  const CaptureCategoryRule({
    required this.id,
    required this.keywordPattern,
    required this.categoryId,
    this.priority = 0,
    this.isActive = true,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String keywordPattern;
  final String categoryId;
  final int priority;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class CapturedNotification {
  const CapturedNotification({
    required this.id,
    required this.sourceType,
    this.packageName,
    this.appTitle,
    required this.rawText,
    required this.detectedTxType,
    required this.amountMinor,
    required this.currency,
    this.merchant = '',
    this.matchedAccountId,
    this.matchedCategoryId,
    this.fromAccountId,
    required this.status,
    this.postedTransactionId,
    this.dedupKey,
    required this.receivedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final CaptureSourceType sourceType;
  final String? packageName;
  final String? appTitle;
  final String rawText;
  final CapturedTxType detectedTxType;
  final int amountMinor;
  final String currency;
  final String merchant;
  final String? matchedAccountId;
  final String? matchedCategoryId;
  final String? fromAccountId;
  final CaptureStatus status;
  final String? postedTransactionId;
  final String? dedupKey;
  final DateTime receivedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
}

class ParsedAlertDraft {
  const ParsedAlertDraft({
    required this.sourceType,
    this.packageName,
    this.appTitle,
    required this.rawText,
    required this.detectedTxType,
    required this.amountMinor,
    required this.currency,
    required this.merchant,
    required this.accountHint,
    required this.dedupKey,
    required this.receivedAt,
    this.matchedAccountId,
    this.matchedCategoryId,
  });

  final CaptureSourceType sourceType;
  final String? packageName;
  final String? appTitle;
  final String rawText;
  final CapturedTxType detectedTxType;
  final int amountMinor;
  final String currency;
  final String merchant;
  final String? accountHint;
  final String dedupKey;
  final DateTime receivedAt;
  final String? matchedAccountId;
  final String? matchedCategoryId;

  bool get isTopUp => detectedTxType == CapturedTxType.topUp;

  bool get isReadyForAutoPost {
    if (sourceType != CaptureSourceType.androidNotification) return false;
    if (isTopUp) return false;
    if (amountMinor <= 0 || matchedAccountId == null) return false;
    if (detectedTxType == CapturedTxType.withdrawal) {
      return matchedCategoryId != null;
    }
    if (detectedTxType == CapturedTxType.deposit) {
      return true;
    }
    return false;
  }

  ParsedAlertDraft copyWith({
    String? matchedAccountId,
    String? matchedCategoryId,
  }) {
    return ParsedAlertDraft(
      sourceType: sourceType,
      packageName: packageName,
      appTitle: appTitle,
      rawText: rawText,
      detectedTxType: detectedTxType,
      amountMinor: amountMinor,
      currency: currency,
      merchant: merchant,
      accountHint: accountHint,
      dedupKey: dedupKey,
      receivedAt: receivedAt,
      matchedAccountId: matchedAccountId ?? this.matchedAccountId,
      matchedCategoryId: matchedCategoryId ?? this.matchedCategoryId,
    );
  }
}

/// Raw notification event delivered from native Android `NotificationListenerService`
/// or shared text channels.
class RawIncomingAlert {
  const RawIncomingAlert({
    this.nativeEventId,
    required this.sourceType,
    this.packageName,
    this.appTitle,
    required this.rawText,
    required this.receivedAt,
  });

  final String? nativeEventId;
  final CaptureSourceType sourceType;
  final String? packageName;
  final String? appTitle;
  final String rawText;
  final DateTime receivedAt;
}

/// Live health snapshot of the Android background notification listener.
class CaptureListenerDiagnostics {
  const CaptureListenerDiagnostics({
    this.permissionEnabled = false,
    this.serviceBound = false,
    this.readerEnabled = true,
    this.ignoringBatteryOptimizations = true,
    this.pendingQueueCount = 0,
  });

  final bool permissionEnabled;
  final bool serviceBound;
  final bool readerEnabled;
  final bool ignoringBatteryOptimizations;
  final int pendingQueueCount;
}
