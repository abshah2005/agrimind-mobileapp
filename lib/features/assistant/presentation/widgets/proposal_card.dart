import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/time/day_key.dart';
import '../../../../core/ui/ui.dart';
import '../../application/assistant_wording.dart';
import '../../models/assistant_models.dart';

/// A pump proposal inside a reply. Nothing moves until the farmer confirms, and the backend
/// checks safety and quota again on confirm.
class ProposalCard extends StatelessWidget {
  const ProposalCard({
    super.key,
    required this.action,
    required this.now,
    required this.busy,
    required this.onConfirm,
    required this.onCancel,
  });

  final AssistantAction action;
  final DateTime now;
  final bool busy;
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final open = action.isOpenAt(now);
    final expired = action.status == ActionStatus.pending && !open;
    final start = action.kind == ActionKind.pumpStart;
    return Container(
      margin: EdgeInsets.only(top: context.space.s3),
      padding: EdgeInsets.all(context.space.s3),
      decoration: BoxDecoration(
        color: context.colors.subtle,
        borderRadius: context.shape.controlRadius,
        border: Border.all(color: context.colors.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(start ? 'Start pump?' : 'Stop pump?', style: context.type.bodyStrong),
          if (action.summary.isNotEmpty) ...[
            SizedBox(height: context.space.s1),
            Text(action.summary, style: context.type.bodySm),
          ],
          if (start && action.adviceSaysNoIrrigation) ...[
            SizedBox(height: context.space.s1),
            Text(
              'The advice for today is not to irrigate. AgriMind checks again when you confirm.',
              style: context.type.bodySm.copyWith(color: context.colors.warning.fg),
            ),
          ],
          SizedBox(height: context.space.s3),
          if (open)
            Wrap(
              spacing: context.space.s2,
              runSpacing: context.space.s2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                AppButton(
                  label: 'Confirm',
                  icon: AppIcons.check,
                  size: AppButtonSize.small,
                  variant: start ? AppButtonVariant.primary : AppButtonVariant.danger,
                  loading: busy,
                  onPressed: onConfirm,
                ),
                AppButton(
                  label: 'Cancel',
                  size: AppButtonSize.small,
                  variant: AppButtonVariant.secondary,
                  onPressed: busy ? null : onCancel,
                ),
                Text(
                  'Expires ${PkTime.hm(action.expiresAt)}',
                  style: context.type.caption.copyWith(color: context.colors.textTertiary),
                ),
              ],
            )
          else
            Builder(builder: (context) {
              final (label, tone) = actionOutcome(action, expired: expired);
              return Semantics(liveRegion: true, child: StatusText(label: label, tone: tone, dot: true));
            }),
        ],
      ),
    );
  }
}
