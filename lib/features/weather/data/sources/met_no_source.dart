import 'package:dio/dio.dart';
import '../../../cities/domain/city_location.dart';
import '../../domain/models/unified_weather.dart';
import '../../domain/models/weather_enums.dart';
import 'weather_source.dart';

class MetNoSource implements WeatherSource {
  final Dio _dio;

  MetNoSource(this._dio);

  @override
  String get name => 'MET Norway';

  @override
  Future<RawSourceForecast> fetchForecast(CityLocation city) async {
    final response = await _dio.get(
      'https://api.met.no/weatherapi/locationforecast/2.0/compact',
      queryParameters: {
        'lat': city.latitude.toStringAsFixed(4),
        'lon': city.longitude.toStringAsFixed(4),
      },
    );

    final data = response.data as Map<String, dynamic>;
    final properties = data['properties'] as Map<String, dynamic>;
    final timeseries = (properties['timeseries'] as List).cast();

    final List<HourlyForecast> hourlyList = [];

    for (final entry in timeseries.take(36)) {
      final time = DateTime.parse(entry['time'] as String).toLocal();
      final entryData = entry['data'] as Map<String, dynamic>;
      final instant = (entryData['instant'] as Map<String, dynamic>)['details']
      as Map<String, dynamic>;

      final next1h = entryData['next_1_hours'] as Map<String, dynamic>?;
      final next6h = entryData['next_6_hours'] as Map<String, dynamic>?;
      final summaryBlock = next1h ?? next6h;

      final symbolCode =
          (summaryBlock?['summary'] as Map<String, dynamic>?)?['symbol_code']
          as String? ??
              'partlycloudy_day';
      final precipAmount =
          ((summaryBlock?['details'] as Map<String, dynamic>?)?['precipitation_amount']
          as num?)
              ?.toDouble() ??
              0.0;

      final temp = (instant['air_temperature'] as num).toDouble();
      final wind = (instant['wind_speed'] as num?)?.toDouble() ?? 0.0;
      final pressureHpa =
          (instant['air_pressure_at_sea_level'] as num?)?.toDouble() ?? 1013.0;

      hourlyList.add(
        HourlyForecast(
          time: time,
          tempCelsius: temp,
          feelsLikeCelsius: temp,
          condition: _mapSymbol(symbolCode),
          precipitationProbability: precipAmount > 0.1 ? 75 : 10,
          precipitationMm: precipAmount,
          windSpeedMs: wind,
          pressureMmHg: (pressureHpa * 0.750062).round(),
        ),
      );
    }

    final firstEntry = timeseries.first['data'] as Map<String, dynamic>;
    final firstDetails =
    (firstEntry['instant'] as Map<String, dynamic>)['details']
    as Map<String, dynamic>;
    final firstHourly = hourlyList.first;

    return RawSourceForecast(
      sourceName: name,
      currentTempCelsius: firstHourly.tempCelsius,
      currentCondition: firstHourly.condition,
      details: CurrentDayDetails(
        feelsLikeCelsius: firstHourly.tempCelsius,
        humidityPercent:
        (firstDetails['relative_humidity'] as num?)?.toInt() ?? 50,
        pressureMmHg: firstHourly.pressureMmHg,
        pressureTrend: PressureTrend.steady,
        windSpeedMs: firstHourly.windSpeedMs,
        windGustMs: firstHourly.windSpeedMs,
        windDirectionDegrees:
        (firstDetails['wind_from_direction'] as num?)?.toInt() ?? 0,
        uvIndex: 0,
        visibilityKm: 10.0,
        sunrise: DateTime.now(),
        sunset: DateTime.now(),
      ),
      hourly: hourlyList,
      daily: const [],
    );
  }

  WeatherCondition _mapSymbol(String symbol) {
    if (symbol.contains('thunder')) return WeatherCondition.thunderstorm;
    if (symbol.contains('heavyrain')) return WeatherCondition.heavyRain;
    if (symbol.contains('sleet')) return WeatherCondition.sleet;
    if (symbol.contains('snow')) return WeatherCondition.snow;
    if (symbol.contains('rain')) return WeatherCondition.rain;
    if (symbol.contains('fog')) return WeatherCondition.fog;
    if (symbol.contains('cloudy') && !symbol.contains('partly')) {
      return WeatherCondition.cloudy;
    }
    if (symbol.contains('partlycloudy') || symbol.contains('fair')) {
      return WeatherCondition.partlyCloudy;
    }
    return WeatherCondition.clear;
  }
}