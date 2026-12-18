// The calendar calculations of @ishubhamx/panchangam-js 3.0.0 that the
// website's Panchang engine uses, ported to Dart with the same structure:
//   core/rise-set, core/masa, core/transitions, core/astro-utils (search),
//   ephemeris/ayanamsa (Lahiri), calendar/{tithi,nakshatra,yoga,karana,rashi,
//   ayana-ritu}, muhurta/{rahu-kaal,abhijit}, data/* names.
//
// panchangam-js is MIT licensed; see lib/core/panchang/LICENSES.md.
//
// All instants are UTC milliseconds since the epoch (a JavaScript `Date`
// value). Pure Dart: no Flutter imports.
//
// ignore_for_file: constant_identifier_names
import 'astronomy/astronomy.dart';

const int msPerDay = 86400000;
const int msPerMinute = 60000;

const List<String> tithiNames = [
  'Prathama', 'Dwitiya', 'Tritiya', 'Chaturthi', 'Panchami',
  'Shashthi', 'Saptami', 'Ashtami', 'Navami', 'Dashami',
  'Ekadashi', 'Dwadashi', 'Trayodashi', 'Chaturdashi', 'Purnima',
  'Prathama', 'Dwitiya', 'Tritiya', 'Chaturthi', 'Panchami',
  'Shashthi', 'Saptami', 'Ashtami', 'Navami', 'Dashami',
  'Ekadashi', 'Dwadashi', 'Trayodashi', 'Chaturdashi', 'Amavasya',
];
const List<String> nakshatraNames = [
  'Ashwini', 'Bharani', 'Krittika', 'Rohini', 'Mrigashira', 'Ardra',
  'Punarvasu', 'Pushya', 'Ashlesha', 'Magha', 'Purva Phalguni', 'Uttara Phalguni',
  'Hasta', 'Chitra', 'Swati', 'Vishakha', 'Anuradha', 'Jyeshtha',
  'Mula', 'Purva Ashadha', 'Uttara Ashadha', 'Shravana', 'Dhanishta',
  'Shatabhisha', 'Purva Bhadrapada', 'Uttara Bhadrapada', 'Revati',
];
const List<String> yogaNames = [
  'Vishkambha', 'Priti', 'Ayushman', 'Saubhagya', 'Shobhana', 'Atiganda',
  'Sukarman', 'Dhriti', 'Shula', 'Ganda', 'Vriddhi', 'Dhruva', 'Vyaghata',
  'Harshana', 'Vajra', 'Siddhi', 'Vyatipata', 'Variyana', 'Parigha',
  'Shiva', 'Siddha', 'Sadhya', 'Shubha', 'Shukla', 'Brahma', 'Indra', 'Vaidhriti',
];
const List<String> repeatingKaranaNames = ['Bava', 'Balava', 'Kaulava', 'Taitila', 'Gara', 'Vanija', 'Vishti'];
const List<String> masaNames = [
  'Chaitra', 'Vaishakha', 'Jyeshtha', 'Ashadha', 'Shravana', 'Bhadrapada',
  'Ashwina', 'Kartika', 'Margashirsha', 'Pausha', 'Magha', 'Phalguna',
];
const List<String> rituNames = ['Vasant', 'Grishma', 'Varsha', 'Sharad', 'Hemant', 'Shishir'];
const List<String> ayanaNames = ['Uttarayana', 'Dakshinayana'];
const List<String> pakshaNames = ['Shukla', 'Krishna'];
const List<String> rashiNames = [
  'Aries', 'Taurus', 'Gemini', 'Cancer', 'Leo', 'Virgo',
  'Libra', 'Scorpio', 'Sagittarius', 'Capricorn', 'Aquarius', 'Pisces',
];
const List<String> samvatsaraNames = [
  'Prabhava', 'Vibhava', 'Shukla', 'Pramoda', 'Prajapati', 'Angira', 'Srimukha', 'Bhava', 'Yuva', 'Dhatru',
  'Ishvara', 'Bahudhanya', 'Pramathi', 'Vikrama', 'Vrusha', 'Chitrabhanu', 'Subhanu', 'Tarana', 'Parthiva', 'Vyaya',
  'Sarvajit', 'Sarvadhari', 'Virodhi', 'Vikriti', 'Khara', 'Nandana', 'Vijaya', 'Jaya', 'Manmatha', 'Durmukha',
  'Hemalamba', 'Vilambi', 'Vikari', 'Sharvari', 'Plava', 'Shubhakrit', 'Shobhakrit', 'Krodhi', 'Vishvavasu', 'Parabhava',
  'Plavanga', 'Kilaka', 'Saumya', 'Sadharana', 'Virodhikrit', 'Paridhavi', 'Pramadicha', 'Ananda', 'Rakshasa', 'Nala',
  'Pingala', 'Kalayukti', 'Siddharthi', 'Raudra', 'Durmati', 'Dundubhi', 'Rudhirodgari', 'Raktakshi', 'Krodhana', 'Akshaya',
];

