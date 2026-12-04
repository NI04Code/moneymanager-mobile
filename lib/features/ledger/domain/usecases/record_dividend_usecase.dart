import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';

class RecordDividendUseCase {
  const RecordDividendUseCase(this._ledgerRepository);

  final LedgerRepository _ledgerRepository;

  Future<Result<LedgerTransaction, Failure>> execute(
    RecordDividendCommand command,
  ) async {
    if (command.grossAmountMinor <= 0) {
      return const Err(
        ValidationFailure('Dividend gross amount must be greater than 0.'),
      );
    }
    if (command.feeMinor < 0) {
      return const Err(
        ValidationFailure('Dividend tax/fee cannot be negative.'),
      );
    }
    if (command.feeMinor >= command.grossAmountMinor) {
      return const Err(
        ValidationFailure('Dividend fee must be less than gross dividend.'),
      );
    }
    return _ledgerRepository.recordDividend(command);
  }
}
