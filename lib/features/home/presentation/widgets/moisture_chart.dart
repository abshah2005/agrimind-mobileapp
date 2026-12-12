import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/time/day_key.dart';
import '../../../fields/fields.dart';

/// Soil moisture over time with the irrigation trigger as a dashed line.
/// Design rule: fl_chart LineChart, no gradient fill, horizontal gridlines only.
class MoistureChart extends StatelessWidget {
  const MoistureChart({super.key, required this.points, required this.trigger, this.height = 140});

  final List<SensorPoint> points;
  final double trigger;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (points.length < 2) {
      return SizedBox(
        height: height,
        child: Center(child: Text('Not enough readings yet', style: context.type.bodySm)),
      );
    }
    final t0 = points.first.time.millisecondsSinceEpoch.toDouble();
    final spots = [
      for (final p in points) FlSpot((p.time.millisecondsSinceEpoch - t0) / 60000, p.moisture),
    ];
    final values = points.map((p) => p.moisture);
    final minY = ([...values, trigger].reduce((a, b) => a < b ? a : b) - 5).clamp(0, 100).floorToDouble();
    final maxY = ([...values, trigger].reduce((a, b) => a > b ? a : b) + 5).clamp(0, 100).ceilToDouble();
    final last = points.last;
    final tick = context.type.caption.copyWith(color: c.textTertiary);

    return Semantics(
      label:
          'Soil moisture chart. Latest ${last.moisture.toStringAsFixed(0)}%, trigger ${trigger.toStringAsFixed(0)}%.',
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: LineChart(
          duration: context.motion.standard,
          LineChartData(
            minY: minY,
            maxY: maxY,
            lineTouchData: const LineTouchData(enabled: false),
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: ((maxY - minY) / 3).clamp(1, 100),
              getDrawingHorizontalLine: (_) => FlLine(color: c.chartGrid, strokeWidth: 1),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 32,
                  interval: ((maxY - minY) / 3).clamp(1, 100),
                  getTitlesWidget: (v, meta) => Text('${v.round()}%', style: tick),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 22,
                  interval: spots.last.x / 3 <= 0 ? 1 : spots.last.x / 3,
                  getTitlesWidget: (v, meta) {
                    final time = DateTime.fromMillisecondsSinceEpoch(t0.toInt() + (v * 60000).round(), isUtc: true);
                    return Padding(padding: const EdgeInsets.only(top: 4), child: Text(PkTime.hm(time), style: tick));
                  },
                ),
              ),
            ),
            extraLinesData: ExtraLinesData(horizontalLines: [
              HorizontalLine(y: trigger, color: c.chartThreshold, strokeWidth: 1.5, dashArray: const [6, 4]),
            ]),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                isCurved: true,
                curveSmoothness: 0.2,
                preventCurveOverShooting: true,
                color: c.chart1,
                barWidth: 2,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(show: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
