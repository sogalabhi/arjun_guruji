// The Panchang for one date and city: a Dart version of the website's
// `panchangCalculations.js` + `panchangDetails.js` (createPanchangEngine,
// calculateDetails), on the ported calculations in panchangam.dart and
// astronomy/astronomy.dart. Works fully offline. Amanta months, IST.
//
// Pure Dart: no Flutter imports.
import 'astronomy/astronomy.dart';
import 'cities.dart';
import 'cities_data.dart';
import 'conventions.dart';
import 'dates.dart' as dates;
import 'panchangam.dart';

/// One Tithi / Nakshatra / Yoga / Karana between two instants (UTC ms).
/// [endsWithinDay] is false for a final row that is only clipped at the next
/// sunrise, so its [end] is not the element's real end.
class PanchangWindow {
  final int index;
  final String name;
  final int start;
  final int end;
  final bool endsWithinDay;
  const PanchangWindow({required this.index, required this.name, required this.start, required this.end, required this.endsWithinDay});
}

/// A tithi within the civil (midnight to midnight) day.
class PanchangSegment {
  final String tithiName;
  final String paksha;
  final int start;
  final int end;
  const PanchangSegment({required this.tithiName, required this.paksha, required this.start, required this.end});
}

class PanchangPeriod {
  final int start;
  final int end;
  const PanchangPeriod(this.start, this.end);
}

/// Everything on the website's detailed Panchang page. All times are UTC
/// milliseconds; show them in IST.
class PanchangDetails {
  final int year, month, day, weekday;
  final String colour;
  final double latitude, longitude, elevation;
  final int shaka, kali;
  final String samvatsara, ayana, drikAyana, ritu, drikRitu;
  final bool isAdhika;
  final int? tithiEnd;
  final String nakshatraName;
  final int? nakshatraEnd;
  final String yogaName;
  final int? yogaEnd;
  final String moonRashi, sunRashi;
  final int nextSunrise;
  final int dayDuration, nightDuration;

  /// First moonrise / moonset after this day's sunrise (may be after midnight).
  final int? moonrise, moonset;

  /// The event within the civil day itself, or null if there is none.
  final int? civilMoonrise, civilMoonset;
  final PanchangPeriod? abhijit;
  final List<TimeWindow> durMuhurtas;
  final List<PanchangWindow> tithis, nakshatras, yogas, karanas;

  const PanchangDetails({
    required this.year, required this.month, required this.day, required this.weekday,
    required this.colour, required this.latitude, required this.longitude, required this.elevation,
    required this.shaka, required this.kali, required this.samvatsara,
    required this.ayana, required this.drikAyana, required this.ritu, required this.drikRitu,
    required this.isAdhika, required this.tithiEnd,
    required this.nakshatraName, required this.nakshatraEnd, required this.yogaName, required this.yogaEnd,
    required this.moonRashi, required this.sunRashi,
    required this.nextSunrise, required this.dayDuration, required this.nightDuration,
    required this.moonrise, required this.moonset, required this.civilMoonrise, required this.civilMoonset,
    required this.abhijit, required this.durMuhurtas,
    required this.tithis, required this.nakshatras, required this.yogas, required this.karanas,
  });
}

class PanchangDay {
  final String city;
  final String tithiName;
  final String paksha;
  final String lunarMonth;
  final String samvatsara;
  final String ayana;
  final String ritu;
  final bool isAdhika;
  final int weekday;

  /// End of the sunrise tithi, or null if unavailable.
  final int? tithiEnd;
  final String displayName;
  final int sunrise, sunset;
  final int rahuStart, rahuEnd, yamagandaStart, yamagandaEnd, gulikaStart, gulikaEnd;

  /// Tithis within the civil day, midnight to midnight.
  final List<PanchangSegment> segments;

  /// Present when the day was calculated with `detailed: true`.
  final PanchangDetails? details;

  const PanchangDay({
    required this.city, required this.tithiName, required this.paksha, required this.lunarMonth,
    required this.samvatsara, required this.ayana, required this.ritu, required this.isAdhika,
    required this.weekday, required this.tithiEnd, required this.displayName,
    required this.sunrise, required this.sunset,
    required this.rahuStart, required this.rahuEnd, required this.yamagandaStart, required this.yamagandaEnd,
    required this.gulikaStart, required this.gulikaEnd,
    required this.segments, required this.details,
  });
}

/// A date key such as "2026-10-10" for [PanchangEngine.getForKey].
class PanchangEngine {
  PanchangEngine._();

