/// Impact summary inspected before closing, archiving, or deleting an account.
class AccountDeletionImpact {
  const AccountDeletionImpact({
    required this.accountId,
    required this.cashBalanceMinor,
    required this.ledgerEntryCount,
    required this.transactionCount,
    required this.crossAccountTransferCount,
    required this.openPositionCount,
    required this.positionRowCount,
    required this.tradeRecordCount,
    required this.recurringStepCount,
  });

  final String accountId;
  final int cashBalanceMinor;
  final int ledgerEntryCount;
  final int transactionCount;
  final int crossAccountTransferCount;
  final int openPositionCount;
  final int positionRowCount;
  final int tradeRecordCount;
  final int recurringStepCount;

  bool get isEmptyAccount =>
      ledgerEntryCount == 0 &&
      positionRowCount == 0 &&
      tradeRecordCount == 0;

  bool get hasOpenHoldings => openPositionCount > 0;

  bool get hasCashBalance => cashBalanceMinor != 0;

  bool get requiresSafeHandling => !isEmptyAccount;
}
