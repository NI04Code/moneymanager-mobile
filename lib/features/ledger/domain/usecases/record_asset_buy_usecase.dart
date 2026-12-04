import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';

class RecordAssetBuyUseCase {
  const RecordAssetBuyUseCase(this._ledgerRepository);

  final LedgerRepository _ledgerRepository;

  Future<Result<LedgerTransaction, Failure>> execute(
    RecordAssetBuyCommand command,
  ) async {
    if (command.units <= Decimal.zero) {
      return const Err(
        ValidationFailure('Asset buy units must be greater than 0.'),
      );
    }
    if (command.unitPrice <= Decimal.zero) {
      return const Err(
        ValidationFailure('Asset buy unit price must be greater than 0.'),
      );
    }
    if (command.feeMinor < 0) {
      return const Err(
        ValidationFailure('Trading fee cannot be negative.'),
      );
    }
    return _ledgerRepository.recordAssetBuy(command);
  }
}