  static const String version = '3.0.0';

  static List<String> get cities => panchangCities;

  /// [PanchangEngine.getForDate] for "YYYY-MM-DD".
  static PanchangDay? getForKey(String key, String city, {bool detailed = false}) {
    if (!dates.validDate(key)) return null;
    return getForDate(int.parse(key.substring(0, 4)), int.parse(key.substring(5, 7)), int.parse(key.substring(8, 10)), city,
        detailed: detailed);
  }

  /// The Panchang for the given IST calendar date, or null when the date is
  /// outside 1900-2100, is not a real date, or the city is unknown.
  static PanchangDay? getForDate(int year, int month, int day, String city, {bool detailed = false}) {
    final key = dates.dateKeyFromParts(year, month, day);
    final name = normalizeCity(city);
    if (name == null || !dates.validDate(key)) return null;
    final start = dates.dateMillis(key)!;
    final end = start + dates.msPerDay;
    final (lat, lon) = panchangCityCoordinates[name]!;
    final observer = Observer(lat, lon, 0);
    final date = start + 12 * 3600000;
    final sunrise = getSunrise(date, observer);
    final sunset = getSunset(date, observer);
    if (sunrise == null || sunset == null) return null;

    final sunLongitude = sunLongitudeAt(sunrise);
    final moonLongitude = moonLongitudeAt(sunrise);
    final tithi = getTithi(sunLongitude, moonLongitude);
    final paksha = getPaksha(tithi);
    final ayanamsa = getAyanamsa(sunrise);
    final masa = getMasa((sunLongitude - ayanamsa + 360) % 360, (moonLongitude - ayanamsa + 360) % 360, sunrise);
    final weekday = DateTime.utc(year, month, day).weekday % 7;
    final rahu = calculateRahuKalam(sunrise, sunset, weekday);
    final yama = calculateYamagandaKalam(sunrise, sunset, weekday);
    final gulika = calculateGulikaKalam(sunrise, sunset, weekday);
    final tithiName = tithiNames[tithi];
    final transitions = findTithiTransitions(start, end);
    final sunSidereal = (sunLongitude - ayanamsa + 360) % 360;

    return PanchangDay(
      city: name,
      tithiName: tithiName,
      paksha: paksha,
      lunarMonth: masa.name,
      samvatsara: calendarYears(year, month, masa.index).samvatsara,
      ayana: getAyana(sunSidereal),
      ritu: rituNames[masa.index ~/ 2],
      isAdhika: masa.isAdhika,
      weekday: weekday,
      tithiEnd: findTithiEnd(sunrise),
      displayName: '${masa.name} $paksha $tithiName',
      sunrise: sunrise,
      sunset: sunset,
      rahuStart: rahu.start,
      rahuEnd: rahu.end,
      yamagandaStart: yama.start,
      yamagandaEnd: yama.end,
      gulikaStart: gulika.start,
      gulikaEnd: gulika.end,
      // The scanner advances one minute past each root. Display contiguous
      // windows using the previous root, retaining the scanner's tithi.
      segments: [
        for (var i = 0; i < transitions.length; i++)
          PanchangSegment(
            tithiName: transitions[i].name,
            paksha: transitions[i].index < 15 ? 'Shukla' : 'Krishna',
            start: i == 0 ? start : transitions[i - 1].endTime,
            end: transitions[i].endTime < end ? transitions[i].endTime : end,
          ),
      ],
      details: detailed
          ? _calculateDetails(
              year: year, month: month, day: day, date: date, observer: observer, sunrise: sunrise, sunset: sunset,
              sunLongitude: sunLongitude, moonLongitude: moonLongitude, ayanamsa: ayanamsa, masa: masa, weekday: weekday,
              latitude: lat, longitude: lon,
            )
          : null,
    );
  }
}

// Keep scanner boundaries continuous, and distinguish a clipped final window
// from an actual transition. A window ending at next sunrise isn't an end time.
List<PanchangWindow> _windows(List<Transition> segments, int start, int end) => [
      for (var i = 0; i < segments.length; i++)
        PanchangWindow(
          index: segments[i].index,
          name: segments[i].name,
          start: i > 0 ? segments[i - 1].endTime : start,
          end: segments[i].endTime < end ? segments[i].endTime : end,
          endsWithinDay: segments[i].endTime < end,
        ),
    ];

