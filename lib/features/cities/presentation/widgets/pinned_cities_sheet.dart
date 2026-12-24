import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../weather/presentation/providers/weather_provider.dart';
import '../providers/cities_provider.dart';

class PinnedCitiesSheet extends ConsumerWidget {
  final int currentIndex;
  final ValueChanged<int> onCitySelected;

  const PinnedCitiesSheet({
    super.key,
    required this.currentIndex,
    required this.onCitySelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cities = ref.watch(pinnedCitiesProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Text(
                  'Закреплённые города',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                Text(
                  'Свайп для открепления',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ReorderableListView.builder(
                shrinkWrap: true,
                itemCount: cities.length,
                onReorder: (oldIndex, newIndex) {
                  ref
                      .read(pinnedCitiesProvider.notifier)
                      .reorderCities(oldIndex, newIndex);
                },
                itemBuilder: (context, index) {
                  final city = cities[index];
                  final weather = ref.watch(cityWeatherProvider(city)).value;
                  final isSelected = index == currentIndex;

                  return Dismissible(
                    key: ValueKey(city.id),
                    direction: cities.length > 1
                        ? DismissDirection.endToStart
                        : DismissDirection.none,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.push_pin_outlined,
                        color: Theme.of(context).colorScheme.onErrorContainer,
                      ),
                    ),
                    onDismissed: (_) {
                      ref.read(pinnedCitiesProvider.notifier).unpinCity(city.id);
                    },
                    child: Card(
                      elevation: 0,
                      color: isSelected
                          ? Theme.of(context).colorScheme.secondaryContainer
                          : Theme.of(context).colorScheme.surfaceContainerLow,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: const Icon(Icons.drag_handle),
                        title: Text(
                          city.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(city.country),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (weather != null)
                              Text(
                                '${weather.currentTempCelsius.round()}°',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            if (cities.length > 1)
                              IconButton(
                                tooltip: 'Открепить',
                                icon: const Icon(Icons.close, size: 20),
                                onPressed: () {
                                  ref
                                      .read(pinnedCitiesProvider.notifier)
                                      .unpinCity(city.id);
                                },
                              ),
                          ],
                        ),
                        onTap: () {
                          Navigator.of(context).pop();
                          onCitySelected(index);
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}