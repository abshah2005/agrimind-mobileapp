import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/time/day_key.dart';
import '../../../../core/ui/ui.dart';
import '../../../fields/fields.dart';
import '../../models/pump_status.dart';

/// The active run: who started it, how far along it is and the estimated time left.
class RunCard extends StatelessWidget {
  const RunCard({super.key, required this.status});

  final PumpStatus status;

  @override
  Widget build(BuildContext context) {
    final started = status.startedAt;
    final by = switch (status.trigger) {
      RunTrigger.auto => 'by automatic mode',
      RunTrigger.override => 'by the agriculture office',
      _ => 'by hand',
    };
    final delivered = (status.progress * status.plannedLitres).round();
    final total = status.plannedMinutes;
    final elapsed = status.elapsedMinutes ?? 0;
    final left = total == null ? null : Duration(minutes: (total - elapsed).clamp(0, total).round());

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            title: status.stopping ? 'Stopping' : 'Watering now',
            subtitle: started == null ? null : 'Started ${PkTime.hm(started)} $by',
          ),
          SizedBox(height: context.space.s3),
          ThinProgressBar(
              value: status.progress, color: context.colors.chart1, semanticLabel: 'Planned water delivered'),
          SizedBox(height: context.space.s2),
          Row(
            children: [
              Expanded(
                child: Text(
                  'About ${Fmt.grouped(delivered)} of ${Fmt.grouped(status.plannedLitres)} L',
                  style: context.type.bodySm,
                ),
              ),
              if (left != null && !status.stopping)
                Text('${Fmt.duration(left)} left',
                    style: context.type.bodySm.copyWith(color: context.colors.textTertiary)),
            ],
          ),
        ],
      ),
    );
  }
}
