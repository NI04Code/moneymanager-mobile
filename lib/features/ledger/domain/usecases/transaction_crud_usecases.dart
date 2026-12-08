import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';

class UpdateTransactionUseCase {
  const UpdateTransactionUseCase(this._ledgerRepository);

  final LedgerRepository _ledgerRepository;

  Future<Result<LedgerTransaction, Failure>> execute(
    UpdateTransactionCommand command,
  ) async {
    switch (command) {
      case UpdateDepositCommand(:final amountMinor, :final splits):
        if (splits.isEmpty && (amountMinor == null || amountMinor <= 0)) {
          return const Err(
            ValidationFailure(
              'Deposit requires a positive amount or category splits.',
            ),
          );
        }
        for (final s in splits) {
          if (s.amountMinor <= 0) {
            return const Err(
              ValidationFailure('Deposit split amounts must be > 0.'),
            );
          }
        }
      case UpdateWithdrawalCommand(:final lines):
        if (lines.isEmpty) {
          return const Err(
            ValidationFailure('Withdrawal requires at least one line.'),
          );
        }
        for (final l in lines) {
          if (l.amountMinor <= 0) {
            return const Err(
              ValidationFailure('Withdrawal line amounts must be > 0.'),
            );
          }
        }
      case UpdateAccountTransferCommand(
          :final fromAccountId,
          :final toAccountId,
          :final fromAmountMinor,
          :final toAmountMinor,
          :final feeMinor,
        ):
        if (fromAccountId == toAccountId) {
          return const Err(
            ValidationFailure('Source and destination accounts must differ.'),
          );
        }
        if (fromAmountMinor <= 0 || toAmountMinor <= 0 || feeMinor < 0) {
          return const Err(
            ValidationFailure('Invalid transfer amount or negative fee.'),
          );
        }
      case UpdateAssetBuyCommand(:final units, :final unitPrice, :final feeMinor):
        if (units <= Decimal.zero || unitPrice <= Decimal.zero || feeMinor < 0) {
          return const Err(
            ValidationFailure('Buy units and unit price must be > 0.'),
          );
        }
      case UpdateAssetSellCommand(
          :final units,
          :final unitPrice,
          :final feeMinor,
        ):
        if (units <= Decimal.zero || unitPrice < Decimal.zero || feeMinor < 0) {
          return const Err(
            ValidationFailure('Sell units must be > 0 and price >= 0.'),
          );
        }
      case UpdateDividendCommand(:final grossAmountMinor, :final feeMinor):
        if (grossAmountMinor <= 0 || feeMinor < 0 || feeMinor >= grossAmountMinor) {
          return const Err(
            ValidationFailure('Dividend gross must be > 0 and fee < gross.'),
          );
        }
    }
    return _ledgerRepository.updateTransaction(command);
  }
}

class DeleteTransactionUseCase {
  const DeleteTransactionUseCase(this._ledgerRepository);

  final LedgerRepository _ledgerRepository;

  Future<Result<void, Failure>> execute(String transactionId) async {
    if (transactionId.trim().isEmpty) {
      return const Err(ValidationFailure('Transaction ID cannot be empty.'));
    }
    return _ledgerRepository.deleteTransaction(transactionId);
  }
}
