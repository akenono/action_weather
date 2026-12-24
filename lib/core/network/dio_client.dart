import 'package:dio/dio.dart';

class DioClient {
  static Dio create() {
    return Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        headers: {
          'User-Agent': 'ActionWeatherApp/1.0 (contact@actionweather.app)',
          'Accept': 'application/json',
        },
      ),
    );
  }
}