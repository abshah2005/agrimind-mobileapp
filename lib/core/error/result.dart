import 'app_exception.dart';

/// Outcome of a repository future. Repositories never throw; they return one of these.
sealed class Result<T> {
  const Result();
}

final class Success<T> extends Result<T> {
  const Success(this.data);
  final T data;
}

final class Failure<T> extends Result<T> {
  const Failure(this.error);
  final AppException error;
}

extension ResultX<T> on Result<T> {
  /// For providers that should surface the error as `AsyncError` (FutureProvider bodies).
  T getOrThrow() => switch (this) {
        Success(:final data) => data,
        Failure(:final error) => throw error,
      };

  bool get isSuccess => this is Success<T>;

  T? get dataOrNull => switch (this) {
        Success(:final data) => data,
        Failure() => null,
      };
}
