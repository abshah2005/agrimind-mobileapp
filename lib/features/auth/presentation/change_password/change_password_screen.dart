import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/ui/ui.dart';
import '../../../../core/validation/validators.dart';
import '../../application/session_providers.dart';
import '../auth_form_state.dart';
import 'change_password_view_model.dart';

/// Replace a temporary password (forced by the router while `mustChangePassword`), or change
/// it by choice from settings. The backend signs out every other phone and returns a new token.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key, required this.forced});

  /// True on the route the router forces after a temporary password; false from settings.
  final bool forced;

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    ref.read(changePasswordViewModelProvider.notifier).submit(current: _current.text, next: _next.text);
  }

  @override
  Widget build(BuildContext context) {
    final forced = widget.forced;
    final state = ref.watch(changePasswordViewModelProvider);

    ref.listen(changePasswordViewModelProvider, (previous, next) {
      // Voluntary change: confirm and go back. A forced change is left by the router.
      if (next.status == AuthFormStatus.success && !forced && Navigator.of(context).canPop()) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password changed')));
        Navigator.of(context).pop();
      }
    });

    final space = context.space;
    return AppScreen(
      title: forced ? 'Choose a new password' : 'Change password',
      showBack: !forced,
      actions: [
        if (forced)
          TextButton(onPressed: () => ref.read(sessionProvider.notifier).signOut(), child: const Text('Sign out')),
      ],
      body: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              forced
                  ? 'You signed in with a temporary password. Choose your own to continue.'
                  : 'Other phones signed in to your account will be signed out.',
              style: context.type.bodyLg,
            ),
            SizedBox(height: space.s6),
            AppPasswordField(
              label: forced ? 'Temporary password' : 'Current password',
              controller: _current,
              validator: Validators.password,
              textInputAction: TextInputAction.next,
              enabled: !state.isBusy,
            ),
            SizedBox(height: space.s4),
            AppPasswordField(
              label: 'New password',
              controller: _next,
              validator: (v) => Validators.newPassword(v, current: _current.text),
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !state.isBusy,
            ),
            SizedBox(height: space.s1),
            Text('At least 8 characters.', style: context.type.caption.copyWith(color: context.colors.textTertiary)),
            SizedBox(height: space.s4),
            AppPasswordField(
              label: 'New password again',
              controller: _confirm,
              validator: (v) => Validators.confirmPassword(v, _next.text),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              autofillHints: const [AutofillHints.newPassword],
              enabled: !state.isBusy,
            ),
            SizedBox(height: space.s6),
            if (state.error != null) ...[
              FormErrorBanner(message: state.error!.message),
              SizedBox(height: space.s4),
            ],
            AppButton(
              label: 'Save password',
              onPressed: _submit,
              loading: state.isBusy,
              size: AppButtonSize.large,
              expand: true,
            ),
          ],
        ),
      ),
    );
  }
}
