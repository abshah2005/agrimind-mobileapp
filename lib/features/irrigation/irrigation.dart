/// Public API of the irrigation feature.
library;

export 'application/irrigation_providers.dart' show irrigationAdviceProvider, fieldWeatherProvider;
export 'data/irrigation_repository.dart' show irrigationRepositoryProvider, IrrigationRepository;
export 'irrigation_routes.dart';
export 'models/irrigation_advice.dart';
export 'models/weather_forecast.dart';
export 'presentation/irrigation_screen.dart' show IrrigationScreen;
