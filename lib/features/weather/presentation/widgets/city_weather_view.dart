import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../cities/domain/city_location.dart';
import '../../domain/models/action_advice.dart';
import '../../domain/models/unified_weather.dart';
import '../../domain/models/weather_enums.dart';
import '../providers/weather_provider.dart';

class CityWeatherView extends ConsumerWidget {
  final CityLocation city;

  const CityWeatherView({super.key, required this.city});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final weatherAsync = ref.watch(cityWeatherProvider(city));

    return weatherAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              Text('Не удалось загрузить погоду для ${city.name}'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(cityWeatherProvider(city)),
                child: const Text('Повторить'),
              ),
            ],
          ),
        ),
      ),
      data: (weather) => RefreshIndicator(
        onRefresh: () async => ref.refresh(cityWeatherProvider(city).future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _buildHeader(context, weather),
            const SizedBox(height: 16),
            _buildReliabilityBanner(context, weather.reliability),
            const SizedBox(height: 16),
            if (weather.todayAdvices.isNotEmpty) ...[
              Text(
                'Что важно учесть сегодня',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...weather.todayAdvices
                  .map((advice) => _buildAdviceCard(context, advice)),
              const SizedBox(height: 16),
            ],
            Text(
              'Почасовой прогноз',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _buildHourlyStrip(context, weather.hourly.take(24).toList()),
            const SizedBox(height: 20),
            Text(
              'Детали дня',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _buildDetailsGrid(context, weather.details),
            const SizedBox(height: 20),
            Text(
              'Прогноз на неделю',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            ...weather.daily.map((day) => _buildDailyTile(context, day)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, UnifiedWeather weather) {
    final today = weather.daily.isNotEmpty ? weather.daily.first : null;
    return Column(
      children: [
        Text(
          city.name,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          [if (city.region != null) city.region!, city.country]
              .where((s) => s.isNotEmpty)
              .join(', '),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_conditionIcon(weather.currentCondition), size: 44),
            const SizedBox(width: 12),
            Text(
              '${weather.currentTempCelsius.round()}°',
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontWeight: FontWeight.w300,
              ),
            ),
          ],
        ),
        Text(
          weather.summaryText,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (today != null)
          Text(
            'Макс. ${today.maxTempCelsius.round()}° • Мин. ${today.minTempCelsius.round()}°',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
    );
  }

  Widget _buildReliabilityBanner(
      BuildContext context, SourceReliability reliability) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.secondaryContainer.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Точность прогноза: ${reliability.confidencePercent}% (${reliability.activeSources.join(' + ')})',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
            ],
          ),
          if (reliability.discrepancyWarning != null) ...[
            const SizedBox(height: 6),
            Text(
              reliability.discrepancyWarning!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAdviceCard(BuildContext context, ActionAdvice advice) {
    final scheme = Theme.of(context).colorScheme;
    final Color cardColor = switch (advice.priority) {
      AdvicePriority.critical => scheme.errorContainer,
      AdvicePriority.high => scheme.tertiaryContainer,
      AdvicePriority.normal => scheme.surfaceContainerHighest,
    };

    return Card(
      color: cardColor,
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(_adviceIcon(advice.category)),
        title: Text(
          advice.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(advice.description),
      ),
    );
  }

  Widget _buildHourlyStrip(BuildContext context, List<HourlyForecast> hours) {
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: hours.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final h = hours[index];
          final hourLabel = '${h.time.hour.toString().padLeft(2, '0')}:00';
          return Container(
            width: 72,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(hourLabel, style: Theme.of(context).textTheme.labelMedium),
                Icon(_conditionIcon(h.condition), size: 22),
                Text(
                  '${h.tempCelsius.round()}°',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  h.precipitationProbability > 15
                      ? '${h.precipitationProbability}%'
                      : '',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildDetailsGrid(BuildContext context, CurrentDayDetails d) {
    final trendArrow = switch (d.pressureTrend) {
      PressureTrend.rising => ' ↑',
      PressureTrend.falling => ' ↓',
      PressureTrend.steady => '',
    };
    final sunriseStr =
        '${d.sunrise.hour.toString().padLeft(2, '0')}:${d.sunrise.minute.toString().padLeft(2, '0')}';
    final sunsetStr =
        '${d.sunset.hour.toString().padLeft(2, '0')}:${d.sunset.minute.toString().padLeft(2, '0')}';

    final items = [
      ('Ощущается как', '${d.feelsLikeCelsius.round()}°'),
      (
      'Ветер / порывы',
      '${d.windSpeedMs.toStringAsFixed(1)} / ${d.windGustMs.round()} м/с'
      ),
      ('Давление', '${d.pressureMmHg} мм рт. ст.$trendArrow'),
      ('Влажность', '${d.humidityPercent}%'),
      ('УФ-индекс', d.uvIndex.toStringAsFixed(1)),
      ('Видимость', '${d.visibilityKm.toStringAsFixed(1)} км'),
      ('Восход', sunriseStr),
      ('Закат', sunsetStr),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 2.3,
      ),
      itemBuilder: (context, index) {
        final (label, value) = items[index];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDailyTile(BuildContext context, DailyForecast day) {
    const weekdays = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    final dayName = weekdays[day.date.weekday - 1];
    final dateStr =
        '${day.date.day.toString().padLeft(2, '0')}.${day.date.month.toString().padLeft(2, '0')}';

    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      margin: const EdgeInsets.only(bottom: 6),
      child: ExpansionTile(
        shape: const Border(),
        leading: Icon(_conditionIcon(day.condition)),
        title: Row(
          children: [
            SizedBox(width: 72, child: Text('$dayName, $dateStr')),
            if (day.precipitationProbability >= 20)
              Text(
                '${day.precipitationProbability}%',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            const Spacer(),
            Text(
              '${day.minTempCelsius.round()}° / ${day.maxTempCelsius.round()}°',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        children: [
          if (day.primaryAdvice != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.tips_and_updates_outlined, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${day.primaryAdvice!.title}: ${day.primaryAdvice!.description}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  IconData _conditionIcon(WeatherCondition c) {
    return switch (c) {
      WeatherCondition.clear => Icons.wb_sunny_outlined,
      WeatherCondition.partlyCloudy => Icons.wb_cloudy_outlined,
      WeatherCondition.cloudy => Icons.cloud_outlined,
      WeatherCondition.fog => Icons.foggy,
      WeatherCondition.drizzle => Icons.grain,
      WeatherCondition.rain => Icons.water_drop_outlined,
      WeatherCondition.heavyRain => Icons.thunderstorm_outlined,
      WeatherCondition.snow => Icons.ac_unit,
      WeatherCondition.sleet => Icons.cloudy_snowing,
      WeatherCondition.thunderstorm => Icons.flash_on_outlined,
      WeatherCondition.windy => Icons.air,
    };
  }

  IconData _adviceIcon(AdviceCategory c) {
    return switch (c) {
      AdviceCategory.clothing => Icons.checkroom_outlined,
      AdviceCategory.activity => Icons.directions_run,
      AdviceCategory.health => Icons.favorite_border,
      AdviceCategory.commute => Icons.umbrella_outlined,
    };
  }
}