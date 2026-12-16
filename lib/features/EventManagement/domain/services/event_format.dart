// Short date and time wording shared by the Events screens (pure Dart).
// Ported from the website's `eventFormat.js` and `dates.js`. Everything is
// shown in IST, whatever the phone's time zone is.
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_schedule.dart';

const _weekdaysShort = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const _weekdaysLong = [
  'Sunday',
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
];
const _monthsShort = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _monthsLong = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// The IST wall-clock fields of an instant, as a UTC DateTime.
DateTime _ist(int ms) =>
    DateTime.fromMillisecondsSinceEpoch(ms + istMs, isUtc: true);

DateTime _ofDay(int day) =>
    DateTime.fromMillisecondsSinceEpoch(day * dayMs, isUtc: true);

String weekdayShort(int ms) => _weekdaysShort[_ist(ms).weekday % 7];
String monthShort(int ms) => _monthsShort[_ist(ms).month - 1];
String dayNumber(int ms) => '${_ist(ms).day}';
int yearOf(int ms) => _ist(ms).year;

/// "17 Dec"
String dayMonth(int ms) => '${dayNumber(ms)} ${monthShort(ms)}';

/// "Thu, 17 Dec"
String shortDate(int ms) => '${weekdayShort(ms)}, ${dayMonth(ms)}';

/// "17 Dec 2026"
String formatDateShort(int ms) => '${dayMonth(ms)} ${yearOf(ms)}';

/// "Thursday, 17 December 2026"
String formatDateLong(int ms) {
  final d = _ist(ms);
  return '${_weekdaysLong[d.weekday % 7]}, ${d.day} ${_monthsLong[d.month - 1]} ${d.year}';
}

/// "Thursday, 17 December 2026" for IST day [day].
String formatDayLong(int day) => formatDateLong(istDayStart(day));

/// "October 2026" for the month containing IST day [day].
String monthTitle(int day) {
  final d = _ofDay(day);
  return '${_monthsLong[d.month - 1]} ${d.year}';
}

/// Dayname with a capital for "thursday" ("" if not a weekday).
String weekdayName(String? day) {
  final index = weekdayKeys.indexOf((day ?? '').trim().toLowerCase());
  return index < 0 ? '' : _weekdaysLong[index];
}

/// "6:00 PM"
String formatTime(int ms) {
  final d = _ist(ms);
  final h = d.hour;
  final minutes = d.minute.toString().padLeft(2, '0');
  return '${h % 12 == 0 ? 12 : h % 12}:$minutes ${h >= 12 ? 'PM' : 'AM'}';
}

/// "11–20 Oct" or "28 Sep – 2 Oct" (just "11 Oct" for one day).
String formatRange(int startMs, int endMs) {
  if (istDay(startMs) == istDay(endMs)) return dayMonth(startMs);
  if (monthShort(startMs) == monthShort(endMs)) {
    return '${dayNumber(startMs)}–${dayMonth(endMs)}';
  }
  return '${dayMonth(startMs)} – ${dayMonth(endMs)}';
}

/// When, in a few words: "6:00 PM – 8:30 PM", "11 Oct – 20 Oct" for several
/// days, or "" for a single all-day date.
String whenText(EventEntity event) {
  if (istDay(event.startMs) != istDay(event.endMs)) {
    return '${dayMonth(event.startMs)} – ${dayMonth(event.endMs)}';
  }
  if (event.isDateOnly) return '';
  return event.endMs > event.startMs
      ? '${formatTime(event.startMs)} – ${formatTime(event.endMs)}'
      : formatTime(event.startMs);
}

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
