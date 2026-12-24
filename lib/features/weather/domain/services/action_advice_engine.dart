import '../models/action_advice.dart';
import '../models/unified_weather.dart';
import '../models/weather_enums.dart';

class ActionAdviceEngine {
  List<ActionAdvice> generateTodayAdvices({
    required double currentTemp,
    required CurrentDayDetails details,
    required List<HourlyForecast> hourly,
  }) {
    final List<ActionAdvice> advices = [];
    final next12Hours = hourly.take(12).toList();

    // 1. Проверка на грозу или сильный ливень в ближайшие 12 часов
    final stormHour = next12Hours.cast<HourlyForecast?>().firstWhere(
          (h) =>
      h!.condition == WeatherCondition.thunderstorm ||
          h.condition == WeatherCondition.heavyRain,
      orElse: () => null,
    );
    if (stormHour != null) {
      final hourStr = '${stormHour.time.hour.toString().padLeft(2, '0')}:00';
      advices.add(
        ActionAdvice(
          id: 'storm_alert',
          title: stormHour.condition == WeatherCondition.thunderstorm
              ? 'Ожидается гроза'
              : 'Ожидается сильный ливень',
          description:
          'Около $hourStr погода резко ухудшится. Лучше завершить дела на улице заранее.',
          category: AdviceCategory.commute,
          priority: AdvicePriority.critical,
          validFrom: stormHour.time,
        ),
      );
    }

    // 2. Проверка на обычный дождь или снег в ближайшие 12 часов
    if (stormHour == null) {
      final precipHour = next12Hours.cast<HourlyForecast?>().firstWhere(
            (h) => h!.precipitationProbability >= 55 || h.precipitationMm >= 0.4,
        orElse: () => null,
      );
      if (precipHour != null) {
        final hourStr = '${precipHour.time.hour.toString().padLeft(2, '0')}:00';
        final isSnow = precipHour.tempCelsius <= 0 ||
            precipHour.condition == WeatherCondition.snow ||
            precipHour.condition == WeatherCondition.sleet;
        advices.add(
          ActionAdvice(
            id: 'precip_soon',
            title: isSnow ? 'Пройдёт снег' : 'Возьмите зонт',
            description:
            'Вероятность осадков ${precipHour.precipitationProbability}% ближе к $hourStr.',
            category: AdviceCategory.clothing,
            priority: AdvicePriority.high,
            validFrom: precipHour.time,
          ),
        );
      }
    }

    // 3. Проверка на сильный ветер и ощущаемый холод
    final maxWindNext12 = next12Hours.isEmpty
        ? details.windSpeedMs
        : next12Hours
        .map((h) => h.windSpeedMs)
        .reduce((a, b) => a > b ? a : b);

    if (details.windGustMs >= 12.0 || maxWindNext12 >= 9.5) {
      advices.add(
        ActionAdvice(
          id: 'wind_warning',
          title: 'Наденьте непродуваемую куртку',
          description:
          'Ветер до ${maxWindNext12.round()} м/с с порывами до ${details.windGustMs.round()} м/с — на открытых местах будет зябко.',
          category: AdviceCategory.clothing,
          priority: AdvicePriority.high,
        ),
      );
    } else if ((currentTemp - details.feelsLikeCelsius) >= 3.5) {
      advices.add(
        ActionAdvice(
          id: 'feels_colder',
          title: 'Одевайтесь теплее, чем кажется',
          description:
          'На термометре ${currentTemp.round()}°, но из-за ветра и влажности ощущается как ${details.feelsLikeCelsius.round()}°.',
          category: AdviceCategory.clothing,
          priority: AdvicePriority.normal,
        ),
      );
    }

    // 4. Резкий перепад давления для метеозависимых
    if (next12Hours.length >= 6) {
      final minP = next12Hours
          .map((h) => h.pressureMmHg)
          .reduce((a, b) => a < b ? a : b);
      final maxP = next12Hours
          .map((h) => h.pressureMmHg)
          .reduce((a, b) => a > b ? a : b);
      if ((maxP - minP) >= 6) {
        advices.add(
          ActionAdvice(
            id: 'pressure_swing',
            title: 'Перепад атмосферного давления',
            description:
            'Давление изменится на ${maxP - minP} мм рт. ст. в ближайшие часы — метеозависимым стоит снизить нагрузку.',
            category: AdviceCategory.health,
            priority: AdvicePriority.high,
          ),
        );
      }
    }

    // 5. Высокий УФ-индекс
    if (details.uvIndex >= 6.0) {
      advices.add(
        ActionAdvice(
          id: 'uv_high',
          title: 'Используйте SPF-защиту и очки',
          description:
          'Высокий УФ-индекс (${details.uvIndex.toStringAsFixed(1)}). Избегайте прямого солнца в обеденные часы.',
          category: AdviceCategory.health,
          priority: AdvicePriority.normal,
        ),
      );
    }

    // 6. Поиск благоприятного окна для прогулки или пробежки
    final goodHours = next12Hours.where((h) {
      final isDaytime = h.time.hour >= 8 && h.time.hour <= 21;
      return isDaytime &&
          h.precipitationProbability < 25 &&
          h.windSpeedMs < 7.5 &&
          h.tempCelsius >= 5 &&
          h.tempCelsius <= 27;
    }).toList();

    if (goodHours.length >= 3 && advices.length < 3) {
      final startStr =
          '${goodHours.first.time.hour.toString().padLeft(2, '0')}:00';
      final endStr =
          '${goodHours.last.time.hour.toString().padLeft(2, '0')}:00';
      advices.add(
        ActionAdvice(
          id: 'good_window',
          title: 'Отличное окно для прогулки или пробежки',
          description:
          'С $startStr до $endStr ожидается сухая и комфортная погода без сильного ветра.',
          category: AdviceCategory.activity,
          priority: AdvicePriority.normal,
        ),
      );
    }

    // Сортировка по важности: critical -> high -> normal
    advices.sort((a, b) => a.priority.index.compareTo(b.priority.index));
    return advices;
  }

