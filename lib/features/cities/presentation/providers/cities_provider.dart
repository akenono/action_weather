import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../weather/presentation/providers/weather_provider.dart';
import '../../data/cities_sync_repo.dart';
import '../../data/geocoding_api.dart';
import '../../domain/city_location.dart';

final geocodingApiProvider = Provider<GeocodingApi>((ref) {
  return GeocodingApi(ref.watch(dioProvider));
});

final citiesStorageProvider = Provider<CitiesStorageRepository>((ref) {
  return CitiesStorageRepository();
});

final citySearchQueryProvider = StateProvider.autoDispose<String>((ref) => '');

final citySearchResultsProvider =
FutureProvider.autoDispose<List<CityLocation>>((ref) async {
  final query = ref.watch(citySearchQueryProvider);
  if (query.trim().length < 2) return [];

  // Небольшая пауза, чтобы не отправлять запрос на каждую букву при быстром наборе
  await Future.delayed(const Duration(milliseconds: 300));
  if (ref.watch(citySearchQueryProvider) != query) return [];

  final api = ref.watch(geocodingApiProvider);
  return api.searchCities(query);
});

class PinnedCitiesNotifier extends StateNotifier<List<CityLocation>> {
  final CitiesStorageRepository _storage;

  PinnedCitiesNotifier(this._storage)
      : super(CitiesStorageRepository.defaultCities) {
    _init();
  }

  Future<void> _init() async {
    state = await _storage.loadPinnedCities();
  }

  Future<void> pinCity(CityLocation city) async {
    if (state.any((c) => c.id == city.id)) return;
    final updated = [
      ...state,
      city.copyWith(isPinned: true, sortOrder: state.length),
    ];
    state = updated;
    await _storage.savePinnedCities(updated);
  }

  Future<bool> unpinCity(String cityId) async {
    // Оставляем минимум один город на главном экране
    if (state.length <= 1) return false;

    final filtered = state.where((c) => c.id != cityId).toList();
    final reindexed = [
      for (int i = 0; i < filtered.length; i++)
        filtered[i].copyWith(sortOrder: i),
    ];
    state = reindexed;
    await _storage.savePinnedCities(reindexed);
    return true;
  }

  Future<void> reorderCities(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;
    final items = [...state];
    final moved = items.removeAt(oldIndex);
    items.insert(newIndex, moved);

    final reindexed = [
      for (int i = 0; i < items.length; i++) items[i].copyWith(sortOrder: i),
    ];
    state = reindexed;
    await _storage.savePinnedCities(reindexed);
  }
}

final pinnedCitiesProvider =
StateNotifierProvider<PinnedCitiesNotifier, List<CityLocation>>((ref) {
  return PinnedCitiesNotifier(ref.watch(citiesStorageProvider));
});