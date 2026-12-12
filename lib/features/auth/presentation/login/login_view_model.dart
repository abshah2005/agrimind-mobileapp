import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/session_providers.dart';
import '../auth_form_state.dart';

class LoginViewModel extends AuthFormViewModel {
  /// On success the session changes and the router moves on; nothing to navigate here.
  Future<void> signIn({required String username, required String password}) =>
      run(() => ref.read(sessionProvider.notifier).signIn(username: username, password: password));
}

final loginViewModelProvider = NotifierProvider<LoginViewModel, AuthFormState>(
  LoginViewModel.new,
  isAutoDispose: true,
);
