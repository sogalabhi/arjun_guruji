// Dates and times in either language: Indian calendar names from the shared
// table, Western digits (as is usual in Karnataka). Pure Dart, like the
// website's src/i18n/format.js. Instants are given as "IST wall-clock" ms.
import 'tr.dart';

const _weekdays = ['sun', 'mon', 'tue', 'wed', 'thu', 'fri', 'sat'];
const _months = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];

/// [day]: 0 = Sunday .. 6 = Saturday.
String weekdayName(Tr tr, int day, {bool short = false}) =>
    tr('date.weekday.${short ? 'short' : 'long'}.${_weekdays[day]}');

/// [month]: 0 = January .. 11 = December.
String monthName(Tr tr, int month, {bool short = false}) =>
    tr('date.month.${short ? 'short' : 'long'}.${_months[month]}');

String _periodOf(int hour) => hour < 4
    ? 'dawn'
    : hour < 12
        ? 'morning'
        : hour < 16
            ? 'afternoon'
            : hour < 21
                ? 'evening'
                : 'night';

/// "6:00 PM" in English, "ಸಂಜೆ 6:00" in Kannada. [istMs] is the instant already
/// moved to IST (UTC milliseconds + 19800000).
String formatClock(Tr tr, num istMs) {
  if (!istMs.isFinite) return '—';
  final d = DateTime.fromMillisecondsSinceEpoch(istMs.floor(), isUtc: true);
  final h = '${d.hour % 12 == 0 ? 12 : d.hour % 12}';
  final m = d.minute.toString().padLeft(2, '0');
  return tr('time.clock', {'h': h, 'm': m, 'p': tr('time.period.${_periodOf(d.hour)}')});
}
