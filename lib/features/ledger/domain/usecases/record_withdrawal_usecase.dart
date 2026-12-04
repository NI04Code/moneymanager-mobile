import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';

class RecordWithdrawalUseCase {
  const RecordWithdrawalUseCase(this._ledgerRepository);

  final LedgerRepository _ledgerRepository;

  Future<Result<LedgerTransaction, Failure>> execute(
    RecordWithdrawalCommand command,
  ) async {
    if (command.lines.isEmpty) {
      return const Err(
        ValidationFailure('Withdrawal requires at least one category line.'),
      );
    }
    for (final line in command.lines) {
      if (line.amountMinor <= 0) {
        return const Err(
          ValidationFailure('Withdrawal line amounts must be positive.'),
        );
      }
    }
    return _ledgerRepository.recordWithdrawal(command);
  }
}
