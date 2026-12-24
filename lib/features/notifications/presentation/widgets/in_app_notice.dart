import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/ui/ui.dart';
import '../../application/push_controller.dart';
import '../../models/push_message.dart';
import 'notification_tile.dart';

/// A notice that arrived while the app is open (design: M-InApp): a card that drops in under
/// the status bar, "View" opens it, swipe up or wait six seconds to dismiss.
class InAppNoticeHost extends ConsumerWidget {
  const InAppNoticeHost({super.key, required this.child, required this.onOpen});

  final Widget child;
  final void Function(PushMessage message) onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notice = ref.watch(foregroundNoticeProvider);
    final motion = context.motion;
    return Stack(
      children: [
        child,
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: SafeArea(
            bottom: false,
            child: AnimatedSwitcher(
              duration: motion.standard,
              switchInCurve: motion.enter,
              switchOutCurve: motion.exit,
              transitionBuilder: (child, animation) => SlideTransition(
                position: Tween(begin: const Offset(0, -1.2), end: Offset.zero).animate(animation),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: notice == null
                  ? const SizedBox.shrink(key: ValueKey('none'))
                  : _NoticeCard(
                      key: ValueKey(notice),
                      notice: notice,
                      onView: () {
                        ref.read(foregroundNoticeProvider.notifier).dismiss();
                        onOpen(notice);
                      },
                      onDismiss: () => ref.read(foregroundNoticeProvider.notifier).dismiss(),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({super.key, required this.notice, required this.onView, required this.onDismiss});

  final PushMessage notice;
  final VoidCallback onView;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = context.space;
    return Dismissible(
      key: const ValueKey('in-app-notice'),
      direction: DismissDirection.up,
      onDismissed: (_) => onDismiss(),
      child: Padding(
        padding: EdgeInsets.fromLTRB(s.s3, s.s2, s.s3, 0),
        child: Material(
          color: c.surface,
          elevation: 6,
          shadowColor: Colors.black26,
          borderRadius: context.shape.cardRadius,
          child: Semantics(
            liveRegion: true,
            container: true,
            child: Padding(
              padding: EdgeInsets.fromLTRB(s.s4, s.s3, s.s2, s.s3),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: EdgeInsets.only(top: s.s1 + 2),
                    child: StatusDot(tone: noticeTone(notice.severity)),
                  ),
                  SizedBox(width: s.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(notice.title ?? 'AgriMind', style: context.type.bodyStrong),
                        if ((notice.body ?? '').isNotEmpty) ...[
                          SizedBox(height: s.s1 / 2),
                          Text(notice.body!, style: context.type.bodySm, maxLines: 3, overflow: TextOverflow.ellipsis),
                        ],
                      ],
                    ),
                  ),
                  TextButton(onPressed: onView, child: const Text('View')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
