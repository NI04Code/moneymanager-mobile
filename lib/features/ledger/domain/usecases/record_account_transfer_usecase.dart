import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';

class RecordAccountTransferUseCase {
  const RecordAccountTransferUseCase(this._ledgerRepository);

  final LedgerRepository _ledgerRepository;

  Future<Result<LedgerTransaction, Failure>> execute(
    RecordAccountTransferCommand command,
  ) async {
    if (command.fromAccountId == command.toAccountId) {
      return const Err(
        ValidationFailure(
          'Source and destination accounts must differ for an account transfer.',
        ),
      );
    }
    if (command.fromAmountMinor <= 0 || command.toAmountMinor <= 0) {
      return const Err(
        ValidationFailure('Transfer amounts must be greater than 0.'),
      );
    }
    if (command.feeMinor < 0) {
      return const Err(
        ValidationFailure('Transfer fee cannot be negative.'),
      );
    }
    return _ledgerRepository.recordAccountTransfer(command);
  }
}
