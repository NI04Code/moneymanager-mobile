import 'package:moneymanager_mobile/core/error/failures.dart';
import 'package:moneymanager_mobile/core/error/result.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_commands.dart';
import 'package:moneymanager_mobile/features/ledger/domain/entities/ledger_transaction.dart';
import 'package:moneymanager_mobile/features/ledger/domain/repositories/ledger_repository.dart';

class RecordDepositUseCase {
  const RecordDepositUseCase(this._ledgerRepository);

  final LedgerRepository _ledgerRepository;

  Future<Result<LedgerTransaction, Failure>> execute(
    RecordDepositCommand command,
  ) async {
    if (command.splits.isEmpty) {
      if (command.amountMinor == null || command.amountMinor! <= 0) {
        return const Err(
          ValidationFailure(
            'Deposit requires either a positive amount or category splits.',
          ),
        );
      }
      return _ledgerRepository.recordDeposit(command);
    }
    for (final split in command.splits) {
      if (split.amountMinor <= 0) {
        return const Err(
          ValidationFailure('Every deposit split amount must be greater than 0.'),
        );
      }
    }
    return _ledgerRepository.recordDeposit(command);
  }

  /// Applies a saved payday [templateId] to split [totalAmountMinor] across
  /// categories using exact basis-point largest-remainder allocation.
  Future<Result<LedgerTransaction, Failure>> executeFromTemplate({
    required String accountId,
    required int totalAmountMinor,
    required String templateId,
    required DateTime occurredAt,
    String description = '',
    String? note,
    String? externalRef,
  }) async {
    if (totalAmountMinor <= 0) {
      return const Err(
        ValidationFailure('Deposit total amount must be greater than 0.'),
      );
    }

    final templateResult =
        await _ledgerRepository.getSplitTemplateById(templateId);
    return switch (templateResult) {
      Err(:final failure) => Err(failure),
      Success(:final value) when value == null => Err(
          NotFoundFailure('Split template "$templateId" not found.'),
        ),
      Success(:final value) when value!.items.isEmpty => const Err(
          ValidationFailure('Split template has no allocation items.'),
        ),
      Success(:final value) => () async {
          final template = value!;
          final bpsList = template.items
              .map((item) => item.allocationBps)
              .toList(growable: false);
          final sumBps = bpsList.fold<int>(0, (acc, v) => acc + v);
          if (sumBps != 10000) {
            return const Err<LedgerTransaction, Failure>(
              ValidationFailure(
                'Split template allocations must sum to 100.00% (10000 bps).',
              ),
            );
          }

          final allocated = DecimalMath.allocateByBasisPoints(
            totalMinor: totalAmountMinor,
            basisPoints: bpsList,
          );

          final splits = <CategorySplitAllocation>[];
          for (var i = 0; i < template.items.length; i++) {
            final amount = allocated[i];
            if (amount > 0) {
              splits.add(
                CategorySplitAllocation(
                  categoryId: template.items[i].categoryId,
                  amountMinor: amount,
                ),
              );
            }
          }

          if (splits.isEmpty) {
            return const Err<LedgerTransaction, Failure>(
              ValidationFailure('Allocated deposit splits summed to zero.'),
            );
          }

          return execute(
            RecordDepositCommand(
              accountId: accountId,
              splits: splits,
              occurredAt: occurredAt,
              description:
                  description.isEmpty ? template.name : description,
              note: note,
              externalRef: externalRef,
            ),
          );
        }(),
    };
  }
}
