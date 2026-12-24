import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/city_location.dart';

class CitiesStorageRepository {
  static const _storageKey = 'pinned_cities_v1';

  static const List<CityLocation> defaultCities = [
    CityLocation(
      id: '524901',
      name: 'Москва',
      country: 'Россия',
      latitude: 55.7558,
      longitude: 37.6173,
      timezone: 'Europe/Moscow',
      isPinned: true,
      sortOrder: 0,
    ),
    CityLocation(
      id: '498817',
      name: 'Санкт-Петербург',
      country: 'Россия',
      latitude: 59.9343,
      longitude: 30.3351,
      timezone: 'Europe/Moscow',
      isPinned: true,
      sortOrder: 1,
    ),
    CityLocation(
      id: '2988507',
      name: 'Париж',
      country: 'Франция',
      latitude: 48.8566,
      longitude: 2.3522,
      timezone: 'Europe/Paris',
      isPinned: true,
      sortOrder: 2,
    ),
  ];

  Future<List<CityLocation>> loadPinnedCities() async {
    final prefs = await SharedPreferences.getInstance();
    final rawJson = prefs.getString(_storageKey);
    if (rawJson == null || rawJson.isEmpty) {
      return defaultCities;
    }

    try {
      final decoded = jsonDecode(rawJson) as List;
      final cities = decoded
          .map((item) => CityLocation.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
      cities.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      return cities.isEmpty ? defaultCities : cities;
    } catch (_) {
      return defaultCities;
    }
  }

  Future<void> savePinnedCities(List<CityLocation> cities) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(cities.map((c) => c.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }
}