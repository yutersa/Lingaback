import 'package:flutter/foundation.dart';

@immutable
sealed class const Result<T, E>() {
  bool get isOk => this is Ok<T, E>;

  bool get isErr => this is Err<T, E>;

  T? get valueOrNull => switch (this) {
    Ok(:final value) => value,
    Err() => null,
  };

  E? get failureOrNull => switch (this) {
    Ok() => null,
    Err(:final failure) => failure,
  };

  R when<R>({
    required R Function(T value) ok,
    required R Function(E failure) err,
  }) => switch (this) {
    Ok(:final value) => ok(value),
    Err(:final failure) => err(failure),
  };

  Result<U, E> map<U>(U Function(T value) transform) => switch (this) {
    Ok(:final value) => Ok<U, E>(transform(value)),
    Err(:final failure) => Err<U, E>(failure),
  };
}

@immutable
final class const Ok<T, E>(final T value) extends Result<T, E> {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Ok<T, E> &&
          runtimeType == other.runtimeType &&
          value == other.value;

  @override
  int get hashCode => Object.hash(Ok, value);
}

@immutable
final class const Err<T, E>(final E failure) extends Result<T, E> {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Err<T, E> &&
          runtimeType == other.runtimeType &&
          failure == other.failure;

  @override
  int get hashCode => Object.hash(Err, failure);
}
