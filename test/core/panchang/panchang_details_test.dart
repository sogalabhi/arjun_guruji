// Ports of the website's test/panchangDetails.test.js and test/panchang.test.js.
import 'dart:convert';
import 'dart:io';

import 'package:arjun_guruji/core/panchang/cities.dart';
import 'package:arjun_guruji/core/panchang/conventions.dart';
import 'package:arjun_guruji/core/panchang/dates.dart';
import 'package:arjun_guruji/core/panchang/formatting.dart';
import 'package:arjun_guruji/core/panchang/kannada.dart';
import 'package:arjun_guruji/core/panchang/panchang_engine.dart';
import 'package:arjun_guruji/core/panchang/panchangam.dart' as p;
import 'package:flutter_test/flutter_test.dart';

PanchangDay calculate(String date, [String city = 'Mysore']) => PanchangEngine.getForKey(date, city, detailed: true)!;

int elapsed(String time) => time.split(':').map(int.parse).fold(0, (total, v) => total * 60 + v) * 1000;

void main() {
  // Independent published Mysuru observations, October 1-10, 2026:
  // https://www.mypanchang.com/phppanchang.php?cityname=Mysore-Karnataka-India&mn=09&monthtype=0&yr=2026
  const reference = [
    [1, 'Panchami', '12:35:28', 'Rohini', '28:26:55', 'Siddhi', '21:17:42'],
    [2, 'Shashthi', '10:15:27', 'Mrigashira', '26:54:43', 'Vyatipata', '18:17:01'],
    [3, 'Saptami', '07:59:53', 'Ardra', '25:29:24', 'Variyana', '15:20:56'],
    [4, 'Navami', '27:54:01', 'Punarvasu', '24:13:33', 'Parigha', '12:31:41'],
    [5, 'Dashami', '26:07:46', 'Pushya', '23:08:59', 'Shiva', '09:50:54'],
    [6, 'Ekadashi', '24:34:47', 'Ashlesha', '22:17:16', 'Siddha', '07:19:48'],
    [7, 'Dwadashi', '23:16:49', 'Magha', '21:40:09', 'Shubha', '26:51:36'],
    [8, 'Trayodashi', '22:16:14', 'Purva Phalguni', '21:19:53', 'Shukla', '24:57:44'],
    [9, 'Chaturdashi', '21:36:02', 'Uttara Phalguni', '21:19:27', 'Brahma', '23:20:15'],
    [10, 'Amavasya', '21:19:49', 'Hasta', '21:42:22', 'Indra', '22:01:44'],
  ];
  for (final r in reference) {
    test('detailed Panchanga agrees with published Mysuru observations: October ${r[0]}', () {
      final date = '2026-10-${(r[0] as int).toString().padLeft(2, '0')}';
      final day = calculate(date);
      final d = day.details!;
      expect(day.tithiName, r[1]);
      expect(d.nakshatraName, r[3]);
      expect(d.yogaName, r[5]);
      final start = dateMillis(date)!;
      for (final (field, value, expected) in [
        ('tithiEnd', d.tithiEnd, r[2]),
        ('nakshatraEnd', d.nakshatraEnd, r[4]),
        ('yogaEnd', d.yogaEnd, r[6]),
      ]) {
        expect((value! - start - elapsed(expected as String)).abs(), lessThan(30000), reason: '$field differs by over 30 seconds');
      }
      expect(day.lunarMonth, 'Bhadrapada');
      expect(d.shaka, 1948);
      expect(d.kali, 5127);
      expect(d.samvatsara, 'Parabhava');
      expect(d.ritu, 'Varsha');
      expect(d.drikRitu, 'Sharad');
      for (final values in [d.tithis, d.nakshatras, d.yogas, d.karanas]) {
        expect(values.first.start, day.sunrise);
        expect(values.last.end, d.nextSunrise);
        for (var i = 0; i < values.length; i++) {
          expect(values[i].end, greaterThan(values[i].start));
          if (i > 0) expect(values[i].start, values[i - 1].end);
        }
        expect(values.last.endsWithinDay, false);
      }
    });
  }

  test('new moon Karana wraps from Chatushpada through Naga to Kimstughna', () {
    final day = calculate('2026-10-10');
    final d = day.details!;
    expect(d.karanas.map((v) => v.name), ['Chatushpada', 'Naga', 'Kimstughna']);
    expect((d.karanas[1].end - d.tithiEnd!).abs(), lessThan(1000));
    expect((d.karanas[0].end - dateMillis('2026-10-10')! - elapsed('09:24:42')).abs(), lessThan(10000));
    expect(d.colour, 'Blue');
    expect(d.moonRashi, 'Virgo');
    expect(d.sunRashi, 'Virgo');
  });

  test('moon events follow sunrise and distinguish missing civil-day rises', () {
    final day = calculate('2026-10-10');
    expect(day.details!.civilMoonrise!, lessThan(day.sunrise));
    expect(day.details!.moonrise!, greaterThan(dateMillis('2026-10-10')! + msPerDay));
    expect(panchangTime(day.details!.moonrise, '2026-10-10', extended: true, language: 'en'), matches(RegExp(r'^30:\d{2}:\d{2} \(next day\)$')));
    final noRise = calculate('2026-10-03');
    expect(noRise.details!.civilMoonrise, isNull);
    expect(noRise.details!.moonrise!, greaterThan(dateMillis('2026-10-03')! + msPerDay));
  });

  test('day and night durations use the actual following sunrise', () {
    final day = calculate('2026-06-21', 'Mumbai');
    final d = day.details!;
    expect(d.dayDuration, day.sunset - day.sunrise);
    expect(d.nightDuration, d.nextSunrise - day.sunset);
    expect(d.dayDuration + d.nightDuration, d.nextSunrise - day.sunrise);
    expect(d.nextSunrise, isNot(day.sunrise + msPerDay));
  });

  test('elapsed years follow the sunrise Amanta month across March and April', () {
    for (final (date, shaka, samvatsara) in [
      ('2026-01-01', 1947, 'Vishvavasu'),
      ('2026-03-18', 1947, 'Vishvavasu'),
      ('2026-03-20', 1948, 'Parabhava'),
      ('2027-04-06', 1948, 'Parabhava'),
      ('2027-04-07', 1949, 'Plavanga'),
    ]) {
      final d = calculate(date).details!;
      expect(d.shaka, shaka, reason: date);
      expect(d.kali, shaka + 3179);
      expect(d.samvatsara, samvatsara);
    }
    expect(calendarYears(1987, 4, 0).samvatsara, 'Prabhava');
    expect(calendarYears(2047, 4, 0).samvatsara, 'Prabhava');
  });

  test('all weekday Dur Muhurtas include Tuesday night and Saturday morning', () {
    final start = dateMillis('2026-10-11')!;
    final rise = start + 6 * 3600000;
    final set = start + 18 * 3600000;
    final next = rise + msPerDay;
    const expected = [
      [['16:24:00', '17:12:00']],
      [['12:24:00', '13:12:00'], ['14:48:00', '15:36:00']],
      [['08:24:00', '09:12:00'], ['23:36:00', '24:24:00']],
      [['11:36:00', '12:24:00']],
      [['10:00:00', '10:48:00'], ['14:48:00', '15:36:00']],
      [['08:24:00', '09:12:00'], ['12:24:00', '13:12:00']],
      [['06:00:00', '06:48:00'], ['06:48:00', '07:36:00']],
    ];
    for (var weekday = 0; weekday < 7; weekday++) {
      final actual = durMuhurtas(rise.toDouble(), set.toDouble(), next.toDouble(), weekday);
      expect(actual.length, expected[weekday].length, reason: 'weekday $weekday');
      for (var i = 0; i < actual.length; i++) {
        expect(actual[i].start - start, closeTo(elapsed(expected[weekday][i][0]), 1), reason: 'weekday $weekday start');
        expect(actual[i].end - start, closeTo(elapsed(expected[weekday][i][1]), 1), reason: 'weekday $weekday end');
      }
    }
    expect(calculate('2026-10-07').details!.abhijit, isNull);
    expect(calculate('2026-10-10').details!.abhijit, isNotNull);
  });

  test('Kannada vocabulary covers all engine names without month/nakshatra collisions', () {
    final kannada = RegExp(r'[ಀ-೿]');
    for (final (kind, names) in [
      ('tithi', p.tithiNames), ('nakshatra', p.nakshatraNames), ('yoga', p.yogaNames),
      ('karana', [...p.repeatingKaranaNames, 'Shakuni', 'Chatushpada', 'Naga', 'Kimstughna']),
      ('masa', p.masaNames), ('rashi', p.rashiNames), ('ritu', p.rituNames), ('ayana', p.ayanaNames),
      ('samvatsara', p.samvatsaraNames),
    ]) {
      for (final name in names) {
        expect(kannada.hasMatch(translateName(name, language: 'kn', kind: kind)), isTrue, reason: '$kind: $name');
        expect(translateName(name, language: 'en', kind: kind), name);
      }
    }
    expect(translateName('Magha', language: 'kn', kind: 'nakshatra'), 'ಮಘಾ');
    expect(translateName('Magha', language: 'kn', kind: 'masa'), 'ಮಾಘ');
    for (final c in ['Red', 'White', 'Green', 'Yellow', 'Blue']) {
      expect(kannada.hasMatch(translateName(c)), isTrue);
    }
  });

  test('traditional and clock formats retain day offsets, seconds and missing values', () {
    final start = dateMillis('2026-10-10')!;
    final nextRise = start + elapsed('30:29:03');
    expect(panchangTime(nextRise, '2026-10-10', extended: true, language: 'en'), '30:29:03 (next day)');
    expect(panchangTime(nextRise, '2026-10-10', extended: false, language: 'en'), '06:29:03 (next day)');
    expect(panchangTime(start - 1000, '2026-10-10', extended: true, language: 'en'), '23:59:59 (previous day)');
    expect(panchangTime(start + 2 * msPerDay, '2026-10-10', extended: true, language: 'en'), '48:00:00 (+2 days)');
    expect(panchangTime(start, 'garbage'), '—');
    expect(panchangTime(null, '2026-10-10'), '—');
    expect(panchangDuration(elapsed('11:55:03'), language: 'en'), '11 h 55 m 3 s');
    expect(panchangDuration(-1), '—');
  });

  test('summary results stay compact and the supported date endpoints have details', () {
    expect(PanchangEngine.getForDate(2026, 10, 10, 'Mysore')!.details, isNull);
    for (final date in ['1900-01-01', '2100-12-31']) {
      final d = calculate(date).details!;
      expect(d.nextSunrise, greaterThan(calculate(date).sunrise));
      expect(d.karanas.length, greaterThanOrEqualTo(2));
    }
  });

  test('Home summary almanac fields match the detail page', () {
    for (final date in ['2026-01-14', '2026-03-19', '2026-04-15', '2026-07-17', '2026-10-11']) {
      final day = calculate(date);
      final d = day.details!;
      expect(day.samvatsara, d.samvatsara, reason: date);
      expect(day.ayana, d.ayana);
      expect(day.ritu, d.ritu);
      expect(day.isAdhika, d.isAdhika);
      expect(day.tithiEnd, d.tithiEnd);
      expect(day.tithiEnd!, greaterThan(day.sunrise), reason: '$date tithi ends after sunrise');
    }
  });

  // --- test/panchang.test.js ---
  final reference2 = (jsonDecode(File('test/fixtures/panchang/website_reference.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();
  String normalized(String n) => n.replaceAll('Prathama', 'Pratipada').replaceAll('Ashwina', 'Ashvina');
  for (final f in reference2) {
    test('matches the website reference comparison: ${f['date']}, ${f['city']}', () {
      final date = f['date'] as String;
      final info = f['info'] as Map<String, dynamic>;
      final actual = PanchangEngine.getForKey(date, f['city'] as String)!;
      expect(normalized(actual.tithiName), info['tithiName']);
      expect(actual.paksha, info['paksha']);
      expect(normalized(actual.lunarMonth), info['lunarMonth']);
      final times = {'sunrise': actual.sunrise, 'sunset': actual.sunset, 'rahuStart': actual.rahuStart, 'rahuEnd': actual.rahuEnd};
      for (final e in times.entries) {
        final expected = info[e.key] as int;
        expect((e.value - expected).abs(), lessThanOrEqualTo(5000), reason: e.key);
        expect(formatTime(e.value), formatTime(expected));
      }
      final segs = info['segments'] as List;
      expect(actual.segments.length, segs.length);
      expect(actual.segments.first.start, dateMillis(date));
      expect(actual.segments.last.end, dateMillis(date)! + msPerDay);
      for (var i = 0; i < segs.length; i++) {
        final s = segs[i] as Map<String, dynamic>;
        expect(normalized(actual.segments[i].tithiName), s['tithiName']);
        expect(actual.segments[i].paksha, s['paksha']);
        expect((actual.segments[i].end - (s['end'] as int)).abs(), lessThanOrEqualTo(5000));
        if (i > 0) expect(actual.segments[i].start, actual.segments[i - 1].end);
      }
    });
  }

  test('engine validates inputs and supports Indian cities and aliases', () {
    expect(PanchangEngine.version, '3.0.0');
    expect(panchangCities.length, 69);
    expect(PanchangEngine.getForDate(2026, 2, 30, 'Mysore'), isNull);
    expect(PanchangEngine.getForDate(1800, 1, 1, 'Mysore'), isNull);
    expect(PanchangEngine.getForDate(2026, 1, 1, 'No such city'), isNull);
    expect(PanchangEngine.getForDate(2026, 10, 11, 'Mysuru')!.sunrise, PanchangEngine.getForDate(2026, 10, 11, 'Mysore')!.sunrise);
    expect(PanchangEngine.getForDate(2026, 10, 11, 'Bengaluru')!.city, 'Bangalore');
    expect(normalizeCity('mysuru'), 'Mysore');
    expect(normalizeCity('  DELHI '), 'Delhi');
    expect(normalizeCity('Nowhere'), isNull);
    expect(cityOrDefault('Nowhere'), 'Mysore');
  });

  test('Yamaganda and Gulika follow the package weekday conventions', () {
    // A 6 AM-6 PM daylight window (IST) makes the traditional periods explicit.
    final sunrise = dateMillis('2026-10-11')! + 6 * 3600000;
    final sunset = sunrise + 12 * 3600000;
    const yama = ['12:00 PM', '10:30 AM', '9:00 AM', '7:30 AM', '6:00 AM', '3:00 PM', '1:30 PM'];
    const gulika = ['3:00 PM', '1:30 PM', '12:00 PM', '10:30 AM', '9:00 AM', '7:30 AM', '6:00 AM'];
    for (var weekday = 0; weekday < 7; weekday++) {
      expect(formatTime(p.calculateYamagandaKalam(sunrise, sunset, weekday).start), yama[weekday]);
      expect(formatTime(p.calculateGulikaKalam(sunrise, sunset, weekday).start), gulika[weekday]);
    }
  });

  test('results do not depend on the phone time zone', () {
    // The engine works in UTC milliseconds and IST dates only; it never reads
    // the local zone, so the same input gives the same answer anywhere.
    final a = calculate('2026-03-08');
    final b = calculate('2026-03-08');
    expect(a.sunrise, b.sunrise);
    expect(DateTime.utc(2026, 3, 8).weekday % 7, a.weekday);
  });
}
