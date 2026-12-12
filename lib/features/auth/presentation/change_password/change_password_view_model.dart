import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../application/session_providers.dart';
import '../auth_form_state.dart';

class ChangePasswordViewModel extends AuthFormViewModel {
  Future<void> submit({required String current, required String next}) =>
      run(() => ref.read(sessionProvider.notifier).changePassword(current: current, next: next));
}

final changePasswordViewModelProvider = NotifierProvider<ChangePasswordViewModel, AuthFormState>(
  ChangePasswordViewModel.new,
  isAutoDispose: true,
);
