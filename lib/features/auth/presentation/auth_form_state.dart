import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/app_exception.dart';
import '../../../core/error/result.dart';

enum AuthFormStatus { idle, submitting, success }

@immutable
class AuthFormState {
  const AuthFormState({this.status = AuthFormStatus.idle, this.error});

  final AuthFormStatus status;
  final AppException? error;

  bool get isBusy => status == AuthFormStatus.submitting;

  @override
  bool operator ==(Object other) => other is AuthFormState && other.status == status && other.error == error;

  @override
  int get hashCode => Object.hash(status, error);
}

/// Shared submit logic for the sign-in and change-password forms.
abstract class AuthFormViewModel extends Notifier<AuthFormState> {
  @override
  AuthFormState build() => const AuthFormState();

  @protected
  Future<void> run<T>(Future<Result<T>> Function() action) async {
    if (state.isBusy) return; // guard double submit
    state = const AuthFormState(status: AuthFormStatus.submitting);
    final result = await action();
    if (!ref.mounted) return; // ALWAYS check after await (Riverpod 3)
    switch (result) {
      case Success():
        state = const AuthFormState(status: AuthFormStatus.success);
      case Failure(error: OperationCancelledException()):
        state = const AuthFormState();
      case Failure(:final error):
        state = AuthFormState(error: error);
    }
  }

  void clearError() {
    if (state.error != null) state = const AuthFormState();
  }
}