const double _nakshatraWidth = 13 + 1 / 3;

// ---------------------------------------------------------------------------
// Sun / Moon longitudes (apparent, tropical)
// ---------------------------------------------------------------------------

AstroTime _t(int ms) => AstroTime.fromMillis(ms);

/// Ecliptic(GeoVector(Sun, date, true)).elon
double sunLongitudeAt(int ms) => eclipticLongitude(Body.sun, _t(ms));

/// Ecliptic(GeoVector(Moon, date, true)).elon
double moonLongitudeAt(int ms) => eclipticLongitude(Body.moon, _t(ms));

/// (moon - sun) in [0, 360)
double _elongation(int ms) {
  final diff = moonLongitudeAt(ms) - sunLongitudeAt(ms);
  return diff < 0 ? diff + 360 : diff;
}

// ---------------------------------------------------------------------------
// Ayanamsa (Lahiri)
// ---------------------------------------------------------------------------

double getAyanamsa(int ms) {
  const jdUnixEpoch = 2440587.5, jdJ2000 = 2451545.0, daysPerCentury = 36525.0;
  const lahiriJ2000 = (23.0 * 3600.0) + (51.0 * 60.0) + 25.532;
  const rateNewcomb = 5029.0966, newcombQuad = 1.11161;
  final jd = (ms / 86400000.0) + jdUnixEpoch;
  final t = (jd - jdJ2000) / daysPerCentury;
  return (lahiriJ2000 + (rateNewcomb * t) + (newcombQuad * t * t)) / 3600.0;
}

double sidereal(double longitude, double ayanamsa) => (longitude - ayanamsa + 360) % 360;

// ---------------------------------------------------------------------------
// calendar/*
// ---------------------------------------------------------------------------

/// 0-based tithi index from the Sun and Moon longitudes.
int getTithi(double sunLon, double moonLon) {
  var d = moonLon - sunLon;
  if (d < 0) d += 360;
  return d ~/ 12;
}

String getPaksha(int tithi) => (tithi >= 0 && tithi <= 14) ? pakshaNames[0] : pakshaNames[1];

int getNakshatra(double moonLon) => (moonLon / _nakshatraWidth).floor();

int getYoga(double sunLonSidereal, double moonLonSidereal) {
  final total = (sunLonSidereal + moonLonSidereal) % 360;
  return (total / _nakshatraWidth).floor() % 27;
}

String getKarana(double sunLon, double moonLon) {
  var d = moonLon - sunLon;
  if (d < 0) d += 360;
  final abs = (d / 6).floor();
  if (abs == 0) return 'Kimstughna';
  if (abs == 57) return 'Shakuni';
  if (abs == 58) return 'Chatushpada';
  if (abs == 59) return 'Naga';
  return repeatingKaranaNames[(abs - 1) % 7];
}

