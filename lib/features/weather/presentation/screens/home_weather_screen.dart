import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../../cities/data/ip_location_service.dart';
import '../../../cities/domain/city_location.dart';
import '../../../cities/presentation/providers/cities_provider.dart';
import '../../../cities/presentation/widgets/city_search_sheet.dart';
import '../../../cities/presentation/widgets/pinned_cities_sheet.dart';
import '../providers/weather_provider.dart';
import '../widgets/city_weather_view.dart';

class HomeWeatherScreen extends ConsumerStatefulWidget {
  const HomeWeatherScreen({super.key});

  @override
  ConsumerState<HomeWeatherScreen> createState() => _HomeWeatherScreenState();
}

class _HomeWeatherScreenState extends ConsumerState<HomeWeatherScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isDetectingLocation = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _jumpToPage(int index) {
    if (!_pageController.hasClients) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _detectAndOpenCurrentCity() async {
    if (_isDetectingLocation) return;
    setState(() => _isDetectingLocation = true);

    try {
      final service = IpLocationService(ref.read(dioProvider));
      final detectedCity = await service.detectCurrentCity();

      await ref.read(pinnedCitiesProvider.notifier).pinCity(detectedCity);

      final updatedCities = ref.read(pinnedCitiesProvider);
      final targetIndex =
      updatedCities.indexWhere((c) => c.id == detectedCity.id);

      if (targetIndex != -1) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _jumpToPage(targetIndex);
        });
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Определён город: ${detectedCity.name}'),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось определить местоположение. Проверьте интернет.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDetectingLocation = false);
      }
    }
  }

  void _openSearchSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => CitySearchSheet(
        onCityPinnedAndSelected: (CityLocation city) {
          final updatedCities = ref.read(pinnedCitiesProvider);
          final targetIndex =
          updatedCities.indexWhere((c) => c.id == city.id);
          if (targetIndex != -1) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _jumpToPage(targetIndex);
            });
          }
        },
      ),
    );
  }

  void _openPinnedCitiesSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => PinnedCitiesSheet(
        currentIndex: _currentPage,
        onCitySelected: _jumpToPage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cities = ref.watch(pinnedCitiesProvider);

    if (_currentPage >= cities.length) {
      _currentPage = cities.length - 1;
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Моё местоположение',
          onPressed: _isDetectingLocation ? null : _detectAndOpenCurrentCity,
          icon: _isDetectingLocation
              ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : const Icon(Icons.my_location),
        ),
        title: GestureDetector(
          onTap: _openPinnedCitiesSheet,
          child: SmoothPageIndicator(
            controller: _pageController,
            count: cities.length,
            effect: const ExpandingDotsEffect(dotHeight: 6, dotWidth: 6),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Поиск города',
            icon: const Icon(Icons.search),
            onPressed: _openSearchSheet,
          ),
          IconButton(
            tooltip: 'Закреплённые города',
            icon: const Icon(Icons.list),
            onPressed: _openPinnedCitiesSheet,
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: cities.length,
        onPageChanged: (index) => setState(() => _currentPage = index),
        itemBuilder: (context, index) {
          return CityWeatherView(city: cities[index]);
        },
      ),
    );
  }
}