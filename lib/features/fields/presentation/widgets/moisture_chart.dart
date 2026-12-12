import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/time/day_key.dart';
import '../../models/sensor_reading.dart';

/// Soil moisture over time with the irrigation trigger as a dashed line and, optionally, a
/// ring on the line where the pump started ([wateredAt]).
/// Design rule: fl_chart LineChart, no gradient fill, horizontal gridlines only.
class MoistureChart extends StatelessWidget {
  const MoistureChart({
    super.key,
    required this.points,
    required this.trigger,
    this.wateredAt = const [],
    this.height = 140,
    this.showDates = false,
  });

  final List<SensorPoint> points;
  final double trigger;
  final List<DateTime> wateredAt;
  final double height;

  /// Label the time axis with dates ("11 Dec") instead of clock times (ranges over a day).
  final bool showDates;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (points.length < 2) {
      return SizedBox(
        height: height,
        child: Center(child: Text('Not enough readings yet. Check back in a minute.', style: context.type.bodySm)),
      );
    }
    final t0 = points.first.time.millisecondsSinceEpoch;
    final tEnd = points.last.time.millisecondsSinceEpoch;
    double x(DateTime t) => (t.millisecondsSinceEpoch - t0) / 60000;
    final spots = [for (final p in points) FlSpot(x(p.time), p.moisture)];

    // A watering mark sits on the line at the reading closest to the pump start.
    final marks = <FlSpot>[
      for (final w in wateredAt)
        if (w.millisecondsSinceEpoch >= t0 && w.millisecondsSinceEpoch <= tEnd)
          spots.reduce((a, b) => (a.x - x(w)).abs() <= (b.x - x(w)).abs() ? a : b),
    ];

    final values = [...points.map((p) => p.moisture), trigger];
    final minY = (values.reduce((a, b) => a < b ? a : b) - 5).clamp(0, 100).floorToDouble();
    final maxY = (values.reduce((a, b) => a > b ? a : b) + 5).clamp(0, 100).ceilToDouble();
    final yStep = ((maxY - minY) / 3).clamp(1, 100).toDouble();
    final xStep = spots.last.x / 3 <= 0 ? 1.0 : spots.last.x / 3;
    final tick = context.type.caption.copyWith(color: c.textTertiary);

    return Semantics(
      label: 'Soil moisture chart. Latest ${points.last.moisture.toStringAsFixed(0)}%, '
          'trigger ${trigger.toStringAsFixed(0)}%${marks.isEmpty ? '' : ', watered ${marks.length} times'}.',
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
              horizontalInterval: yStep,
              getDrawingHorizontalLine: (_) => FlLine(color: c.chartGrid, strokeWidth: 1),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 34,
                  interval: yStep,
                  getTitlesWidget: (v, meta) => Text('${v.round()}%', style: tick),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 22,
                  interval: xStep,
                  getTitlesWidget: (v, meta) {
                    final time = DateTime.fromMillisecondsSinceEpoch(t0 + (v * 60000).round(), isUtc: true);
                    final label = showDates ? DayKey.ofInstant(time).shortLabel : PkTime.hm(time);
                    return Padding(padding: const EdgeInsets.only(top: 4), child: Text(label, style: tick));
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
              if (marks.isNotEmpty)
                LineChartBarData(
                  spots: marks,
                  barWidth: 0,
                  color: Colors.transparent,
                  dotData: FlDotData(
                    getDotPainter: (spot, a, b, i) => FlDotCirclePainter(
                      radius: 4,
                      color: c.surface,
                      strokeColor: c.chart1,
                      strokeWidth: 2,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
