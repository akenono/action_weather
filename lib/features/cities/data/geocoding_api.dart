import 'package:dio/dio.dart';
import '../domain/city_location.dart';

class GeocodingApi {
  final Dio _dio;

  GeocodingApi(this._dio);

  Future<List<CityLocation>> searchCities(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return [];

    final response = await _dio.get(
      'https://geocoding-api.open-meteo.com/v1/search',
      queryParameters: {
        'name': trimmed,
        'count': 15,
        'language': 'ru',
        'format': 'json',
      },
    );

    final data = response.data as Map<String, dynamic>;
    final results = data['results'] as List?;
    if (results == null) return [];

    return results.map((rawItem) {
      final item = Map<String, dynamic>.from(rawItem as Map);
      final lat = (item['latitude'] as num).toDouble();
      final lon = (item['longitude'] as num).toDouble();
      final rawId = item['id']?.toString() ??
          '${lat.toStringAsFixed(3)}_${lon.toStringAsFixed(3)}';

      return CityLocation(
        id: rawId,
        name: item['name'] as String,
        country: item['country'] as String? ?? '',
        region: item['admin1'] as String?,
        latitude: lat,
        longitude: lon,
        timezone: item['timezone'] as String? ?? 'UTC',
      );
    }).toList();
  }
}