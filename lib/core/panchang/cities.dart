import 'cities_data.dart';

/// The 69 Indian cities the Panchang can be calculated for (same list and
/// coordinates as the website's `panchangCities.js`).
final List<String> panchangCities = (panchangCityCoordinates.keys.toList()..sort());

/// The city used when nothing is saved, or a saved name is not in the list.
const String defaultPanchangCity = 'Mysore';

/// Resolves a city name as typed or saved earlier to the list's spelling, or
/// null if it is not one of the 69 cities. "Mysuru" and "Bengaluru" are
/// accepted for Mysore and Bangalore.
String? normalizeCity(String? name) {
  if (name == null) return null;
  final key = name.trim().toLowerCase();
  if (key == 'mysuru') return 'Mysore';
  if (key == 'bengaluru') return 'Bangalore';
  for (final city in panchangCityCoordinates.keys) {
    if (city.toLowerCase() == key) return city;
  }
  return null;
}

/// A saved city name that still resolves, otherwise the default.
String cityOrDefault(String? name) => normalizeCity(name) ?? defaultPanchangCity;
