import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';

class RecordBalanceAdjustmentUseCase {
  const RecordBalanceAdjustmentUseCase(this._ledgerRepository);

  final LedgerRepository _ledgerRepository;

  Future<Result<LedgerTransaction?, Failure>> execute(
    RecordBalanceAdjustmentCommand command,
  ) {
    return _ledgerRepository.recordBalanceAdjustment(command);
  }
}
