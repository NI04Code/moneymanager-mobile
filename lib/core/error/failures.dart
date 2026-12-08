/// Base sealed failure hierarchy for domain and repository error reporting.
/// Pure Dart only — zero Flutter, Drift, or HTTP dependencies.
sealed class Failure {
  const Failure(this.message, {this.code, this.cause});

  final String message;
  final String? code;
  final Object? cause;

  @override
  String toString() => '$runtimeType(code: $code, message: $message)';
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code = 'validation_error', super.cause});
}

final class LedgerImbalanceFailure extends Failure {
  const LedgerImbalanceFailure(
    super.message, {
    super.code = 'ledger_imbalance',
    super.cause,
  });
}

final class InsufficientHoldingsFailure extends Failure {
  const InsufficientHoldingsFailure(
    super.message, {
    super.code = 'insufficient_holdings',
    super.cause,
  });
}

final class InsufficientFundsFailure extends Failure {
  const InsufficientFundsFailure(
    super.message, {
    super.code = 'insufficient_funds',
    super.cause,
  });
}

final class CurrencyMismatchFailure extends Failure {
  const CurrencyMismatchFailure(
    super.message, {
    super.code = 'currency_mismatch',
    super.cause,
  });
}

final class CategoryHierarchyFailure extends Failure {
  const CategoryHierarchyFailure(
    super.message, {
    super.code = 'category_hierarchy_error',
    super.cause,
  });
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure(super.message, {super.code = 'not_found', super.cause});
}

final class DatabaseFailure extends Failure {
  const DatabaseFailure(super.message, {super.code = 'database_error', super.cause});
}

final class NetworkFailure extends Failure {
  const NetworkFailure(
    super.message, {
    this.statusCode,
    this.isRateLimited = false,
    super.code = 'network_error',
    super.cause,
  });

  final int? statusCode;
  final bool isRateLimited;
}
