import 'package:flutter/material.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/format/fmt.dart';
import '../../../../core/time/day_key.dart';
import '../../../../core/ui/ui.dart';
import '../../models/weather_forecast.dart';

/// "7-day forecast" (design: M-Irrigation): one column per day, today highlighted, rainy days'
/// rain in the info colour.
class ForecastCard extends StatelessWidget {
  const ForecastCard({super.key, required this.forecast, required this.today});

  final WeatherForecast forecast;
  final DayKey today;

  @override
  Widget build(BuildContext context) {
    final days = forecast.days.take(7).toList();
    final subtitle = [
      if (forecast.place.isNotEmpty) forecast.place,
      if (forecast.isDefaultLocation) 'default region',
      if (forecast.stale) 'last saved forecast',
    ].join(' · ');
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeader(
            title: '7-day forecast',
            subtitle: subtitle.isEmpty ? null : subtitle,
            trailing: Text(_sourceName(forecast.source),
                style: context.type.caption.copyWith(color: context.colors.textTertiary)),
          ),
          SizedBox(height: context.space.s3),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) SizedBox(width: context.space.s1),
                  _DayColumn(day: days[i], isToday: days[i].date == today),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _sourceName(String source) => switch (source.toLowerCase()) {
        final s when s.contains('open-meteo') || s.contains('openmeteo') => 'Open-Meteo',
        final s when s.contains('met') && s.contains('no') => 'MET Norway',
        _ => source,
      };
}

class _DayColumn extends StatelessWidget {
  const _DayColumn({required this.day, required this.isToday});

  final WeatherDay day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rainy = day.rainMm >= 0.1;
    final label = isToday ? 'Today' : day.date.weekdayShort;
    return Semantics(
      label: '$label, ${day.tempC.round()} degrees, ${Fmt.decimal(day.rainMm)} millimetres of rain',
      excludeSemantics: true,
      child: Container(
        width: 64,
        padding: EdgeInsets.symmetric(vertical: context.space.s2 + 2),
        decoration: BoxDecoration(
          color: isToday ? c.subtle : Colors.transparent,
          borderRadius: context.shape.controlRadius,
        ),
        child: Column(
          children: [
            Text(label, style: context.type.label.copyWith(color: isToday ? c.textPrimary : c.textTertiary)),
            SizedBox(height: context.space.s1 + 2),
            Text('${day.tempC.round()}°', style: context.type.bodyStrong),
            SizedBox(height: context.space.s1 + 2),
            Text(
              '${Fmt.decimal(day.rainMm)} mm',
              style: context.type.caption.copyWith(color: rainy ? c.info.fg : c.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
