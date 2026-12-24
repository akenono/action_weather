class CityLocation {
  final String id; // Уникальный ключ, например "52.37_4.89"
  final String name;
  final String country;
  final String? region;
  final double latitude;
  final double longitude;
  final String timezone;
  final bool isPinned;
  final bool isCurrentLocation;
  final int sortOrder;

  const CityLocation({
    required this.id,
    required this.name,
    required this.country,
    this.region,
    required this.latitude,
    required this.longitude,
    required this.timezone,
    this.isPinned = false,
    this.isCurrentLocation = false,
    this.sortOrder = 0,
  });

  CityLocation copyWith({
    bool? isPinned,
    bool? isCurrentLocation,
    int? sortOrder,
  }) {
    return CityLocation(
      id: id,
      name: name,
      country: country,
      region: region,
      latitude: latitude,
      longitude: longitude,
      timezone: timezone,
      isPinned: isPinned ?? this.isPinned,
      isCurrentLocation: isCurrentLocation ?? this.isCurrentLocation,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'country': country,
    'region': region,
    'latitude': latitude,
    'longitude': longitude,
    'timezone': timezone,
    'isPinned': isPinned,
    'isCurrentLocation': isCurrentLocation,
    'sortOrder': sortOrder,
  };

  factory CityLocation.fromJson(Map<String, dynamic> json) {
    return CityLocation(
      id: json['id'] as String,
      name: json['name'] as String,
      country: json['country'] as String,
      region: json['region'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      timezone: json['timezone'] as String? ?? 'UTC',
      isPinned: json['isPinned'] as bool? ?? false,
      isCurrentLocation: json['isCurrentLocation'] as bool? ?? false,
      sortOrder: json['sortOrder'] as int? ?? 0,
    );
  }
}