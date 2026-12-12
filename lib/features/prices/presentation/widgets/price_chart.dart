import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/time/day_key.dart';
import '../../models/price_forecast.dart';
import '../../models/price_history.dart';

/// Mandi price history with the forecast after it: the median as a dashed line and the 80%
/// range as a flat band. Design rules: no gradient fill, horizontal gridlines only.
class PriceChart extends StatelessWidget {
  const PriceChart({super.key, required this.history, this.forecast, this.height = 220});

  final PriceHistory history;
  final PriceForecast? forecast;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final points = history.points;
    if (points.length < 2) {
      return SizedBox(height: height, child: Center(child: Text('Not enough prices yet', style: context.type.bodySm)));
    }
    final start = points.first.date;
    double x(DayKey d) => start.daysUntil(d).toDouble();

    final line = [for (final p in points) FlSpot(x(p.date), p.price.toDouble())];
    final path = forecast?.path ?? const <PriceDay>[];
    // The forecast starts from the last known price so the two lines join.
    final last = points.last;
    final median = [
      if (path.isNotEmpty) FlSpot(x(last.date), last.price.toDouble()),
      for (final d in path) FlSpot(x(d.date), d.median.toDouble()),
    ];
    final low = [
      if (path.isNotEmpty) FlSpot(x(last.date), last.price.toDouble()),
      for (final d in path) FlSpot(x(d.date), d.low.toDouble()),
    ];
    final high = [
      if (path.isNotEmpty) FlSpot(x(last.date), last.price.toDouble()),
      for (final d in path) FlSpot(x(d.date), d.high.toDouble()),
    ];

    final ys = [...line, ...low, ...high].map((s) => s.y);
    final minY = ys.reduce(math.min);
    final maxY = ys.reduce(math.max);
    final pad = math.max((maxY - minY) * 0.08, 100);
    final yMin = math.max(0, minY - pad).toDouble();
    final yMax = (maxY + pad).toDouble();
    final maxX = [...line, ...median].map((s) => s.x).reduce(math.max);
    final spanDays = maxX;
    final tick = context.type.caption.copyWith(color: c.textTertiary);

    String xLabel(double v) {
      final d = start.addDays(v.round());
      return spanDays > 120 ? d.monthYearLabel : d.shortLabel;
    }

    final band = forecast == null
        ? 'none'
        : '${Fmt.rupees(forecast!.rangeLow)} to ${Fmt.rupees(forecast!.rangeHigh)} by ${forecast!.forecastDate.shortLabel}';
    return Semantics(
      label: 'Price chart. Latest ${Fmt.rupees(last.price)} on ${last.date.shortLabel}. Forecast range $band.',
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: LineChart(
          duration: context.motion.standard,
          LineChartData(
            minX: 0,
            maxX: maxX,
            minY: yMin,
            maxY: yMax,
            lineTouchData: const LineTouchData(enabled: false),
            borderData: FlBorderData(show: false),
            gridData: FlGridData(
              drawVerticalLine: false,
              horizontalInterval: (yMax - yMin) / 4,
              getDrawingHorizontalLine: (_) => FlLine(color: c.chartGrid, strokeWidth: 1),
            ),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 44,
                  interval: (yMax - yMin) / 4,
                  getTitlesWidget: (v, meta) =>
                      v == meta.max || v == meta.min ? const SizedBox.shrink() : Text(Fmt.grouped(v), style: tick),
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 22,
                  interval: maxX / 3 <= 0 ? 1 : maxX / 3,
                  getTitlesWidget: (v, meta) => v == meta.max
                      ? const SizedBox.shrink()
                      : Padding(padding: const EdgeInsets.only(top: 4), child: Text(xLabel(v), style: tick)),
                ),
              ),
            ),
            betweenBarsData: [
              if (path.isNotEmpty) BetweenBarsData(fromIndex: 1, toIndex: 2, color: c.chart1.withValues(alpha: 0.12)),
            ],
            lineBarsData: [
              LineChartBarData(
                spots: line,
                color: c.chart1,
                barWidth: 2,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
              ),
              LineChartBarData(
                  spots: low.isEmpty ? [line.last] : low,
                  color: Colors.transparent,
                  barWidth: 0,
                  dotData: const FlDotData(show: false)),
              LineChartBarData(
                  spots: high.isEmpty ? [line.last] : high,
                  color: Colors.transparent,
                  barWidth: 0,
                  dotData: const FlDotData(show: false)),
              if (median.isNotEmpty)
                LineChartBarData(
                  spots: median,
                  color: c.chart1,
                  barWidth: 2,
                  dashArray: const [5, 4],
                  dotData: const FlDotData(show: false),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
