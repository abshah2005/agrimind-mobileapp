/// Public API of the irrigation feature.
library;

export 'application/irrigation_providers.dart'
    show
        fieldWeatherProvider,
        irrigationAdviceProvider,
        policyResultsProvider,
        pumpStartsProvider,
        skipTodayProvider,
        whatIfAdviceProvider;
export 'data/irrigation_repository.dart' show irrigationRepositoryProvider, IrrigationRepository;
export 'irrigation_routes.dart';
export 'models/irrigation_advice.dart';
export 'models/policy_result.dart';
export 'models/weather_forecast.dart';
export 'presentation/irrigation_screen.dart' show IrrigationScreen;
