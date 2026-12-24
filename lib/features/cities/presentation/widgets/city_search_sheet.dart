import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../weather/presentation/widgets/city_weather_view.dart';
import '../../domain/city_location.dart';
import '../providers/cities_provider.dart';

class CitySearchSheet extends ConsumerStatefulWidget {
  final void Function(CityLocation city) onCityPinnedAndSelected;

  const CitySearchSheet({
    super.key,
    required this.onCityPinnedAndSelected,
  });

  @override
  ConsumerState<CitySearchSheet> createState() => _CitySearchSheetState();
}

class _CitySearchSheetState extends ConsumerState<CitySearchSheet> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resultsAsync = ref.watch(citySearchResultsProvider);
    final pinnedCities = ref.watch(pinnedCitiesProvider);

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            children: [
              TextField(
                controller: _controller,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'Введите любой город мира (например, Токио)...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _controller.text.isNotEmpty
                      ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _controller.clear();
                      ref.read(citySearchQueryProvider.notifier).state =
                      '';
                      setState(() {});
                    },
                  )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onChanged: (value) {
                  ref.read(citySearchQueryProvider.notifier).state = value;
                  setState(() {});
                },
              ),
              const SizedBox(height: 12),
              Expanded(
                child: resultsAsync.when(
                  loading: () =>
                  const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const Center(
                    child: Text('Ошибка поиска. Проверьте подключение к сети.'),
                  ),
                  data: (cities) {
                    if (_controller.text.trim().length < 2) {
                      return Center(
                        child: Text(
                          'Начните вводить название города',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      );
                    }
                    if (cities.isEmpty) {
                      return const Center(child: Text('Города не найдены'));
                    }

                    return ListView.separated(
                      controller: scrollController,
                      itemCount: cities.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final city = cities[index];
                        final isPinned =
                        pinnedCities.any((c) => c.id == city.id);
                        final subtitle = [
                          if (city.region != null) city.region!,
                          city.country,
                        ].where((s) => s.isNotEmpty).join(', ');

                        return ListTile(
                          leading: const Icon(Icons.location_city_outlined),
                          title: Text(city.name),
                          subtitle: subtitle.isNotEmpty ? Text(subtitle) : null,
                          trailing: isPinned
                              ? const Chip(label: Text('Закреплён'))
                              : const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => _CityPreviewScreen(
                                  city: city,
                                  onPinned: () {
                                    Navigator.of(context).pop(); // закрыть предпросмотр
                                    Navigator.of(context).pop(); // закрыть поиск
                                    widget.onCityPinnedAndSelected(city);
                                  },
                                ),
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CityPreviewScreen extends ConsumerWidget {
  final CityLocation city;
  final VoidCallback onPinned;

  const _CityPreviewScreen({
    required this.city,
    required this.onPinned,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pinnedCities = ref.watch(pinnedCitiesProvider);
    final isPinned = pinnedCities.any((c) => c.id == city.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Предпросмотр'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: isPinned
                ? OutlinedButton.icon(
              onPressed: onPinned,
              icon: const Icon(Icons.check),
              label: const Text('Открыть'),
            )
                : FilledButton.icon(
              onPressed: () async {
                await ref
                    .read(pinnedCitiesProvider.notifier)
                    .pinCity(city);
                onPinned();
              },
              icon: const Icon(Icons.push_pin_outlined),
              label: const Text('Закрепить'),
            ),
          ),
        ],
      ),
      body: CityWeatherView(city: city),
    );
  }
}