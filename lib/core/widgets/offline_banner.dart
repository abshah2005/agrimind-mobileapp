import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../connectivity/connectivity_provider.dart';
import '../design/tokens.dart';
import '../ui/app_icons.dart';

/// A slim strip at the top while the phone is offline. Informs, never blocks: screens keep
/// showing the last data they loaded.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final online = ref.watch(connectivityStatusProvider).value ?? true;
    final warning = context.colors.warning;
    return AnimatedSize(
      duration: context.motion.standard,
      curve: context.motion.inPlace,
      child: online
          ? const SizedBox(width: double.infinity)
          : Material(
              color: warning.bg,
              child: SafeArea(
                bottom: false,
                child: Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: context.space.s4, vertical: context.space.s2),
                    child: Row(
                      children: [
                        Icon(AppIcons.offline, size: context.shape.iconSm, color: warning.fg),
                        SizedBox(width: context.space.s2),
                        Expanded(
                          child: Text(
                            'You are offline. Showing the last data we loaded.',
                            style: context.type.bodySm.copyWith(color: warning.fg),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
