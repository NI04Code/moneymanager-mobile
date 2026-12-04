import 'package:moneymanager_mobile/core/error/failures.dart';

/// Discriminated union representing either a typed [Success] value or a [Failure].
/// Pure Dart only.
sealed class Result<S, F extends Failure> {
  const Result();

  bool get isSuccess => this is Success<S, F>;
  bool get isFailure => this is Err<S, F>;

  S? get valueOrNull => switch (this) {
        Success<S, F>(:final value) => value,
        Err<S, F>() => null,
      };

  F? get failureOrNull => switch (this) {
        Success<S, F>() => null,
        Err<S, F>(:final failure) => failure,
      };

  T fold<T>({
    required T Function(S value) onSuccess,
    required T Function(F failure) onFailure,
  }) {
    return switch (this) {
      Success<S, F>(:final value) => onSuccess(value),
      Err<S, F>(:final failure) => onFailure(failure),
    };
  }

  Result<R, F> map<R>(R Function(S value) transform) {
    return switch (this) {
      Success<S, F>(:final value) => Success<R, F>(transform(value)),
      Err<S, F>(:final failure) => Err<R, F>(failure),
    };
  }

  Result<R, F> flatMap<R>(Result<R, F> Function(S value) transform) {
    return switch (this) {
      Success<S, F>(:final value) => transform(value),
      Err<S, F>(:final failure) => Err<R, F>(failure),
    };
  }
}

final class Success<S, F extends Failure> extends Result<S, F> {
  const Success(this.value);

  final S value;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Success<S, F> &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => value.hashCode;
}

final class Err<S, F extends Failure> extends Result<S, F> {
  const Err(this.failure);

  final F failure;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Err<S, F> &&
          runtimeType == other.runtimeType &&
          failure == other.failure;

  @override
  int get hashCode => failure.hashCode;
}
