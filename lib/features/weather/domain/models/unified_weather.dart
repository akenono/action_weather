import 'action_advice.dart';
import 'weather_enums.dart';

class SourceReliability {
  final int confidencePercent;       // Например, 92 (%)
  final List<String> activeSources;  // ['Open-Meteo', 'WeatherAPI']
  final String? discrepancyWarning;  // Например: «Один источник ожидает дождь после 18:00»

  const SourceReliability({
    required this.confidencePercent,
    required this.activeSources,
    this.discrepancyWarning,
  });
}

class CurrentDayDetails {
  final double feelsLikeCelsius;
  final int humidityPercent;
  final int pressureMmHg;
  final PressureTrend pressureTrend;
  final double windSpeedMs;
  final double windGustMs;
  final int windDirectionDegrees;
  final double uvIndex;
  final int? airQualityIndex;        // Европейский или US AQI
  final double visibilityKm;
  final DateTime sunrise;
  final DateTime sunset;

  const CurrentDayDetails({
    required this.feelsLikeCelsius,
    required this.humidityPercent,
    required this.pressureMmHg,
    required this.pressureTrend,
    required this.windSpeedMs,
    required this.windGustMs,
    required this.windDirectionDegrees,
    required this.uvIndex,
    this.airQualityIndex,
    required this.visibilityKm,
    required this.sunrise,
    required this.sunset,
  });
}

class HourlyForecast {
  final DateTime time;
  final double tempCelsius;
  final double feelsLikeCelsius;
  final WeatherCondition condition;
  final int precipitationProbability;
  final double precipitationMm;
  final double windSpeedMs;
  final int pressureMmHg;

  const HourlyForecast({
    required this.time,
    required this.tempCelsius,
    required this.feelsLikeCelsius,
    required this.condition,
    required this.precipitationProbability,
    required this.precipitationMm,
    required this.windSpeedMs,
    required this.pressureMmHg,
  });
}

class DailyForecast {
  final DateTime date;
  final WeatherCondition condition;
  final double minTempCelsius;
  final double maxTempCelsius;
  final int precipitationProbability;
  final double maxWindSpeedMs;
  final double uvIndexMax;
  final ActionAdvice? primaryAdvice; // Краткий совет при раскрытии дня недели

  const DailyForecast({
    required this.date,
    required this.condition,
    required this.minTempCelsius,
    required this.maxTempCelsius,
    required this.precipitationProbability,
    required this.maxWindSpeedMs,
    required this.uvIndexMax,
    this.primaryAdvice,
  });
}

class UnifiedWeather {
  final String cityId;
  final DateTime fetchedAt;
  final double currentTempCelsius;
  final WeatherCondition currentCondition;
  final String summaryText;
  final SourceReliability reliability;
  final CurrentDayDetails details;
  final List<ActionAdvice> todayAdvices;
  final List<HourlyForecast> hourly; // На 24–48 часов
  final List<DailyForecast> daily;   // На 7 дней

  const UnifiedWeather({
    required this.cityId,
    required this.fetchedAt,
    required this.currentTempCelsius,
    required this.currentCondition,
    required this.summaryText,
    required this.reliability,
    required this.details,
    required this.todayAdvices,
    required this.hourly,
    required this.daily,
  });
}