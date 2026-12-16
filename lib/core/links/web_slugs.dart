// The website's English-letter link names for programmes, so a link shared from
// the website (https://arjunguruji.vercel.app/events/shri-mahaganapati-homa-2025-09-22)
// opens the same programme in the app, and the app shares the same links.
//
// A faithful port of toLatin/toSlug (arjun-guruji-web src/data/search.js) and
// withSlugs/seriesSlug (src/data/eventSchedule.js). Keep them in step: the
// test in test/core/links/web_slugs_test.dart holds values made by the website code.

import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_schedule.dart';

const _vowels = {
  'ಅ': 'a', 'ಆ': 'aa', 'ಇ': 'i', 'ಈ': 'ii', 'ಉ': 'u', 'ಊ': 'uu', 'ಋ': 'R',
  'ಎ': 'e', 'ಏ': 'e', 'ಐ': 'ai', 'ಒ': 'o', 'ಓ': 'o', 'ಔ': 'au',
};
const _consonants = {
  'ಕ': 'k', 'ಖ': 'kh', 'ಗ': 'g', 'ಘ': 'gh', 'ಙ': 'n',
  'ಚ': 'ch', 'ಛ': 'chh', 'ಜ': 'j', 'ಝ': 'jh', 'ಞ': 'n',
  'ಟ': 't', 'ಠ': 'th', 'ಡ': 'd', 'ಢ': 'dh', 'ಣ': 'n',
  'ತ': 't', 'ಥ': 'th', 'ದ': 'd', 'ಧ': 'dh', 'ನ': 'n',
  'ಪ': 'p', 'ಫ': 'ph', 'ಬ': 'b', 'ಭ': 'bh', 'ಮ': 'm',
  'ಯ': 'y', 'ರ': 'r', 'ಱ': 'r', 'ಲ': 'l', 'ವ': 'v',
  'ಶ': 'sh', 'ಷ': 'sh', 'ಸ': 's', 'ಹ': 'h', 'ಳ': 'l', 'ೞ': 'l',
};
const _vowelSigns = {
  'ಾ': 'aa', 'ಿ': 'i', 'ೀ': 'ii', 'ು': 'u', 'ೂ': 'uu', 'ೃ': 'R',
  'ೆ': 'e', 'ೇ': 'e', 'ೈ': 'ai', 'ೊ': 'o', 'ೋ': 'o', 'ೌ': 'au',
};
const _virama = '್';
const _anusvara = 'ಂ';
const _visarga = 'ಃ';
final _nasalBefore = RegExp(r'^[kgcjtdn]');

/// Kannada script to English letters; other characters pass through lowercased.
String toLatin(String text) {
  final chars = text.runes.map(String.fromCharCode).toList();
  final out = StringBuffer();
  for (var i = 0; i < chars.length; i++) {
    final c = chars[i];
    final next = i + 1 < chars.length ? chars[i + 1] : null;
    final consonant = _consonants[c];
    if (consonant != null) {
      out.write(consonant);
      if (next == _virama) {
        i++;
      } else if (next != null && _vowelSigns[next] != null) {
        out.write(_vowelSigns[chars[++i]]);
      } else {
        out.write('a');
      }
    } else if (_vowels[c] != null) {
      out.write(_vowels[c]);
    } else if (c == _anusvara) {
      out.write(_nasalBefore.hasMatch(_consonants[next] ?? '') ? 'n' : 'm');
    } else if (c == _visarga) {
      out.write('h');
    } else {
      out.write(c.toLowerCase());
    }
  }
  return out.toString();
}

/// Readable English-letter form for links: ಶ್ರೀ ಮಹಾಗಣಪತಿ ಹೋಮ → "shri-mahaganapati-homa".
String toSlug(String text) => toLatin(text.toLowerCase())
    .replaceAll('R', 'ru')
    .replaceAll('aa', 'a')
    .replaceAll('ii', 'i')
    .replaceAll('uu', 'u')
    .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
    .replaceAll(RegExp(r'^-+|-+$'), '');

final _digits = RegExp(r'[0-9೦-೯]+');
const _dayMs = 86400000;
const _istMs = 19800000;

String _istDate(DateTime start) {
  final day = ((start.millisecondsSinceEpoch + _istMs) / _dayMs).floor();
  final d = DateTime.fromMillisecondsSinceEpoch(day * _dayMs, isUtc: true);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
}

/// Each programme's link name, as the website gives it: the title plus the start
/// date in India ("shri-mahaganapati-homa-2025-09-22"), or the title alone for
/// weekly programmes, or the record's own fixed link name (its "slug" field).
/// Repeats get -2, -3 in id order. Keyed by event id.
Map<String, String> eventSlugs(Iterable<EventEntity> events) {
  final sorted = events.toList()..sort((a, b) => a.id.compareTo(b.id));
  final taken = <String, int>{};
  final slugs = <String, String>{};
  for (final event in sorted) {
    final name = toSlug(event.title.trim().replaceAll(_digits, ' '));
    final frequency = (event.frequency ?? '').trim().toLowerCase();
    final fixed = toSlug(event.linkName.trim());
    final base = fixed.isNotEmpty
        ? fixed
        : name.isEmpty
        ? (toSlug(event.id).isEmpty ? 'event' : toSlug(event.id))
        : frequency == 'weekly'
            ? name
            : '$name-${_istDate(event.startDate)}';
    final count = (taken[base] ?? 0) + 1;
    taken[base] = count;
    slugs[event.id] = count == 1 ? base : '$base-$count';
  }
  return slugs;
}

/// The website's link name for a series ("navaratri-2026").
String seriesSlug(String name) {
  final slug = toSlug(name.trim());
  return slug.isEmpty ? 'series' : slug;
}

/// The programme a website link names: by link name first, then by Firestore id
/// (links made before link names existed, and the app's older share links).
EventEntity? findEventByLink(List<EventEntity> events, String key) {
  final decoded = _decode(key);
  final slugs = eventSlugs(events);
  for (final event in events) {
    if (slugs[event.id] == key || slugs[event.id] == decoded) return event;
  }
  for (final event in events) {
    if (event.id == key || event.id == decoded) return event;
  }
  return null;
}

/// The series a website link names: by link name, or by the series' own name.
EventSeries? findSeriesByLink(List<EventEntity> events, String key) {
  final decoded = _decode(key).trim();
  for (final series in seriesList(events)) {
    final slug = seriesSlug(series.name);
    if (slug == key || slug == decoded || series.name == decoded) return series;
  }
  return null;
}

/// The website address of a programme, for sharing.
String eventWebLink(EventEntity event, List<EventEntity> events) {
  final slug = eventSlugs(events.any((e) => e.id == event.id) ? events : [...events, event])[event.id]!;
  return 'https://arjunguruji.vercel.app/events/$slug';
}

/// The website address of a series, for sharing.
String seriesWebLink(String name) =>
    'https://arjunguruji.vercel.app/events/series/${Uri.encodeComponent(seriesSlug(name))}';

String _decode(String s) {
  try {
    return Uri.decodeComponent(s);
  } catch (_) {
    return s;
  }
}