List<PanchangWindow> _karanaWindows(int sunrise, int nextSunrise) {
  final result = <PanchangWindow>[];
  var cursor = sunrise;
  var boundary = sunrise;
  double phase(AstroTime time) {
    final d = eclipticLongitude(Body.moon, time) - eclipticLongitude(Body.sun, time);
    return (d + 360) % 360;
  }

  while (boundary < nextSunrise) {
    final target = ((phase(AstroTime.fromMillis(cursor)) / 6).floor() + 1) * 6 % 360;
    // The package's Karana scanner misses the 360→0 Naga transition in v3.
    // Search the same apparent longitudes as the package's Tithi calculation,
    // making the angle continuous across zero for Astronomy Engine's solver.
    final from = AstroTime.fromMillis(cursor);
    final root = searchRoot((time) => ((phase(time) - target + 540) % 360) - 180, from, AstroTime.fromMillis(cursor + 2 * dates.msPerDay));
    final rootMs = root?.millis;
    final end = rootMs != null ? (rootMs < nextSunrise ? rootMs : nextSunrise) : nextSunrise;
    if (end <= boundary) throw StateError('Could not calculate Karana transitions.');
    final sun = sunLongitudeAt(cursor);
    final moon = moonLongitudeAt(cursor);
    result.add(PanchangWindow(
      index: 0,
      name: getKarana(sun, moon),
      start: boundary,
      end: end,
      endsWithinDay: rootMs != null && rootMs < nextSunrise,
    ));
    boundary = end;
    cursor = boundary + 1000;
  }
  return result;
}

PanchangDetails _calculateDetails({
  required int year, required int month, required int day, required int date, required Observer observer,
  required int sunrise, required int sunset, required double sunLongitude, required double moonLongitude,
  required double ayanamsa, required Masa masa, required int weekday, required double latitude, required double longitude,
}) {
  final nextSunrise = getSunrise(date + dates.msPerDay, observer);
  if (nextSunrise == null) throw StateError('The next sunrise is unavailable for this location.');
  final sunSidereal = sidereal(sunLongitude, ayanamsa);
  final moonSidereal = sidereal(moonLongitude, ayanamsa);
  final nakshatra = getNakshatra(moonSidereal);
  final yoga = getYoga(sunSidereal, moonSidereal);
  final years = calendarYears(year, month, masa.index);
  final abhijit = weekday == 3 ? null : calculateAbhijitMuhurta(sunrise, sunset);
  return PanchangDetails(
    year: year, month: month, day: day, weekday: weekday, colour: weekdayColours[weekday],
    latitude: latitude, longitude: longitude, elevation: observer.height,
    shaka: years.shaka, kali: years.kali, samvatsara: years.samvatsara,
    ayana: getAyana(sunSidereal), drikAyana: getAyana(sunLongitude),
    ritu: rituNames[masa.index ~/ 2], drikRitu: getRitu(sunLongitude),
    isAdhika: masa.isAdhika,
    tithiEnd: findTithiEnd(sunrise),
    nakshatraName: nakshatraNames[nakshatra], nakshatraEnd: findNakshatraEnd(sunrise, ayanamsa),
    yogaName: yogaNames[yoga], yogaEnd: findYogaEnd(sunrise, ayanamsa),
    moonRashi: getRashiName(moonSidereal), sunRashi: getRashiName(sunSidereal),
    nextSunrise: nextSunrise, dayDuration: sunset - sunrise, nightDuration: nextSunrise - sunset,
    // Traditional Panchanga rise/set: first event after this day's sunrise.
    // It may fall after civil midnight (or just beyond the next sunrise).
    moonrise: searchRiseSetMillis(Body.moon, observer, 1, sunrise, 2),
    moonset: searchRiseSetMillis(Body.moon, observer, -1, sunrise, 2),
    civilMoonrise: getMoonrise(date, observer),
    civilMoonset: getMoonset(date, observer),
    abhijit: abhijit == null ? null : PanchangPeriod(abhijit.start, abhijit.end),
    durMuhurtas: durMuhurtas(sunrise.toDouble(), sunset.toDouble(), nextSunrise.toDouble(), weekday),
    tithis: _windows(findTithiTransitions(sunrise, nextSunrise), sunrise, nextSunrise),
    nakshatras: _windows(findNakshatraTransitions(sunrise, nextSunrise, ayanamsa), sunrise, nextSunrise),
    yogas: _windows(findYogaTransitions(sunrise, nextSunrise, ayanamsa), sunrise, nextSunrise),
    karanas: _karanaWindows(sunrise, nextSunrise),
  );
}
