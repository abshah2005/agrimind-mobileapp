import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/tokens.dart';
import '../../../core/ui/ui.dart';
import '../../home/home.dart';
import '../application/push_controller.dart';

/// "Know when your field needs you" (design: M-Perm). Shown once after the first sign-in,
/// before Android asks; never on the sign-in screen. Either answer leads home.
class PushPermissionScreen extends ConsumerStatefulWidget {
  const PushPermissionScreen({super.key});

  @override
  ConsumerState<PushPermissionScreen> createState() => _PushPermissionScreenState();
}

class _PushPermissionScreenState extends ConsumerState<PushPermissionScreen> {
  bool _asking = false;

  void _leave() => context.canPop() ? context.pop() : context.go(HomeRoutes.root);

  Future<void> _turnOn() async {
    setState(() => _asking = true);
    await ref.read(pushControllerProvider.notifier).requestPermission();
    if (mounted) _leave();
  }

  Future<void> _notNow() async {
    await ref.read(pushControllerProvider.notifier).declineForNow();
    if (mounted) _leave();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.space;

    Widget reason(IconData icon, String title, String body) => Padding(
          padding: EdgeInsets.only(bottom: s.s5),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 22, color: c.brandText),
              SizedBox(width: s.s3 + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: context.type.bodyStrong),
                    SizedBox(height: s.s1 / 2),
                    Text(body, style: context.type.body.copyWith(color: c.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
        );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _notNow();
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(s.s6, s.s12, s.s6, s.s5),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: c.borderDefault),
                    ),
                    child: Icon(AppIcons.bell, color: c.brandText, size: 26),
                  ),
                ),
                SizedBox(height: s.s6),
                Text('Know when your field needs you', style: context.type.pageTitle.copyWith(fontSize: 26)),
                SizedBox(height: s.s2),
                Text(
                  'AgriMind only sends alerts that need action. You can choose which ones later.',
                  style: context.type.body.copyWith(color: c.textSecondary, fontSize: 15),
                ),
                SizedBox(height: s.s2),
                Text(
                  'Pump aur fasal ki zaroori itlaat ke liye notifications ki ijazat dein.',
                  style: context.type.bodySm.copyWith(color: c.textTertiary),
                ),
                SizedBox(height: s.s8),
                reason(AppIcons.irrigation, 'Irrigation advice', "When the soil gets too dry and it's time to water."),
                reason(AppIcons.pump, 'Pump and sensor', 'When the pump starts or stops, or the sensor goes offline.'),
                reason(AppIcons.prices, 'Prices', "When it's a good time to sell your crop."),
                const Spacer(),
                AppButton(
                  label: 'Turn on notifications',
                  size: AppButtonSize.large,
                  expand: true,
                  loading: _asking,
                  onPressed: _turnOn,
                ),
                SizedBox(height: s.s2),
                AppButton(
                  label: 'Not now',
                  variant: AppButtonVariant.ghost,
                  size: AppButtonSize.large,
                  expand: true,
                  onPressed: _asking ? null : _notNow,
                ),
                SizedBox(height: s.s2),
                Text(
                  'Your phone will ask you to confirm next',
                  textAlign: TextAlign.center,
                  style: context.type.caption.copyWith(color: c.textTertiary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
