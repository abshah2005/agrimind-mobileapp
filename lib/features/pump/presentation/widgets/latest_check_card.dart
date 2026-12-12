import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/time/day_key.dart';
import '../../../../core/ui/ui.dart';
import '../../models/pump_status.dart';

/// The backend's latest decision for the pump and a "Check now" button (design: M-Pump).
class LatestCheckCard extends StatelessWidget {
  const LatestCheckCard({super.key, required this.decision, required this.checking, required this.onCheck});

  final PumpDecision? decision;
  final bool checking;
  final VoidCallback? onCheck;

  @override
  Widget build(BuildContext context) {
    final d = decision;
    final (title, tone) = switch (d?.action) {
      null => ('Not checked yet', Tone.neutral),
      DecisionAction.start => ('Watering needed: ${Fmt.decimal(d!.waterMm)} mm', Tone.warning),
      DecisionAction.skip => ('No watering needed', Tone.success),
      DecisionAction.blockedQuota => ('Blocked: water quota used up', Tone.danger),
      DecisionAction.blockedQuotaUnverified => ('Blocked: quota could not be checked', Tone.danger),
    };
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            d == null ? 'Latest check' : 'Latest check · ${PkTime.hm(d.time)}',
            style: context.type.label.copyWith(color: context.colors.textTertiary),
          ),
          SizedBox(height: context.space.s1),
          Row(
            children: [
              StatusDot(tone: tone),
              SizedBox(width: context.space.s2),
              Expanded(child: Text(title, style: context.type.cardTitle)),
            ],
          ),
          if (d != null && d.reason.isNotEmpty) ...[
            SizedBox(height: context.space.s2),
            Text(d.reason, style: context.type.body.copyWith(color: context.colors.textSecondary)),
          ],
          SizedBox(height: context.space.s4),
          Align(
            alignment: Alignment.centerLeft,
            child: AppButton(
              label: 'Check now',
              icon: AppIcons.refresh,
              variant: AppButtonVariant.secondary,
              size: AppButtonSize.small,
              loading: checking,
              onPressed: onCheck,
            ),
          ),
        ],
      ),
    );
  }
}
