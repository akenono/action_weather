import 'weather_enums.dart';

class ActionAdvice {
  final String id;
  final String title;          // Короткий заголовок: «Возьмите ветровку»
  final String description;    // Детали: «После 16:00 порывы ветра до 13 м/с»
  final AdviceCategory category;
  final AdvicePriority priority;
  final DateTime? validFrom;
  final DateTime? validUntil;

  const ActionAdvice({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.priority,
    this.validFrom,
    this.validUntil,
  });
}