  ActionAdvice generateDailyAdvice(DailyForecast day) {
    if (day.condition == WeatherCondition.thunderstorm ||
        day.condition == WeatherCondition.heavyRain) {
      return const ActionAdvice(
        id: 'daily_storm',
        title: 'Сложные погодные условия',
        description:
        'Ожидаются сильные осадки. Планируйте поездки с запасом времени.',
        category: AdviceCategory.commute,
        priority: AdvicePriority.high,
      );
    }
    if (day.precipitationProbability >= 55) {
      return ActionAdvice(
        id: 'daily_rain',
        title: 'Понадобится зонт или дождевик',
        description:
        'Вероятность осадков в течение дня достигает ${day.precipitationProbability}%.',
        category: AdviceCategory.clothing,
        priority: AdvicePriority.normal,
      );
    }
    if (day.maxWindSpeedMs >= 10.0) {
      return ActionAdvice(
        id: 'daily_wind',
        title: 'Ветреный день',
        description:
        'Порывы ветра до ${day.maxWindSpeedMs.round()} м/с — пригодится ветровка.',
        category: AdviceCategory.clothing,
        priority: AdvicePriority.normal,
      );
    }
    if (day.minTempCelsius <= -5) {
      return ActionAdvice(
        id: 'daily_frost',
        title: 'Морозная погода',
        description:
        'Ночью до ${day.minTempCelsius.round()}°, днём до ${day.maxTempCelsius.round()}° — одевайтесь многослойно.',
        category: AdviceCategory.clothing,
        priority: AdvicePriority.normal,
      );
    }
    return const ActionAdvice(
      id: 'daily_calm',
      title: 'Спокойная погода без сюрпризов',
      description:
      'Осадков и резких порывов ветра не ожидается — хороший день для планов на свежем воздухе.',
      category: AdviceCategory.activity,
      priority: AdvicePriority.normal,
    );
  }
}