import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/network/dio_provider.dart';
import '../../../../core/network/server_wake.dart';
import '../../../../core/ui/ui.dart';
import '../../../../core/validation/validators.dart';
import '../../application/session_providers.dart';
import '../../application/session_state.dart';
import 'login_view_model.dart';

/// Sign in (design: M-Login). Accounts come from the agriculture department: no sign-up.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  Timer? _wakeHintTimer;
  bool _showWakeHint = false;

  @override
  void initState() {
    super.initState();
    wakeServer(ref.read(sessionDioProvider));
  }

  @override
  void dispose() {
    _wakeHintTimer?.cancel();
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (AppConfig.serverMaySleep) {
      _wakeHintTimer?.cancel();
      _wakeHintTimer = Timer(AppConfig.wakeUpHintAfter, () {
        if (mounted && ref.read(loginViewModelProvider).isBusy) setState(() => _showWakeHint = true);
      });
    }
    ref.read(loginViewModelProvider.notifier).signIn(username: _username.text, password: _password.text);
  }

  void _forgotPassword() {
    showAppSheet<void>(
      context: context,
      title: 'Forgot your password?',
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(context.space.s5, context.space.s2, context.space.s5, context.space.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Your local agriculture office can reset it. They will give you a temporary password, '
              'and AgriMind will ask you to choose a new one when you sign in.',
              style: context.type.body.copyWith(color: context.colors.textSecondary),
            ),
            SizedBox(height: context.space.s6),
            AppButton(label: 'OK', onPressed: () => Navigator.of(context).pop(), variant: AppButtonVariant.secondary),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(loginViewModelProvider);
    final session = ref.watch(sessionProvider).value;
    final reason = session is Unauthenticated ? session.reason : null;
    final error = state.error;
    final space = context.space;

    return Scaffold(
      backgroundColor: context.colors.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: context.shape.maxContentWidth),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(space.s6, space.s12, space.s6, space.s6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Align(alignment: Alignment.centerLeft, child: BrandMark()),
                        SizedBox(height: space.s4),
                        Semantics(header: true, child: Text('Sign in to AgriMind', style: context.type.display)),
                        SizedBox(height: space.s1 + 2),
                        Text('Use the account the agriculture department gave you.', style: context.type.bodyLg),
                        SizedBox(height: space.s8),
                        AutofillGroup(
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                AppField(
                                  label: 'Username',
                                  controller: _username,
                                  icon: AppIcons.user,
                                  validator: Validators.username,
                                  textInputAction: TextInputAction.next,
                                  autofillHints: const [AutofillHints.username],
                                  enabled: !state.isBusy,
                                ),
                                SizedBox(height: space.s4),
                                AppPasswordField(
                                  label: 'Password',
                                  controller: _password,
                                  validator: Validators.password,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _submit(),
                                  enabled: !state.isBusy,
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(onPressed: _forgotPassword, child: const Text('Forgot password?')),
                                ),
                                if (error != null || reason != null) ...[
                                  FormErrorBanner(message: error?.message ?? reason!),
                                  SizedBox(height: space.s4),
                                ],
                                AppButton(
                                  label: state.isBusy ? 'Signing in…' : 'Sign in',
                                  onPressed: _submit,
                                  loading: state.isBusy,
                                  size: AppButtonSize.large,
                                  expand: true,
                                ),
                                if (_showWakeHint && state.isBusy) ...[
                                  SizedBox(height: space.s3),
                                  Semantics(
                                    liveRegion: true,
                                    child: Text(
                                      'Waking the server up. After a quiet spell the first sign-in can take up to a minute.',
                                      textAlign: TextAlign.center,
                                      style: context.type.bodySm.copyWith(color: context.colors.textSecondary),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        SizedBox(height: space.s12),
                        Text(
                          'No account? Ask your local agriculture office.',
                          textAlign: TextAlign.center,
                          style: context.type.bodySm.copyWith(color: context.colors.textTertiary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
