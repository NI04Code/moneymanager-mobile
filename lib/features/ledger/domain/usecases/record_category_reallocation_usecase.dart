
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';

class RecordCategoryReallocationUseCase {
  const RecordCategoryReallocationUseCase(this._ledgerRepository);

  final LedgerRepository _ledgerRepository;

  Future<Result<LedgerTransaction, Failure>> execute(
    RecordCategoryReallocationCommand command,
  ) async {
    if (command.fromCategoryId == command.toCategoryId) {
      return const Err(
        ValidationFailure(
          'Source and destination categories must differ for reallocation.',
        ),
      );
    }
    if (command.amountMinor <= 0) {
      return const Err(
        ValidationFailure('Reallocation amount must be greater than 0.'),
      );
    }
    return _ledgerRepository.recordCategoryReallocation(command);
  }
}
