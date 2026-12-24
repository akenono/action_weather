import '../../../cities/domain/city_location.dart';
import '../../domain/models/unified_weather.dart';
import '../../domain/models/weather_enums.dart';

class RawSourceForecast {
  final String sourceName;
  final double currentTempCelsius;
  final WeatherCondition currentCondition;
  final CurrentDayDetails details;
  final List<HourlyForecast> hourly;
  final List<DailyForecast> daily;

  const RawSourceForecast({
    required this.sourceName,
    required this.currentTempCelsius,
    required this.currentCondition,
    required this.details,
    required this.hourly,
    required this.daily,
  });
}

abstract class WeatherSource {
  String get name;
  Future<RawSourceForecast> fetchForecast(CityLocation city);
}