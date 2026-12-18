/// Date helpers of the website's `dates.js` (all calendar days are IST).
library;

const int msPerDay = 86400000;
const int istMs = 19800000;
const String minDateKey = '1900-01-01';
const String maxDateKey = '2100-12-31';

String _two(int v) => v.toString().padLeft(2, '0');

/// "2026-10-10" for the IST calendar day containing [ms].
String dateKeyOf(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms + istMs, isUtc: true);
  return '${d.year.toString().padLeft(4, '0')}-${_two(d.month)}-${_two(d.day)}';
}

String dateKeyFromParts(int year, int month, int day) => '${year.toString().padLeft(4, '0')}-${_two(month)}-${_two(day)}';

/// UTC milliseconds of 00:00 IST on [key], or null if it is not a real date.
int? dateMillis(String key) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(key)) return null;
  final y = int.parse(key.substring(0, 4)), m = int.parse(key.substring(5, 7)), d = int.parse(key.substring(8, 10));
  final utc = DateTime.utc(y, m, d);
  if (utc.year != y || utc.month != m || utc.day != d) return null;
  return utc.millisecondsSinceEpoch - istMs;
}

/// A real date between 1900-01-01 and 2100-12-31.
bool validDate(String key) => dateMillis(key) != null && key.compareTo(minDateKey) >= 0 && key.compareTo(maxDateKey) <= 0;

String addDays(String key, int days) => dateKeyOf(dateMillis(key)! + days * msPerDay);

/// "6:29 AM" for [ms] in IST, or "—".
String formatTime(num? ms) {
  if (ms == null || !ms.isFinite) return '—';
  final d = DateTime.fromMillisecondsSinceEpoch(ms.floor() + istMs, isUtc: true);
  return '${d.hour % 12 == 0 ? 12 : d.hour % 12}:${_two(d.minute)} ${d.hour >= 12 ? 'PM' : 'AM'}';
}

String formatPeriod(num? start, num? end) => '${formatTime(start)} – ${formatTime(end)}';
