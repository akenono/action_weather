import '../../cities/domain/city_location.dart';
import '../domain/models/unified_weather.dart';
import '../domain/models/weather_enums.dart';
import '../domain/services/action_advice_engine.dart';
import 'sources/open_meteo_source.dart';
import 'sources/met_no_source.dart';
import 'sources/weather_source.dart';

class WeatherAggregatorRepository {
  final OpenMeteoSource _primarySource;
  final MetNoSource _secondarySource;
  final ActionAdviceEngine _adviceEngine;

  WeatherAggregatorRepository({
    required OpenMeteoSource primarySource,
    required MetNoSource secondarySource,
    required ActionAdviceEngine adviceEngine,
  })  : _primarySource = primarySource,
        _secondarySource = secondarySource,
        _adviceEngine = adviceEngine;

  Future<UnifiedWeather> getAggregatedWeather(CityLocation city) async {
    // Запускаем оба источника параллельно; если второй недоступен, не роняем экран
    final results = await Future.wait<RawSourceForecast?>([
      _primarySource.fetchForecast(city),
      _secondarySource
          .fetchForecast(city)
          .then<RawSourceForecast?>((v) => v)
          .catchError((_) => null),
    ]);

    final primary = results[0]!;
    final secondary = results[1];

    double mergedTemp = primary.currentTempCelsius;
    double mergedWind = primary.details.windSpeedMs;
    int confidence = 78;
    final List<String> activeSources = [primary.sourceName];
    String? discrepancyWarning;

    if (secondary != null) {
      activeSources.add(secondary.sourceName);
      mergedTemp =
          (primary.currentTempCelsius + secondary.currentTempCelsius) / 2.0;
      mergedWind =
          (primary.details.windSpeedMs + secondary.details.windSpeedMs) / 2.0;

      // Расчёт точности на основе расхождения температур и осадков
      final tempDiff =
      (primary.currentTempCelsius - secondary.currentTempCelsius).abs();
      final primaryPrecip = _isPrecipitation(primary.currentCondition);
      final secondaryPrecip = _isPrecipitation(secondary.currentCondition);

      int penalty = (tempDiff * 4).round();
      if (primaryPrecip != secondaryPrecip) {
        penalty += 14;
        discrepancyWarning = secondaryPrecip
            ? '${secondary.sourceName} допускает осадки в ближайшие часы'
            : '${primary.sourceName} ожидает осадки, но ${secondary.sourceName} прогнозирует сухую погоду';
      }

      confidence = (98 - penalty).clamp(55, 99);
    }

    // Усредняем почасовую температуру там, где совпадают часы
    final List<HourlyForecast> mergedHourly = primary.hourly.map((h) {
      if (secondary == null) return h;
      final match = secondary.hourly.cast<HourlyForecast?>().firstWhere(
            (sh) =>
        sh!.time.year == h.time.year &&
            sh.time.month == h.time.month &&
            sh.time.day == h.time.day &&
            sh.time.hour == h.time.hour,
        orElse: () => null,
      );
      if (match == null) return h;

      return HourlyForecast(
        time: h.time,
        tempCelsius: (h.tempCelsius + match.tempCelsius) / 2.0,
        feelsLikeCelsius: h.feelsLikeCelsius,
        condition: h.condition,
        precipitationProbability:
        ((h.precipitationProbability + match.precipitationProbability) / 2)
            .round(),
        precipitationMm: (h.precipitationMm + match.precipitationMm) / 2.0,
        windSpeedMs: (h.windSpeedMs + match.windSpeedMs) / 2.0,
        pressureMmHg: h.pressureMmHg,
      );
    }).toList();

    final updatedDetails = CurrentDayDetails(
      feelsLikeCelsius: primary.details.feelsLikeCelsius,
      humidityPercent: primary.details.humidityPercent,
      pressureMmHg: primary.details.pressureMmHg,
      pressureTrend: primary.details.pressureTrend,
      windSpeedMs: mergedWind,
      windGustMs: primary.details.windGustMs,
      windDirectionDegrees: primary.details.windDirectionDegrees,
      uvIndex: primary.details.uvIndex,
      airQualityIndex: primary.details.airQualityIndex,
      visibilityKm: primary.details.visibilityKm,
      sunrise: primary.details.sunrise,
      sunset: primary.details.sunset,
    );

    final todayAdvices = _adviceEngine.generateTodayAdvices(
      currentTemp: mergedTemp,
      details: updatedDetails,
      hourly: mergedHourly,
    );

    final dailyWithAdvice = primary.daily.map((day) {
      return DailyForecast(
        date: day.date,
        condition: day.condition,
        minTempCelsius: day.minTempCelsius,
        maxTempCelsius: day.maxTempCelsius,
        precipitationProbability: day.precipitationProbability,
        maxWindSpeedMs: day.maxWindSpeedMs,
        uvIndexMax: day.uvIndexMax,
        primaryAdvice: _adviceEngine.generateDailyAdvice(day),
      );
    }).toList();

    return UnifiedWeather(
      cityId: city.id,
      fetchedAt: DateTime.now(),
      currentTempCelsius: mergedTemp,
      currentCondition: primary.currentCondition,
      summaryText: _conditionLabel(primary.currentCondition),
      reliability: SourceReliability(
        confidencePercent: confidence,
        activeSources: activeSources,
        discrepancyWarning: discrepancyWarning,
      ),
      details: updatedDetails,
      todayAdvices: todayAdvices,
      hourly: mergedHourly,
      daily: dailyWithAdvice,
    );
  }

  bool _isPrecipitation(WeatherCondition c) {
    return c == WeatherCondition.drizzle ||
        c == WeatherCondition.rain ||
        c == WeatherCondition.heavyRain ||
        c == WeatherCondition.snow ||
        c == WeatherCondition.sleet ||
        c == WeatherCondition.thunderstorm;
  }

  String _conditionLabel(WeatherCondition c) {
    switch (c) {
      case WeatherCondition.clear:
        return 'Ясно';
      case WeatherCondition.partlyCloudy:
        return 'Переменная облачность';
      case WeatherCondition.cloudy:
        return 'Пасмурно';
      case WeatherCondition.fog:
        return 'Туман';
      case WeatherCondition.drizzle:
        return 'Морось';
      case WeatherCondition.rain:
        return 'Дождь';
      case WeatherCondition.heavyRain:
        return 'Сильный дождь';
      case WeatherCondition.snow:
        return 'Снег';
      case WeatherCondition.sleet:
        return 'Мокрый снег';
      case WeatherCondition.thunderstorm:
        return 'Гроза';
      case WeatherCondition.windy:
        return 'Ветрено';
    }
  }
}