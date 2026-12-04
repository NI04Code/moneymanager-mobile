import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/features/investments/domain/repositories/investment_repository.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';

class RecordAssetSellUseCase {
  const RecordAssetSellUseCase(
    this._ledgerRepository,
    this._investmentRepository,
  );

  final LedgerRepository _ledgerRepository;
  final InvestmentRepository _investmentRepository;

  Future<Result<LedgerTransaction, Failure>> execute(
    RecordAssetSellCommand command,
  ) async {
    if (command.units <= Decimal.zero) {
      return const Err(
        ValidationFailure('Asset sell units must be greater than 0.'),
      );
    }
    if (command.unitPrice < Decimal.zero) {
      return const Err(
        ValidationFailure('Asset sell unit price cannot be negative.'),
      );
    }
    if (command.feeMinor < 0) {
      return const Err(
        ValidationFailure('Trading fee cannot be negative.'),
      );
    }

    final posResult = await _investmentRepository.getPosition(
      accountId: command.accountId,
      categoryId: command.categoryId,
      assetId: command.assetId,
    );
    switch (posResult) {
      case Err(:final failure):
        return Err(failure);
      case Success(:final value):
        if (value == null || value.unitsHeld < command.units) {
          final held = value?.unitsHeld ?? Decimal.zero;
          return Err(
            InsufficientHoldingsFailure(
              'Cannot sell ${command.units} units; only $held units held in this account/category.',
            ),
          );
        }
    }

    return _ledgerRepository.recordAssetSell(command);
  }
}
