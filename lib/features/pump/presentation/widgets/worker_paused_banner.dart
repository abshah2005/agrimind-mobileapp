import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/ui/ui.dart';

/// Calm notice while the server's background service is stopped: pumps cannot start and
/// automatic irrigation is paused. Stopping a running pump still works.
class WorkerPausedBanner extends StatelessWidget {
  const WorkerPausedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final warning = context.colors.warning;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: EdgeInsets.all(context.space.s4),
        decoration: BoxDecoration(
          color: warning.bg,
          borderRadius: context.shape.cardRadius,
          border: Border.all(color: warning.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(padding: EdgeInsets.only(top: context.space.s1 + 2), child: const StatusDot(tone: Tone.warning)),
            SizedBox(width: context.space.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Automatic irrigation is paused', style: context.type.bodyStrong.copyWith(color: warning.fg)),
                  SizedBox(height: context.space.s1 / 2),
                  Text('Pumps cannot be started right now. Stopping a pump still works.', style: context.type.bodySm),
                  Text(
                    'Khudkar aabpashi ruki hui hai, pump abhi start nahi ho sakta.',
                    style: context.type.bodySm.copyWith(color: context.colors.textTertiary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