String getRashiName(double lon) => rashiNames[(lon / 30).floor() % 12];

String getAyana(double sunLon) => (sunLon >= 90 && sunLon < 270) ? ayanaNames[1] : ayanaNames[0];

String getRitu(double sunLon) {
  if (sunLon >= 330 || sunLon < 30) return rituNames[0];
  if (sunLon >= 30 && sunLon < 90) return rituNames[1];
  if (sunLon >= 90 && sunLon < 150) return rituNames[2];
  if (sunLon >= 150 && sunLon < 210) return rituNames[3];
  if (sunLon >= 210 && sunLon < 270) return rituNames[4];
  return rituNames[5];
}

// ---------------------------------------------------------------------------
// core/astro-utils: search()
// ---------------------------------------------------------------------------

/// Binary search for a sign change of [f] within two days after [startMs];
/// 20 halvings, returning the lower bracket (a JavaScript Date value).
int? search(double Function(int ms) f, int startMs) {
  var a = startMs;
  var b = startMs + 2 * msPerDay;
  final fa0 = f(a);
  final fb = f(b);
  if (fa0 * fb >= 0) return null;
  var fa = fa0;
  for (var i = 0; i < 20; i++) {
    final m = ((a + b) / 2).truncate();
    final fm = f(m);
    if (fm * fa < 0) {
      b = m;
    } else {
      a = m;
      fa = fm;
    }
  }
  return a;
}

// ---------------------------------------------------------------------------
// core/rise-set
// ---------------------------------------------------------------------------

({int start, int end}) _startOfLocalDay(int ms, int timezoneOffsetMinutes) {
  final tz = timezoneOffsetMinutes * msPerMinute;
  final local = ms + tz;
  final midnight = local - (local % msPerDay);
  final start = midnight - tz;
  return (start: start, end: start + msPerDay - 1);
}

int? _riseSet(Body body, int direction, int dateMs, Observer observer, int tz, double limitDays) {
  final b = _startOfLocalDay(dateMs, tz);
  final time = searchRiseSet(body, observer, direction, _t(b.start), limitDays);
  if (time == null) return null;
  final ms = time.millis;
  return (ms >= b.start && ms <= b.end) ? ms : null;
}

int? getSunrise(int dateMs, Observer o, {int timezoneOffset = 330}) => _riseSet(Body.sun, 1, dateMs, o, timezoneOffset, 1);
int? getSunset(int dateMs, Observer o, {int timezoneOffset = 330}) => _riseSet(Body.sun, -1, dateMs, o, timezoneOffset, 1);
int? getMoonrise(int dateMs, Observer o, {int timezoneOffset = 330}) => _riseSet(Body.moon, 1, dateMs, o, timezoneOffset, 1.25);
int? getMoonset(int dateMs, Observer o, {int timezoneOffset = 330}) => _riseSet(Body.moon, -1, dateMs, o, timezoneOffset, 1.25);

/// SearchRiseSet(body, observer, direction, from, limitDays).date in ms.
int? searchRiseSetMillis(Body body, Observer o, int direction, int fromMs, double limitDays) =>
    searchRiseSet(body, o, direction, _t(fromMs), limitDays)?.millis;

// ---------------------------------------------------------------------------
// core/masa
// ---------------------------------------------------------------------------

class Masa {
  final int index;
  final String name;
  final bool isAdhika;
  const Masa(this.index, this.name, this.isAdhika);
}

