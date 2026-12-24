import 'package:dio/dio.dart';
import '../../../cities/domain/city_location.dart';
import '../../domain/models/unified_weather.dart';
import '../../domain/models/weather_enums.dart';
import 'weather_source.dart';

class OpenMeteoSource implements WeatherSource {
  final Dio _dio;

  OpenMeteoSource(this._dio);

  @override
  String get name => 'Open-Meteo';

  @override
  Future<RawSourceForecast> fetchForecast(CityLocation city) async {
    final response = await _dio.get(
      'https://api.open-meteo.com/v1/forecast',
      queryParameters: {
        'latitude': city.latitude,
        'longitude': city.longitude,
        'current':
        'temperature_2m,relative_humidity_2m,apparent_temperature,weather_code,surface_pressure,wind_speed_10m,wind_direction_10m,wind_gusts_10m',
        'hourly':
        'temperature_2m,apparent_temperature,precipitation_probability,precipitation,weather_code,surface_pressure,wind_speed_10m,visibility,uv_index',
        'daily':
        'weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,uv_index_max,precipitation_probability_max,wind_speed_10m_max',
        'wind_speed_unit': 'ms',
        'timezone': 'auto',
        'forecast_days': 7,
      },
    );

    final data = response.data as Map<String, dynamic>;
    final current = data['current'] as Map<String, dynamic>;
    final hourlyJson = data['hourly'] as Map<String, dynamic>;
    final dailyJson = data['daily'] as Map<String, dynamic>;

    // Почасовой прогноз (начиная с текущего часа)
    final times = (hourlyJson['time'] as List).cast<String>();
    final temps = (hourlyJson['temperature_2m'] as List).cast<num>();
    final feels = (hourlyJson['apparent_temperature'] as List).cast<num>();
    final precipProbs =
    (hourlyJson['precipitation_probability'] as List).cast<num?>();
    final precips = (hourlyJson['precipitation'] as List).cast<num>();
    final codes = (hourlyJson['weather_code'] as List).cast<num>();
    final pressures = (hourlyJson['surface_pressure'] as List).cast<num>();
    final winds = (hourlyJson['wind_speed_10m'] as List).cast<num>();
    final visibilities = (hourlyJson['visibility'] as List).cast<num?>();
    final uvList = (hourlyJson['uv_index'] as List).cast<num?>();

    final now = DateTime.now();
    final List<HourlyForecast> hourlyList = [];
    double currentUv = 0;
    double currentVisibilityKm = 10.0;

    for (int i = 0; i < times.length; i++) {
      final dt = DateTime.parse(times[i]);
      if (dt.isBefore(now.subtract(const Duration(hours: 1)))) continue;

      if (hourlyList.isEmpty) {
        currentUv = (uvList[i] ?? 0).toDouble();
        currentVisibilityKm = ((visibilities[i] ?? 10000) / 1000.0);
      }

      hourlyList.add(
        HourlyForecast(
          time: dt,
          tempCelsius: temps[i].toDouble(),
          feelsLikeCelsius: feels[i].toDouble(),
          condition: _mapWmoCode(codes[i].toInt()),
          precipitationProbability: (precipProbs[i] ?? 0).toInt(),
          precipitationMm: precips[i].toDouble(),
          windSpeedMs: winds[i].toDouble(),
          pressureMmHg: _hpaToMmHg(pressures[i].toDouble()),
        ),
      );
      if (hourlyList.length >= 48) break;
    }

    // Тренд давления по ближайшим 6 часам
    final currentPressure =
    _hpaToMmHg((current['surface_pressure'] as num).toDouble());
    PressureTrend trend = PressureTrend.steady;
    if (hourlyList.length >= 6) {
      final diff = hourlyList[5].pressureMmHg - currentPressure;
      if (diff >= 2) trend = PressureTrend.rising;
      if (diff <= -2) trend = PressureTrend.falling;
    }

    // Дневной прогноз на 7 дней
    final dTimes = (dailyJson['time'] as List).cast<String>();
    final dCodes = (dailyJson['weather_code'] as List).cast<num>();
    final dMax = (dailyJson['temperature_2m_max'] as List).cast<num>();
    final dMin = (dailyJson['temperature_2m_min'] as List).cast<num>();
    final dProb =
    (dailyJson['precipitation_probability_max'] as List).cast<num?>();
    final dWind = (dailyJson['wind_speed_10m_max'] as List).cast<num>();
    final dUv = (dailyJson['uv_index_max'] as List).cast<num?>();
    final sunrises = (dailyJson['sunrise'] as List).cast<String>();
    final sunsets = (dailyJson['sunset'] as List).cast<String>();

    final List<DailyForecast> dailyList = [];
    for (int i = 0; i < dTimes.length; i++) {
      dailyList.add(
        DailyForecast(
          date: DateTime.parse(dTimes[i]),
          condition: _mapWmoCode(dCodes[i].toInt()),
          minTempCelsius: dMin[i].toDouble(),
          maxTempCelsius: dMax[i].toDouble(),
          precipitationProbability: (dProb[i] ?? 0).toInt(),
          maxWindSpeedMs: dWind[i].toDouble(),
          uvIndexMax: (dUv[i] ?? 0).toDouble(),
        ),
      );
    }

    final details = CurrentDayDetails(
      feelsLikeCelsius: (current['apparent_temperature'] as num).toDouble(),
      humidityPercent: (current['relative_humidity_2m'] as num).toInt(),
      pressureMmHg: currentPressure,
      pressureTrend: trend,
      windSpeedMs: (current['wind_speed_10m'] as num).toDouble(),
      windGustMs: (current['wind_gusts_10m'] as num).toDouble(),
      windDirectionDegrees: (current['wind_direction_10m'] as num).toInt(),
      uvIndex: currentUv,
      visibilityKm: currentVisibilityKm,
      sunrise: DateTime.parse(sunrises.first),
      sunset: DateTime.parse(sunsets.first),
    );

    return RawSourceForecast(
      sourceName: name,
      currentTempCelsius: (current['temperature_2m'] as num).toDouble(),
      currentCondition: _mapWmoCode((current['weather_code'] as num).toInt()),
      details: details,
      hourly: hourlyList,
      daily: dailyList,
    );
  }

  int _hpaToMmHg(double hpa) => (hpa * 0.750062).round();

  WeatherCondition _mapWmoCode(int code) {
    if (code == 0) return WeatherCondition.clear;
    if (code == 1 || code == 2) return WeatherCondition.partlyCloudy;
    if (code == 3) return WeatherCondition.cloudy;
    if (code == 45 || code == 48) return WeatherCondition.fog;
    if (code >= 51 && code <= 57) return WeatherCondition.drizzle;
    if (code == 61 || code == 63 || code == 80 || code == 81) {
      return WeatherCondition.rain;
    }
    if (code == 65 || code == 82) return WeatherCondition.heavyRain;
    if (code == 66 || code == 67 || code == 77) return WeatherCondition.sleet;
    if ((code >= 71 && code <= 75) || code == 85 || code == 86) {
      return WeatherCondition.snow;
    }
    if (code >= 95) return WeatherCondition.thunderstorm;
    return WeatherCondition.partlyCloudy;
  }
}