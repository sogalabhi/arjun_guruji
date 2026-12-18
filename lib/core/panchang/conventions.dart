/// Calendar conventions of the website's `panchangConventions.js`.
library;

import 'panchangam.dart' show samvatsaraNames;

/// Kannada Amanta years begin with Chaitra, including when Ugadi is in April.
/// These are elapsed Shalivahana/Kali years, not the national civil calendar.
({int shaka, int kali, String samvatsara}) calendarYears(int year, int month, int masaIndex) {
  final shaka = year - 78 - (month <= 4 && masaIndex >= 9 ? 1 : 0);
  return (shaka: shaka, kali: shaka + 3179, samvatsara: samvatsaraNames[(((shaka + 11) % 60) + 60) % 60]);
}

/// A start and end instant in UTC milliseconds. Fractions are possible: the
/// website divides the day into fifteenths in floating point.
class TimeWindow {
  final double start;
  final double end;
  const TimeWindow(this.start, this.end);
}

/// Traditional weekday assignment. Tuesday's second window uses night length.
/// The npm 3.0.0 Dur Muhurta table differs from published Kannada Panchangas.
List<TimeWindow> durMuhurtas(double sunrise, double sunset, double nextSunrise, int weekday) {
  const table = [
    [13], [8, 11], [3], [7], [5, 11], [3, 8], [0, 1],
  ];
  final offsets = table[weekday];
  final dayMuhurta = (sunset - sunrise) / 15;
  final windows = [
    for (final offset in offsets) TimeWindow(sunrise + offset * dayMuhurta, sunrise + (offset + 1) * dayMuhurta),
  ];
  if (weekday == 2 && nextSunrise.isFinite) {
    final nightMuhurta = (nextSunrise - sunset) / 15;
    windows.add(TimeWindow(sunset + 7 * nightMuhurta, sunset + 8 * nightMuhurta));
  }
  return windows;
}

const List<String> weekdayColours = ['Red', 'White', 'Red', 'Green', 'Yellow', 'White', 'Blue'];
