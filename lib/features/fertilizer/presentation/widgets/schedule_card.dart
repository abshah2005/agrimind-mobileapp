import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/time/day_key.dart';
import '../../../../core/ui/ui.dart';
import '../../models/fertilizer_plan.dart';

/// "Schedule": each dose for the whole field with its products (design: M-Fert).
class ScheduleCard extends StatelessWidget {
  const ScheduleCard(
      {super.key, required this.stages, required this.sownOn, required this.seasonTotalKg, this.overQuota = false});

  final List<FertilizerStage> stages;
  final DayKey sownOn;
  final double seasonTotalKg;
  final bool overQuota;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(context.space.s4, context.space.s3 + 2, context.space.s4, context.space.s2),
            child: const CardHeader(title: 'Schedule', subtitle: 'Whole field, in kg'),
          ),
          for (final s in stages) ...[
            Divider(height: 1, color: context.colors.borderSubtle),
            _StageBlock(stage: s, date: sownOn.addDays(s.day)),
          ],
          Divider(height: 1, color: context.colors.borderSubtle),
          Padding(
            padding: EdgeInsets.all(context.space.s4),
            child: Row(
              children: [
                Expanded(child: Text('Season total', style: context.type.bodyStrong)),
                Text('${Fmt.decimal(seasonTotalKg, places: 0)} kg', style: context.type.bodyStrong),
              ],
            ),
          ),
          if (overQuota)
            Padding(
              padding: EdgeInsets.fromLTRB(context.space.s4, 0, context.space.s4, context.space.s4),
              child: Text(
                'This is more than your fertilizer quota left for the season.',
                style: context.type.bodySm.copyWith(color: context.colors.warning.fg),
              ),
            ),
        ],
      ),
    );
  }
}

class _StageBlock extends StatelessWidget {
  const _StageBlock({required this.stage, required this.date});

  final FertilizerStage stage;
  final DayKey date;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (stage.status) {
      StageStatus.past => ('Past', Tone.neutral),
      StageStatus.due => ('Due now', Tone.warning),
      StageStatus.upcoming => (stage.daysLeft == 1 ? 'In 1 day' : 'In ${stage.daysLeft} days', Tone.info),
    };
    String kg(double v) => v <= 0 ? '–' : Fmt.decimal(v, places: 0);
    final faded = stage.status == StageStatus.past;
    final text = faded ? context.type.body.copyWith(color: context.colors.textSecondary) : context.type.body;

    return Padding(
      padding: EdgeInsets.all(context.space.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stage.name, style: context.type.bodyStrong),
                    Text('Day ${stage.day} · ${date.shortLabel}',
                        style: context.type.bodySm.copyWith(color: context.colors.textTertiary)),
                  ],
                ),
              ),
              AppBadge(label: label, tone: tone),
            ],
          ),
          SizedBox(height: context.space.s3),
          for (final (name, value) in [('Urea', stage.ureaKg), ('SSP', stage.sspKg), ('MOP', stage.mopKg)])
            Padding(
              padding: EdgeInsets.only(bottom: context.space.s1),
              child: Row(children: [Expanded(child: Text(name, style: text)), Text(kg(value), style: text)]),
            ),
          Row(
            children: [
              Expanded(child: Text('Total', style: context.type.bodyStrong)),
              Text(kg(stage.totalKg), style: context.type.bodyStrong),
            ],
          ),
        ],
      ),
    );
  }
}
