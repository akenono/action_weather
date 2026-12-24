import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../cities/domain/city_location.dart';
import '../../data/sources/met_no_source.dart';
import '../../data/sources/open_meteo_source.dart';
import '../../data/weather_aggregator_repo.dart';
import '../../domain/models/unified_weather.dart';
import '../../domain/services/action_advice_engine.dart';

final dioProvider = Provider((ref) => DioClient.create());

final weatherAggregatorProvider = Provider<WeatherAggregatorRepository>((ref) {
  final dio = ref.watch(dioProvider);
  return WeatherAggregatorRepository(
    primarySource: OpenMeteoSource(dio),
    secondarySource: MetNoSource(dio),
    adviceEngine: ActionAdviceEngine(),
  );
});

final cityWeatherProvider =
FutureProvider.family<UnifiedWeather, CityLocation>((ref, city) async {
  final repo = ref.watch(weatherAggregatorProvider);
  return repo.getAggregatedWeather(city);
});