import 'dart:convert';
import 'dart:io';

import 'package:arjun_guruji/core/panchang/dates.dart';
import 'package:arjun_guruji/core/panchang/panchang_engine.dart';

/// Largest time difference seen per field (seconds), over a whole fixture file.
class Drift {
  final Map<String, double> max = {};
  final Map<String, String> where = {};
  void note(String field, double seconds, String label) {
    if (seconds > (max[field] ?? -1)) {
      max[field] = seconds;
      where[field] = label;
    }
  }

  double get worst => max.values.fold(0.0, (a, b) => a > b ? a : b);

  String report(String title) {
    final keys = max.keys.toList()..sort();
    final b = StringBuffer('$title: max time difference per field (seconds)\n');
    for (final k in keys) {
      b.writeln('  ${k.padRight(28)} ${max[k]!.toStringAsFixed(3).padLeft(9)}   (${where[k]})');
    }
    return b.toString();
  }
}

List<Map<String, dynamic>> loadFixture(String name) {
  final bytes = File('test/fixtures/panchang/$name').readAsBytesSync();
  final text = utf8.decode(gzip.decode(bytes));
  return (jsonDecode(text) as List).cast<Map<String, dynamic>>();
}

/// Compares one fixture record with the Dart engine. Names must match exactly;
/// times are recorded in [drift]. Returns a list of name mismatches.
List<String> compareRecord(Map<String, dynamic> r, Drift drift) {
  final problems = <String>[];
  final date = r['date'] as String;
  final label = '$date ${r['city']}';
  final day = PanchangEngine.getForKey(date, r['city'] as String, detailed: true);
  if (day == null) return ['$label: engine returned null'];
  final base = dateMillis(date)!;

  void name(String field, Object? expected, Object? actual) {
    if (expected != actual) problems.add('$label: $field expected $expected, got $actual');
  }

  void time(String field, num? expected, num? actual) {
    if (expected == null || actual == null) {
      if ((expected == null) != (actual == null)) problems.add('$label: $field expected $expected, got ${actual == null ? null : actual - base}');
      return;
    }
    drift.note(field, ((actual - base) - expected).abs() / 1000, label);
  }

  void windows(String field, List expected, List<PanchangWindow> actual, {bool index = false}) {
    if (expected.length != actual.length) {
      problems.add('$label: $field has ${actual.length} rows, expected ${expected.length}');
      return;
    }
    for (var i = 0; i < expected.length; i++) {
      final e = expected[i] as Map<String, dynamic>;
      name('$field[$i].name', e['name'], actual[i].name);
      name('$field[$i].endsWithinDay', e['endsWithinDay'], actual[i].endsWithinDay);
      if (index) name('$field[$i].index', e['index'], actual[i].index);
      time('$field.start', e['start'] as num?, actual[i].start);
      time('$field.end', e['end'] as num?, actual[i].end);
    }
  }

  final d = day.details!;
  final x = r['details'] as Map<String, dynamic>;
  name('tithiName', r['tithiName'], day.tithiName);
  name('paksha', r['paksha'], day.paksha);
  name('lunarMonth', r['lunarMonth'], day.lunarMonth);
  name('displayName', r['displayName'], day.displayName);
  name('samvatsara', r['samvatsara'], day.samvatsara);
  name('ayana', r['ayana'], day.ayana);
  name('ritu', r['ritu'], day.ritu);
  name('isAdhika', r['isAdhika'], day.isAdhika);
  name('weekday', r['weekday'], day.weekday);
  time('tithiEnd', r['tithiEnd'] as num?, day.tithiEnd);
  for (final f in ['sunrise', 'sunset', 'rahuStart', 'rahuEnd', 'yamagandaStart', 'yamagandaEnd', 'gulikaStart', 'gulikaEnd']) {
    final actual = {
      'sunrise': day.sunrise, 'sunset': day.sunset, 'rahuStart': day.rahuStart, 'rahuEnd': day.rahuEnd,
      'yamagandaStart': day.yamagandaStart, 'yamagandaEnd': day.yamagandaEnd, 'gulikaStart': day.gulikaStart, 'gulikaEnd': day.gulikaEnd,
    }[f];
    time(f, r[f] as num?, actual);
  }
  final segs = r['segments'] as List;
  if (segs.length != day.segments.length) {
    problems.add('$label: ${day.segments.length} tithi segments, expected ${segs.length}');
  } else {
    for (var i = 0; i < segs.length; i++) {
      final e = segs[i] as Map<String, dynamic>;
      name('segments[$i].tithiName', e['tithiName'], day.segments[i].tithiName);
      name('segments[$i].paksha', e['paksha'], day.segments[i].paksha);
      time('segments.start', e['start'] as num?, day.segments[i].start);
      time('segments.end', e['end'] as num?, day.segments[i].end);
    }
  }

  name('details.colour', x['colour'], d.colour);
  name('details.shaka', x['shaka'], d.shaka);
  name('details.kali', x['kali'], d.kali);
  name('details.samvatsara', x['samvatsara'], d.samvatsara);
  name('details.ayana', x['ayana'], d.ayana);
  name('details.drikAyana', x['drikAyana'], d.drikAyana);
  name('details.ritu', x['ritu'], d.ritu);
  name('details.drikRitu', x['drikRitu'], d.drikRitu);
  name('details.isAdhika', x['isAdhika'], d.isAdhika);
  name('details.nakshatraName', x['nakshatraName'], d.nakshatraName);
  name('details.yogaName', x['yogaName'], d.yogaName);
  name('details.moonRashi', x['moonRashi'], d.moonRashi);
  name('details.sunRashi', x['sunRashi'], d.sunRashi);
  time('details.tithiEnd', x['tithiEnd'] as num?, d.tithiEnd);
  time('nakshatraEnd', x['nakshatraEnd'] as num?, d.nakshatraEnd);
  time('yogaEnd', x['yogaEnd'] as num?, d.yogaEnd);
  time('nextSunrise', x['nextSunrise'] as num?, d.nextSunrise);
  time('dayDuration', (x['dayDuration'] as num) + 0, d.dayDuration + base);
  time('nightDuration', (x['nightDuration'] as num) + 0, d.nightDuration + base);
  time('moonrise', x['moonrise'] as num?, d.moonrise);
  time('moonset', x['moonset'] as num?, d.moonset);
  time('civilMoonrise', x['civilMoonrise'] as num?, d.civilMoonrise);
  time('civilMoonset', x['civilMoonset'] as num?, d.civilMoonset);
  final ab = x['abhijit'] as Map<String, dynamic>?;
  if ((ab == null) != (d.abhijit == null)) {
    problems.add('$label: abhijit presence differs');
  } else if (ab != null) {
    time('abhijit.start', ab['start'] as num?, d.abhijit!.start);
    time('abhijit.end', ab['end'] as num?, d.abhijit!.end);
  }
  final dm = x['durMuhurtas'] as List;
  if (dm.length != d.durMuhurtas.length) {
    problems.add('$label: ${d.durMuhurtas.length} Dur Muhurta windows, expected ${dm.length}');
  } else {
    for (var i = 0; i < dm.length; i++) {
      time('durMuhurta.start', (dm[i] as Map)['start'] as num?, d.durMuhurtas[i].start);
      time('durMuhurta.end', (dm[i] as Map)['end'] as num?, d.durMuhurtas[i].end);
    }
  }
  windows('tithis', x['tithis'] as List, d.tithis, index: true);
  windows('nakshatras', x['nakshatras'] as List, d.nakshatras);
  windows('yogas', x['yogas'] as List, d.yogas);
  windows('karanas', x['karanas'] as List, d.karanas);
  return problems;
}
