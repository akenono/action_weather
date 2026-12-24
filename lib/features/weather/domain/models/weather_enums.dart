enum WeatherCondition {
  clear,
  partlyCloudy,
  cloudy,
  fog,
  drizzle,
  rain,
  heavyRain,
  snow,
  sleet,
  thunderstorm,
  windy,
}

enum PressureTrend {
  rising,
  steady,
  falling,
}

enum AdviceCategory {
  clothing,    // Одежда и обувь
  activity,    // Прогулки, пробежки, спорт
  health,      // Метеозависимость, давление, УФ
  commute,     // Дорога, гололёд, ливень
}

enum AdvicePriority {
  critical,    // Срочные предупреждения (шторм, резкий скачок давления)
  high,        // Важные бытовые советы (взять зонт, ветровку)
  normal,      // Благоприятные окна (хорошее время для пробежки)
}