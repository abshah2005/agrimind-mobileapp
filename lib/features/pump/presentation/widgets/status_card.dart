import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/ui/ui.dart';
import '../../../fields/fields.dart';
import '../../models/pump_status.dart';

/// Pump, sensor and mode (design: M-Pump first card).
class PumpStatusCard extends StatelessWidget {
  const PumpStatusCard({super.key, required this.status, required this.switchingMode, required this.onModeChanged});

  final PumpStatus status;
  final bool switchingMode;
  final ValueChanged<PumpMode> onModeChanged;

  @override
  Widget build(BuildContext context) {
    final (pumpLabel, pumpTone) = status.stopping
        ? ('Stopping', Tone.warning)
        : status.running
            ? ('Running', Tone.success)
            : ('Idle', Tone.neutral);
    final (sensorNote, sensorLabel, sensorTone) = !status.hasDevice
        ? ('No sensor on this field', 'None', Tone.neutral)
        : status.deviceOnline
            ? ('Live readings', 'Online', Tone.success)
            : ('Using the simulator', 'Offline', Tone.warning);
    final auto = status.mode == PumpMode.auto;

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Row(
            title: 'Pump',
            subtitle: status.litresPerMinute > 0 ? 'About ${Fmt.grouped(status.litresPerMinute)} L per minute' : null,
            trailing: AppBadge(label: pumpLabel, tone: pumpTone, dot: true),
          ),
          Divider(height: 1, color: context.colors.borderSubtle),
          _Row(
              title: 'Sensor',
              subtitle: sensorNote,
              trailing: AppBadge(label: sensorLabel, tone: sensorTone, dot: true)),
          Divider(height: 1, color: context.colors.borderSubtle),
          Padding(
            padding: EdgeInsets.all(context.space.s4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text('Mode', style: context.type.bodyStrong)),
                    if (switchingMode)
                      Padding(
                        padding: EdgeInsets.only(right: context.space.s2),
                        child: SizedBox.square(
                          dimension: context.shape.iconSm,
                          child: const CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    AppSegmented<PumpMode>(
                      semanticLabel: 'Pump mode',
                      segments: const [(PumpMode.manual, 'Manual'), (PumpMode.auto, 'Automatic')],
                      selected: status.mode,
                      onChanged: (m) {
                        if (m != status.mode && !switchingMode) onModeChanged(m);
                      },
                    ),
                  ],
                ),
                SizedBox(height: context.space.s2),
                Text(
                  auto
                      ? 'AgriMind starts the pump when the soil is dry and your quota allows'
                      : 'The pump starts only when you press Start',
                  style: context.type.bodySm,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.title, required this.trailing, this.subtitle});

  final String title;
  final String? subtitle;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.symmetric(horizontal: context.space.s4, vertical: context.space.s3),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: context.type.bodyStrong),
                  if (subtitle != null)
                    Text(subtitle!, style: context.type.bodySm.copyWith(color: context.colors.textTertiary)),
                ],
              ),
            ),
            trailing,
          ],
        ),
      );
}