/// Amanta month (the website always asks for "amanta").
Masa getMasa(double sunLon, double moonLon, int dateMs) {
  var diff = moonLon - sunLon;
  while (diff < 0) {
    diff += 360;
  }
  double angleFunc(AstroTime t) {
    final d = AstroTime.fromMillis(t.millis);
    final s = eclipticLongitude(Body.sun, d);
    final m = eclipticLongitude(Body.moon, d);
    var df = m - s;
    while (df < 0) {
      df += 360;
    }
    while (df >= 360) {
      df -= 360;
    }
    if (df > 180) df -= 360;
    return df;
  }

  final daysBack = diff / 12.19;
  final startTime = (dateMs - (daysBack + 1) * msPerDay).truncate();
  final st = _t(startTime);
  final backwardEvent = searchRoot(angleFunc, st, st.addDays(5));
  final anchorDate = backwardEvent != null ? backwardEvent.millis : dateMs;

  final ayanamsa = getAyanamsa(anchorDate);
  final sunSiderealStart = (sunLongitudeAt(anchorDate) - ayanamsa + 360) % 360;
  final sunRashiStart = (sunSiderealStart / 30).floor();

  final nextNewMoonEst = anchorDate + 28 * msPerDay;
  final est = _t(nextNewMoonEst);
  final nextEvent = searchRoot(angleFunc, est, est.addDays(4));
  final nextNewMoonDate = nextEvent != null ? nextEvent.millis : nextNewMoonEst;

  final ayanamsaEnd = getAyanamsa(nextNewMoonDate);
  final sunSiderealEnd = (sunLongitudeAt(nextNewMoonDate) - ayanamsaEnd + 360) % 360;
  final sunRashiEnd = (sunSiderealEnd / 30).floor();

  final isAdhika = sunRashiStart == sunRashiEnd;
  final masaIndex = (sunRashiStart + 1) % 12;
  return Masa(masaIndex, masaNames[masaIndex], isAdhika);
}

// ---------------------------------------------------------------------------
// core/transitions
// ---------------------------------------------------------------------------

class Transition {
  final int index;
  final String name;
  final int startTime;
  final int endTime;
  const Transition(this.index, this.name, this.startTime, this.endTime);
}

int? findNakshatraEnd(int ms, double ayanamsa) {
  final moonSid = (moonLongitudeAt(ms) - ayanamsa + 360) % 360;
  final current = (moonSid / _nakshatraWidth).floor();
  final targetLon = ((current + 1) * _nakshatraWidth) % 360;
  return search((d) {
    final m = (moonLongitudeAt(d) - ayanamsa + 360) % 360;
    var diff = m - targetLon;
    if (diff > 180) diff -= 360;
    if (diff < -180) diff += 360;
    return diff;
  }, ms);
}

double _tithiFunc(int d, double targetAngle) {
  var diff = _elongation(d);
  if (targetAngle == 0) {
    if (diff > 180) return diff - 360;
    return diff;
  }
  if (diff < targetAngle - 180) diff += 360;
  return diff - targetAngle;
}

int? findTithiEnd(int ms) {
  final current = _elongation(ms) ~/ 12;
  final targetAngle = ((current + 1) * 12) % 360;
  return search((d) => _tithiFunc(d, targetAngle.toDouble()), ms);
}

int? findYogaEnd(int ms, double ayanamsa) {
  double sidSum(int d) =>
      (((sunLongitudeAt(d) - ayanamsa + 360) % 360) + ((moonLongitudeAt(d) - ayanamsa + 360) % 360)) % 360;
  const yogaWidth = 360 / 27;
  final index = (sidSum(ms) / yogaWidth).floor();
  final nextBoundary = (index + 1) * yogaWidth;
  return search((d) {
    var total = sidSum(d);
    if (total < 90 && nextBoundary > 270) total += 360;
    return total - nextBoundary;
  }, ms);
}

List<Transition> findTithiTransitions(int startMs, int endMs) {
  final transitions = <Transition>[];
  var current = startMs;
  int tithiAt(int ms) => getTithi(sunLongitudeAt(ms), moonLongitudeAt(ms));
  var last = tithiAt(current);
  while (current < endMs) {
    final idx = _elongation(current) ~/ 12;
    final target = (((idx + 1) * 12) % 360).toDouble();
    final next = search((d) => _tithiFunc(d, target), current);
    if (next == null || next > endMs) {
      transitions.add(Transition(last, tithiNames[last], current, endMs));
      break;
    }
    transitions.add(Transition(last, tithiNames[last], current, next));
    current = next + msPerMinute;
    last = tithiAt(current);
  }
  return transitions;
}

