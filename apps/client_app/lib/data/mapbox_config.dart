import 'package:latlong2/latlong.dart';

/// Конфигурация Mapbox для transfer.md (тайлы Mapbox Dark v11, Directions API v5 и координаты городов).
class MapboxConfig {
  const MapboxConfig._();

  /// Публичный токен Mapbox (`pk.eyJ...`) — оставлен пустым по умолчанию,
  /// передаётся через `--dart-define=MAPBOX_ACCESS_TOKEN=pk...` или из экрана Профиля / Карты.
  static const String defaultPublicToken = '';

  static const String accessToken = String.fromEnvironment(
    'MAPBOX_ACCESS_TOKEN',
    defaultValue: defaultPublicToken,
  );

  /// Реестр токена, введённого пользователем в рантайме (на экране Профиля или Карты).
  static String runtimeToken = accessToken;

  static String get effectiveToken {
    final trimmed = runtimeToken.trim();
    if (trimmed.startsWith('pk.')) return trimmed;
    if (accessToken.trim().startsWith('pk.')) return accessToken.trim();
    return '';
  }

  static const String darkStyleId = 'mapbox/dark-v11';

  static bool get hasToken => effectiveToken.isNotEmpty;

  static const Map<String, LatLng> cityCoordinates = {
    'Кишинёв': LatLng(47.0105, 28.8638),
    'Бельцы': LatLng(47.7615, 27.9289),
    'Кагул': LatLng(45.9075, 28.1944),
    'Оргеев': LatLng(47.3831, 28.8231),
    'Комрат': LatLng(46.3003, 28.6572),
    'Мюнхен': LatLng(48.1351, 11.5820),
    'Франкфурт': LatLng(50.1109, 8.6821),
    'Берлин': LatLng(52.5200, 13.4050),
    'Вена': LatLng(48.2082, 16.3738),
    'Прага': LatLng(50.0755, 14.4378),
    'Милан': LatLng(45.4642, 9.1900),
    'Париж': LatLng(48.8566, 2.3522),
    'Бухарест': LatLng(44.4268, 26.1025),
    'Яссы': LatLng(47.1585, 27.6014),
  };

  static const List<String> moldovaCities = [
    'Кишинёв, Молдова',
    'Бельцы, Молдова',
    'Кагул, Молдова',
    'Оргеев, Молдова',
    'Комрат, Молдова',
  ];

  static const List<String> europeCities = [
    'Мюнхен, Германия',
    'Франкфурт, Германия',
    'Берлин, Германия',
    'Вена, Австрия',
    'Прага, Чехия',
    'Милан, Италия',
    'Париж, Франция',
    'Бухарест, Румыния',
    'Яссы, Румыния',
  ];

  static LatLng coordsForCity(String fullCityName) {
    final clean = fullCityName.split(',').first.trim();
    return cityCoordinates[clean] ?? const LatLng(47.0105, 28.8638);
  }
}
