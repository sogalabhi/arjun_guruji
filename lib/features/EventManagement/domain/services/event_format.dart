// Short date and time wording shared by the Events screens (pure Dart).
// Ported from the website's `eventFormat.js` and `dates.js`. Everything is
// shown in IST, whatever the phone's time zone is. Each wording function takes
// an optional [Tr] (the app language); without one the text is English.
import 'package:arjun_guruji/core/i18n/format.dart' as i18n;
import 'package:arjun_guruji/core/i18n/tr.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_schedule.dart';

/// The IST wall-clock fields of an instant, as a UTC DateTime.
DateTime _ist(int ms) =>
    DateTime.fromMillisecondsSinceEpoch(ms + istMs, isUtc: true);

DateTime _ofDay(int day) =>
    DateTime.fromMillisecondsSinceEpoch(day * dayMs, isUtc: true);

String weekdayShort(int ms, [Tr tr = Tr.en]) =>
    i18n.weekdayName(tr, _ist(ms).weekday % 7, short: true);
String monthShort(int ms, [Tr tr = Tr.en]) =>
    i18n.monthName(tr, _ist(ms).month - 1, short: true);
String dayNumber(int ms) => '${_ist(ms).day}';
int yearOf(int ms) => _ist(ms).year;

/// "17 Dec"
String dayMonth(int ms, [Tr tr = Tr.en]) => '${dayNumber(ms)} ${monthShort(ms, tr)}';

/// "Thu, 17 Dec"
String shortDate(int ms, [Tr tr = Tr.en]) =>
    '${weekdayShort(ms, tr)}, ${dayMonth(ms, tr)}';

/// "17 Dec 2026"
String formatDateShort(int ms, [Tr tr = Tr.en]) => '${dayMonth(ms, tr)} ${yearOf(ms)}';

/// "Thursday, 17 December 2026"
String formatDateLong(int ms, [Tr tr = Tr.en]) {
  final d = _ist(ms);
  return '${i18n.weekdayName(tr, d.weekday % 7)}, ${d.day} ${i18n.monthName(tr, d.month - 1)} ${d.year}';
}

/// "Thursday, 17 December 2026" for IST day [day].
String formatDayLong(int day, [Tr tr = Tr.en]) => formatDateLong(istDayStart(day), tr);

/// "October 2026" for the month containing IST day [day].
String monthTitle(int day, [Tr tr = Tr.en]) {
  final d = _ofDay(day);
  return '${i18n.monthName(tr, d.month - 1)} ${d.year}';
}

/// Dayname with a capital for "thursday" ("" if not a weekday).
String weekdayName(String? day, [Tr tr = Tr.en]) {
  final index = weekdayKeys.indexOf((day ?? '').trim().toLowerCase());
  return index < 0 ? '' : i18n.weekdayName(tr, index);
}

/// "6:00 PM" / "ಸಂಜೆ 6:00"
String formatTime(int ms, [Tr tr = Tr.en]) => i18n.formatClock(tr, ms + istMs);

/// "11–20 Oct" or "28 Sep – 2 Oct" (just "11 Oct" for one day).
String formatRange(int startMs, int endMs, [Tr tr = Tr.en]) {
  if (istDay(startMs) == istDay(endMs)) return dayMonth(startMs, tr);
  if (monthShort(startMs, tr) == monthShort(endMs, tr)) {
    return '${dayNumber(startMs)}–${dayMonth(endMs, tr)}';
  }
  return '${dayMonth(startMs, tr)} – ${dayMonth(endMs, tr)}';
}

/// When, in a few words: "6:00 PM – 8:30 PM", "11 Oct – 20 Oct" for several
/// days, or "" for a single all-day date.
String whenText(EventEntity event, [Tr tr = Tr.en]) {
  if (istDay(event.startMs) != istDay(event.endMs)) {
    return '${dayMonth(event.startMs, tr)} – ${dayMonth(event.endMs, tr)}';
  }
  if (event.isDateOnly) return '';
  return event.endMs > event.startMs
      ? '${formatTime(event.startMs, tr)} – ${formatTime(event.endMs, tr)}'
      : formatTime(event.startMs, tr);
}

/// "3 photos" / "ಫೋಟೋ 3": [key] is a table key such as "events.photoCount".
String plural(int n, String word) => '$n $word${n == 1 ? '' : 's'}';

/// The description as plain text. Descriptions may hold a little HTML (the
/// website allows paragraphs, line breaks, lists, bold and links); the app
/// shows them as text with the same line breaks.
String plainDescription(String html) {
  var text = html
      .replaceAll(RegExp(r'<\s*br\s*/?\s*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<\s*/\s*(p|div|ul|ol)\s*>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'<\s*li[^>]*>', caseSensitive: false), '• ')
      .replaceAll(RegExp(r'<\s*/\s*li\s*>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '');
  text = text
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&');
  return text.replaceAll(RegExp(r'\n{3,}'), '\n\n').trim();
}
