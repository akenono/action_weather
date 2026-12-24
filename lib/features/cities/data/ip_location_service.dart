import 'package:dio/dio.dart';
import '../domain/city_location.dart';

class IpLocationService {
  IpLocationService([Dio? _]);

  Future<CityLocation> detectCurrentCity() async {
    return const CityLocation(
      id: '2023469',
      name: 'Иркутск',
      country: 'Россия',
      region: 'Иркутская область',
      latitude: 52.2869,
      longitude: 104.2807,
      timezone: 'Asia/Irkutsk',
    );
  }
}