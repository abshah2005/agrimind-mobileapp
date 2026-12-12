import 'package:agrimind/core/error/app_exception.dart';
import 'package:agrimind/core/error/result.dart';
import 'package:agrimind/features/fields/fields.dart';
import 'package:agrimind/features/irrigation/irrigation.dart';
import 'package:agrimind/features/prices/prices.dart';
import 'package:agrimind/features/quota/quota.dart';
import 'package:agrimind/core/time/day_key.dart';

import 'fixtures.dart' as fx;

/// In-memory repositories: widget tests run the real screens and providers without a backend.

class FakeFieldsRepository implements FieldsRepository {
  FakeFieldsRepository({List<Field>? fields, this.fail = false}) : fields = fields ?? [fx.field()];

  final List<Field> fields;
  final bool fail;

  @override
  Future<Result<List<Field>>> list() async => fail ? const Failure(NetworkException()) : Success(fields);

  @override
  Future<Result<SensorReading>> sensorReading(int fieldId) async => Success(
        SensorReading(
          fieldId: fieldId,
          soilMoisture: 23,
          temperature: 20,
          humidity: 56,
          simulated: true,
          timestamp: DateTime.utc(2026, 12, 11, 11, 59),
        ),
      );

  @override
  Future<Result<SensorHistory>> sensorHistory(int fieldId, {int hours = 24}) async => Success(
        SensorHistory(
          hours: hours,
          simulated: true,
          points: [
            for (var i = 0; i < 12; i++)
              SensorPoint(time: DateTime.utc(2026, 12, 11, i), moisture: 30 - i * 0.6, simulated: true),
          ],
        ),
      );
}

class FakeIrrigationRepository implements IrrigationRepository {
  /// What-if moistures asked for, in order.
  final List<double> whatIfAsked = [];

  @override
  Future<Result<IrrigationAdvice>> advice(int fieldId, {double? whatIfMoisture}) async {
    if (whatIfMoisture == null) return Success(fx.advice());
    whatIfAsked.add(whatIfMoisture);
    final dry = whatIfMoisture < 25;
    return Success(fx.advice(irrigate: dry, moisture: whatIfMoisture, mm: (25 - whatIfMoisture) * 5));
  }

  @override
  Future<Result<List<DateTime>>> pumpStarts(int fieldId) async => Success([DateTime.utc(2026, 12, 11, 4)]);

  @override
  Future<Result<List<PolicyResult>>> policyResults() async => const Success([
        PolicyResult(policy: 'LSTM policy', waterMm: 416, stressDays: 0, wastedMm: 16, savingPct: 38.4),
        PolicyResult(policy: 'Expert rule', waterMm: 400, stressDays: 0, wastedMm: 17, savingPct: 40.7),
        PolicyResult(policy: 'Fixed 30 mm every 5 days', waterMm: 675, stressDays: 7.5, wastedMm: 291, savingPct: 0),
      ]);

  @override
  Future<Result<WeatherForecast>> weather(int fieldId) async => Success(
        WeatherForecast(
          place: 'Lahore',
          isDefaultLocation: true,
          stale: false,
          source: 'open-meteo',
          fetchedAt: DateTime.utc(2026, 12, 11, 10),
          days: [
            WeatherDay(date: DayKey.parse('2026-12-11'), rainMm: 1.3, tempC: 20, et0Mm: 2.1),
            WeatherDay(date: DayKey.parse('2026-12-12'), rainMm: 0, tempC: 19, et0Mm: 2.0),
            for (var d = 13; d <= 17; d++)
              WeatherDay(date: DayKey.parse('2026-12-$d'), rainMm: 0, tempC: 18, et0Mm: 2.0),
          ],
        ),
      );
}

class FakePricesRepository implements PricesRepository {
  @override
  Future<Result<PriceForecast>> forecast(String crop) async => Success(fx.forecast());
}

class FakeQuotaRepository implements QuotaRepository {
  FakeQuotaRepository({this.fail = false});
  final bool fail;

  @override
  Future<Result<SeasonQuota>> forFarmer(String farmerAddress) async =>
      fail ? const Failure(ServerException('Ledger unreachable', 503)) : const Success(fx.quota);
}