List<Transition> findNakshatraTransitions(int startMs, int endMs, double ayanamsa) {
  final transitions = <Transition>[];
  var current = startMs;
  double sidMoon(int d) => (moonLongitudeAt(d) - ayanamsa + 360) % 360;
  var last = getNakshatra(sidMoon(current));
  while (current < endMs) {
    final idx = (sidMoon(current) / _nakshatraWidth).floor();
    final targetLon = ((idx + 1) * _nakshatraWidth) % 360;
    final next = search((d) {
      var diff = sidMoon(d) - targetLon;
      if (diff > 180) diff -= 360;
      if (diff < -180) diff += 360;
      return diff;
    }, current);
    if (next == null || next > endMs) {
      transitions.add(Transition(last, nakshatraNames[last], current, endMs));
      break;
    }
    transitions.add(Transition(last, nakshatraNames[last], current, next));
    current = next + msPerMinute;
    last = getNakshatra(sidMoon(current));
  }
  return transitions;
}

List<Transition> findYogaTransitions(int startMs, int endMs, double ayanamsa) {
  final transitions = <Transition>[];
  var current = startMs;
  double sidSum(int d) =>
      (((sunLongitudeAt(d) - ayanamsa + 360) % 360) + ((moonLongitudeAt(d) - ayanamsa + 360) % 360)) % 360;
  int yogaAt(int d) => getYoga((sunLongitudeAt(d) - ayanamsa + 360) % 360, (moonLongitudeAt(d) - ayanamsa + 360) % 360);
  var last = yogaAt(current);
  while (current < endMs) {
    const yogaWidth = 360 / 27;
    final idx = (sidSum(current) / yogaWidth).floor();
    final nextBoundary = (idx + 1) * yogaWidth;
    final next = search((d) {
      var total = sidSum(d);
      if (total < 90 && nextBoundary > 270) total += 360;
      return total - nextBoundary;
    }, current);
    if (next == null || next > endMs) {
      transitions.add(Transition(last, yogaNames[last], current, endMs));
      break;
    }
    transitions.add(Transition(last, yogaNames[last], current, next));
    current = next + msPerMinute;
    last = yogaAt(current);
  }
  return transitions;
}

// ---------------------------------------------------------------------------
// muhurta/rahu-kaal, muhurta/abhijit
// ---------------------------------------------------------------------------

const List<int> _rahuIndex = [8, 2, 7, 5, 6, 4, 3];
const List<int> _yamagandaIndex = [5, 4, 3, 2, 1, 7, 6];
const List<int> _gulikaIndex = [7, 6, 5, 4, 3, 2, 1];

({int start, int end}) _eighth(int sunrise, int sunset, int portion) {
  final portionMs = ((sunset - sunrise) / 8).floor();
  return (start: sunrise + ((portion - 1) * portionMs), end: sunrise + (portion * portionMs));
}

({int start, int end}) calculateRahuKalam(int sunrise, int sunset, int vara) => _eighth(sunrise, sunset, _rahuIndex[vara]);
({int start, int end}) calculateYamagandaKalam(int sunrise, int sunset, int vara) => _eighth(sunrise, sunset, _yamagandaIndex[vara]);
({int start, int end}) calculateGulikaKalam(int sunrise, int sunset, int vara) => _eighth(sunrise, sunset, _gulikaIndex[vara]);

({int start, int end}) calculateAbhijitMuhurta(int sunrise, int sunset) {
  final day = sunset - sunrise;
  return (start: sunrise + ((7 * day) / 15).floor(), end: sunrise + ((8 * day) / 15).floor());
}
