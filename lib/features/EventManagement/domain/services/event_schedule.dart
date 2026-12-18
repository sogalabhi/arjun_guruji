// Pure Dart schedule logic for the Events screens (no Flutter imports).
//
// Ported from the website's `src/data/eventSchedule.js` and `src/data/dates.js`
// so the app and the site group programmes the same way. Every day boundary is
// an IST (UTC+5:30) day, whatever time zone the phone is set to.
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';

const int dayMs = 86400000;
const int istMs = 19800000;

const List<String> weekdayKeys = [
  'sunday',
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
];

int _floorDiv(int a, int b) => (a - (a % b)) ~/ b;

/// The IST calendar day (days since 1970-01-01) that [ms] falls on.
int istDay(int ms) => _floorDiv(ms + istMs, dayMs);

/// Instant of IST midnight at the start of IST day [day].
int istDayStart(int day) => day * dayMs - istMs;

/// 0 = Sunday ... 6 = Saturday, for IST day [day].
int weekdayOfDay(int day) => (day + 4) % 7; // 1970-01-01 was a Thursday.

bool _isMidnight(int ms) => ((ms + istMs) % dayMs) ~/ 60000 == 0;

// ---------------------------------------------------------------------------
// Event accessors
// ---------------------------------------------------------------------------

extension EventScheduleX on EventEntity {
  int get startMs => startDate.millisecondsSinceEpoch;
  int get endMs => endDate.millisecondsSinceEpoch;
  String get name => title.trim();
  String get type => eventType.trim().toLowerCase();
  String get statusKey => status.trim().toLowerCase();
  String get dayKey => (day ?? '').trim().toLowerCase();
  String get frequencyKey => (frequency ?? '').trim().toLowerCase();
  String get seriesName => series.trim();

  /// A weekly programme: its dates only bound the schedule.
  bool get isWeekly =>
      type == 'recurring' &&
      frequencyKey == 'weekly' &&
      weekdayKeys.contains(dayKey);

  bool get isCancelled => const ['cancelled', 'canceled'].contains(statusKey);

  /// Starts and ends at IST midnight: shown as "All day".
  bool get isDateOnly => _isMidnight(startMs) && _isMidnight(endMs);

  /// Photos (cover first, then gallery), without videos or duplicates.
  List<String> get photos => <String>{
        for (final url in [imageUrl, ...galleryLinks])
          if (publicUrl(url).isNotEmpty && !isVideoUrl(url)) publicUrl(url),
      }.toList();

  /// Video links from the gallery.
  List<String> get videos => <String>{
        for (final url in galleryLinks)
          if (publicUrl(url).isNotEmpty && isVideoUrl(url)) publicUrl(url),
      }.toList();
}

// ---------------------------------------------------------------------------
// URLs
// ---------------------------------------------------------------------------

/// [value] if it is an http(s) link, otherwise ''.
String publicUrl(String? value) {
  final uri = Uri.tryParse((value ?? '').trim());
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) return '';
  return (uri.scheme == 'http' || uri.scheme == 'https') ? uri.toString() : '';
}

final RegExp _videoPattern = RegExp(
  r'(?:youtube\.com|youtu\.be|vimeo\.com|\.(?:mp4|webm)(?:[?#]|$))',
  caseSensitive: false,
);

bool isVideoUrl(String url) => _videoPattern.hasMatch(url);

// ---------------------------------------------------------------------------
// Malformed records
// ---------------------------------------------------------------------------

final RegExp _firestoreId = RegExp(r'^[A-Za-z0-9]{20}$');

/// False for test or half-filled records that should stay hidden: no title,
/// a title that is just the 20-character Firestore id, or an end before the
/// start. (A missing start date never reaches the app: the data layer drops it.)
bool isValidEvent(EventEntity event) {
  final title = event.name;
  if (title.isEmpty) return false;
  if (title == event.id && _firestoreId.hasMatch(event.id)) return false;
  if (event.endMs < event.startMs) return false;
  return true;
}

List<EventEntity> cleanEvents(Iterable<EventEntity> events) =>
    events.where(isValidEvent).toList();

// ---------------------------------------------------------------------------
// Weekly programmes and days
// ---------------------------------------------------------------------------

/// The next date a weekly programme is held, on or after [from]'s IST day and
/// within its start and end dates. Null for other programmes or once ended.
/// Returned as the instant of IST midnight on that day.
DateTime? nextWeeklyOccurrence(EventEntity event, DateTime from) {
  final weekday = weekdayKeys.indexOf(event.dayKey);
  if (event.frequencyKey != 'weekly' || weekday < 0) return null;
  final fromDay = istDay(from.millisecondsSinceEpoch);
  final firstDay = fromDay > istDay(event.startMs) ? fromDay : istDay(event.startMs);
  final occurrenceDay = firstDay + (weekday - weekdayOfDay(firstDay) + 7) % 7;
  if (occurrenceDay > istDay(event.endMs)) return null;
  return DateTime.fromMillisecondsSinceEpoch(istDayStart(occurrenceDay), isUtc: true);
}

/// Programmes on IST day [day]: anything whose dates cover it, and weekly
/// programmes only on their weekday. Sorted by start.
List<EventEntity> eventsOnDay(Iterable<EventEntity> events, int day) {
  final result = events.where((event) {
    if (day < istDay(event.startMs) || day > istDay(event.endMs)) return false;
    if (event.type != 'recurring') return true;
    return event.frequencyKey == 'weekly' &&
        weekdayKeys[weekdayOfDay(day)] == event.dayKey;
  }).toList();
  return _stableSorted(result, (a, b) => a.startMs.compareTo(b.startMs));
}

/// Same as [eventsOnDay] for a "yyyy-mm-dd" key; empty for an invalid key.
List<EventEntity> eventsOnDate(Iterable<EventEntity> events, String key) {
  final day = dayFromKey(key);
  return day == null ? <EventEntity>[] : eventsOnDay(events, day);
}

/// "yyyy-mm-dd" of the IST day [ms] falls on.
String dateKey(int ms) => keyFromDay(istDay(ms));

String keyFromDay(int day) {
  final d = DateTime.fromMillisecondsSinceEpoch(day * dayMs, isUtc: true);
  return '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}

/// The IST day for "yyyy-mm-dd", or null if it is not a real date.
int? dayFromKey(String key) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(key);
  if (m == null) return null;
  final y = int.parse(m[1]!), mo = int.parse(m[2]!), d = int.parse(m[3]!);
  final date = DateTime.utc(y, mo, d);
  if (date.year != y || date.month != mo || date.day != d) return null;
  return date.millisecondsSinceEpoch ~/ dayMs;
}

/// IST day for a calendar date.
int dayFromYmd(int year, int month, int day) =>
    DateTime.utc(year, month, day).millisecondsSinceEpoch ~/ dayMs;

/// Moves [day] by [delta] months, keeping the day of month where possible
/// (31 Jan + 1 month = 28/29 Feb).
int shiftMonth(int day, int delta) {
  final d = DateTime.fromMillisecondsSinceEpoch(day * dayMs, isUtc: true);
  final target = DateTime.utc(d.year, d.month + delta, 1);
  final last = DateTime.utc(target.year, target.month + 1, 0).day;
  return dayFromYmd(target.year, target.month, d.day < last ? d.day : last);
}

/// The month grid for the month containing [day], Sunday first. Days outside
/// the month are null.
List<int?> monthCells(int day) {
  final d = DateTime.fromMillisecondsSinceEpoch(day * dayMs, isUtc: true);
  final first = DateTime.utc(d.year, d.month, 1);
  final days = DateTime.utc(d.year, d.month + 1, 0).day;
  final lead = first.weekday % 7; // Sunday = 0
  final count = ((lead + days) / 7).ceil() * 7;
  final firstDay = first.millisecondsSinceEpoch ~/ dayMs;
  return List<int?>.generate(count, (i) {
    final n = i - lead + 1;
    return n < 1 || n > days ? null : firstDay + n - 1;
  });
}

/// The first programme day after [day]: the next date a weekly programme is
/// held or a one-off programme starts. Null if there is none.
int? nextProgrammeDay(Iterable<EventEntity> events, int day) {
  final from = DateTime.fromMillisecondsSinceEpoch(istDayStart(day));
  int? next;
  for (final event in events) {
    int? at;
    if (event.type == 'recurring') {
      final occurrence = nextWeeklyOccurrence(event, from);
      at = occurrence == null
          ? null
          : istDay(occurrence.millisecondsSinceEpoch);
    } else {
      at = event.startMs >= istDayStart(day) ? istDay(event.startMs) : null;
    }
    if (at != null && at > day && (next == null || at < next)) next = at;
  }
  return next;
}

// ---------------------------------------------------------------------------
// Happening now / next programme (Home "Today" card)
// ---------------------------------------------------------------------------

/// A programme picked for the Home card: running now ([live]) or the next one.
class Programme {
  final EventEntity event;

  /// Running at this moment (or, for an all-day programme, today).
  final bool live;

  /// Dates only, no times: shown as "All day".
  final bool dateOnly;

  /// Falls on today.
  final bool today;

  /// A weekly programme; [occurrence] is its next date.
  final bool recurring;

  /// Instant used to order programmes: the next weekly date, or the start.
  final int occurrence;

  const Programme(
    this.event, {
    this.live = false,
    this.dateOnly = false,
    this.today = false,
    this.recurring = false,
    required this.occurrence,
  });
}

const List<String> _finishedStatuses = ['cancelled', 'canceled', 'completed', 'past'];

int _compareIds(String a, String b) => a.compareTo(b);

/// Programmes running at [nowTime], earliest start first. Weekly programmes
/// are never "running": only their dates bound them. Ported from the
/// website's `happeningNow` (`eventSchedule.js`).
List<Programme> happeningNow(Iterable<EventEntity> events, DateTime nowTime) {
  final now = nowTime.millisecondsSinceEpoch;
  final today = istDay(now);
  final running = cleanEvents(events).where((event) {
    if (event.type == 'recurring' || _finishedStatuses.contains(event.statusKey)) {
      return false;
    }
    return event.isDateOnly
        ? istDay(event.startMs) <= today && today <= istDay(event.endMs)
        : event.startMs <= now && now < event.endMs;
  }).toList()
    ..sort((a, b) => a.startMs != b.startMs ? a.startMs - b.startMs : _compareIds(a.id, b.id));
  return [
    for (final event in running)
      Programme(event, live: true, dateOnly: event.isDateOnly, occurrence: event.startMs),
  ];
}

/// Today's programme if there is one, else the next one; null when nothing
/// is coming up. Ported from the website's `nextProgramme`.
Programme? nextProgramme(Iterable<EventEntity> events, DateTime nowTime) {
  final now = nowTime.millisecondsSinceEpoch;
  final today = istDay(now);
  final candidates = <Programme>[];
  for (final event in cleanEvents(events)) {
    if (_finishedStatuses.contains(event.statusKey) || istDay(event.endMs) < today) {
      continue;
    }
    if (event.type == 'recurring') {
      final occurrence = nextWeeklyOccurrence(event, nowTime);
      if (occurrence == null) continue;
      final at = occurrence.millisecondsSinceEpoch;
      candidates.add(Programme(event, occurrence: at, today: istDay(at) == today, recurring: true));
    } else {
      final dateOnly = event.isDateOnly;
      if (!dateOnly && event.endMs < now) continue;
      candidates.add(Programme(event,
          occurrence: event.startMs, today: istDay(event.startMs) <= today, dateOnly: dateOnly));
    }
  }
  if (candidates.isEmpty) return null;
  candidates.sort((a, b) {
    if (a.today != b.today) return a.today ? -1 : 1;
    if (a.occurrence != b.occurrence) return a.occurrence - b.occurrence;
    return _compareIds(a.event.id, b.event.id);
  });
  return candidates.first;
}

// ---------------------------------------------------------------------------
// Venue
// ---------------------------------------------------------------------------

final RegExp _placeholder = RegExp(
  r'^(tbd|tba|to be (decided|announced)|-+|na|n/a)$',
  caseSensitive: false,
);

bool isPlaceholder(String value) => _placeholder.hasMatch(value.trim());

/// The venue's name without its postal address: "Sri Gurunivasa, No. 36, ..."
/// becomes "Sri Gurunivasa". Placeholders such as "TBD" and links count as no
/// venue; falls back to the place, then the city.
String venueName(EventEntity event) {
  String first(String value) {
    final name = (publicUrl(value).isNotEmpty ? '' : value).split(',').first.trim();
    return isPlaceholder(name) ? '' : name;
  }

  for (final value in [event.venue, event.place, event.city]) {
    final name = first(value);
    if (name.isNotEmpty) return name;
  }
  return '';
}

/// Venue, place and city without repeats or placeholders:
/// "Gurunivasa · Gurunivasa · Mysuru" becomes "Gurunivasa · Mysuru".
String venueLine(EventEntity event) {
  final parts = <String>[];
  for (final value in [
    publicUrl(event.venue).isNotEmpty ? '' : event.venue,
    event.place,
    event.city,
  ]) {
    final v = value.trim();
    if (v.isEmpty || isPlaceholder(v)) continue;
    if (parts.any((p) => p.toLowerCase().contains(v.toLowerCase()))) continue;
    parts.add(v);
  }
  return parts.join(' · ');
}

// ---------------------------------------------------------------------------
// Series
// ---------------------------------------------------------------------------

/// Programmes sharing one `series` name (a festival): listed as one entry.
class EventSeries {
  final String name;

  /// Members, by start.
  final List<EventEntity> events;
  final int startMs;
  final int endMs;
  final String imageUrl;
  final List<String> photos;

  const EventSeries({
    required this.name,
    required this.events,
    required this.startMs,
    required this.endMs,
    required this.imageUrl,
    required this.photos,
  });
}

/// Every series (one-off programmes only; weekly ones are never grouped).
List<EventSeries> seriesList(Iterable<EventEntity> events) {
  final byName = <String, List<EventEntity>>{};
  for (final event in events) {
    if (event.seriesName.isEmpty || event.type == 'recurring') continue;
    byName.putIfAbsent(event.seriesName, () => []).add(event);
  }
  return [
    for (final entry in byName.entries) _buildSeries(entry.key, entry.value),
  ];
}

EventSeries _buildSeries(String name, List<EventEntity> members) {
  final sorted = _stableSorted(members, (a, b) {
    final c = a.startMs.compareTo(b.startMs);
    return c != 0 ? c : a.id.compareTo(b.id);
  });
  final photos = <String>{for (final e in sorted) ...e.photos}.toList();
  final cover = sorted.map((e) => publicUrl(e.imageUrl)).firstWhere(
        (url) => url.isNotEmpty,
        orElse: () => photos.isNotEmpty ? photos.first : '',
      );
  return EventSeries(
    name: name,
    events: sorted,
    startMs: sorted.first.startMs,
    endMs: sorted.map((e) => e.endMs).reduce((a, b) => a > b ? a : b),
    imageUrl: cover,
    photos: photos,
  );
}

EventSeries? findSeries(Iterable<EventEntity> events, String name) {
  for (final series in seriesList(events)) {
    if (series.name == name.trim()) return series;
  }
  return null;
}

// ---------------------------------------------------------------------------
// Agenda
// ---------------------------------------------------------------------------

sealed class AgendaItem {
  const AgendaItem();
}

/// One programme. [weekly]: a weekly programme due today. [live]: running now
/// (a timed event between start and end, or a date-only event on any of its days).
class EventItem extends AgendaItem {
  final EventEntity event;
  final bool weekly;
  final bool live;
  const EventItem(this.event, {this.weekly = false, this.live = false});
}

class SeriesItem extends AgendaItem {
  final EventSeries series;
  const SeriesItem(this.series);
}

/// Weekly programmes held on one weekday; [next] is the next such day.
class WeeklyGroup {
  final String day;
  final DateTime next;
  final List<EventEntity> events;
  WeeklyGroup(this.day, this.next, this.events);
}

class PastYear {
  final int year;
  final List<AgendaItem> items;
  const PastYear(this.year, this.items);
}

class Agenda {
  /// Programmes on today's IST date (one-off, multi-day running, and weekly
  /// ones due today), weekly and all-day first, then by time.
  final List<EventItem> today;

  /// Later one-off programmes and series, soonest first. A series already
  /// under way stays here until it ends.
  final List<AgendaItem> upcoming;

  /// Active weekly programmes grouped by weekday, the next one first.
  final List<WeeklyGroup> weekly;

  /// Ended programmes and series, grouped by year, newest first. Ended weekly
  /// programmes are dropped, not shown as past.
  final List<PastYear> past;

  const Agenda({
    required this.today,
    required this.upcoming,
    required this.weekly,
    required this.past,
  });

  int get pastCount => past.fold(0, (n, year) => n + year.items.length);
}

int _itemStart(AgendaItem item) => switch (item) {
      EventItem() => item.event.startMs,
      SeriesItem() => item.series.startMs,
    };

int _itemEnd(AgendaItem item) => switch (item) {
      EventItem() => item.event.endMs,
      SeriesItem() => item.series.endMs,
    };

String _itemKey(AgendaItem item) => switch (item) {
      EventItem() => item.event.id,
      SeriesItem() => item.series.name,
    };

/// What's on, and when to go: today, upcoming, weekly and past.
/// Malformed records are ignored (see [isValidEvent]).
Agenda agenda(Iterable<EventEntity> allEvents, DateTime nowTime) {
  final events = cleanEvents(allEvents);
  final now = nowTime.millisecondsSinceEpoch;
  final today = istDay(now);
  final series = seriesList(events);

  final todayItems = <EventItem>[];
  final upcoming = <AgendaItem>[];
  final weekly = <WeeklyGroup>[];
  final past = <AgendaItem>[];

  for (final event in events) {
    if (event.isWeekly) {
      if (istDay(event.endMs) < today ||
          const ['completed', 'past'].contains(event.statusKey)) {
        continue;
      }
      final next = nextWeeklyOccurrence(event, nowTime);
      if (next == null) continue;
      if (istDay(next.millisecondsSinceEpoch) == today) {
        todayItems.add(EventItem(event, weekly: true));
      }
      final group = weekly.where((g) => g.day == event.dayKey).firstOrNull;
      if (group != null) {
        group.events.add(event);
      } else {
        weekly.add(WeeklyGroup(event.dayKey, next, [event]));
      }
      continue;
    }
    if (event.type == 'recurring') continue;
    final onToday =
        istDay(event.startMs) <= today && today <= istDay(event.endMs);
    if (onToday) {
      todayItems.add(EventItem(
        event,
        live: !event.isCancelled &&
            (event.isDateOnly || (event.startMs <= now && now < event.endMs)),
      ));
    }
    if (event.seriesName.isNotEmpty) continue;
    if (istDay(event.startMs) > today) {
      upcoming.add(EventItem(event));
    } else if (istDay(event.endMs) < today) {
      past.add(EventItem(event));
    }
  }
  for (final group in series) {
    if (istDay(group.endMs) < today) {
      past.add(SeriesItem(group));
    } else if (group.events.any((e) => istDay(e.startMs) > today)) {
      upcoming.add(SeriesItem(group));
    }
  }

  int timeOfDay(EventItem e) =>
      e.weekly || e.event.isDateOnly ? -1 : (e.event.startMs + istMs) % dayMs;
  final sortedToday = _stableSorted(todayItems, (a, b) {
    final c = timeOfDay(a).compareTo(timeOfDay(b));
    return c != 0 ? c : a.event.name.compareTo(b.event.name);
  });
  final sortedUpcoming = _stableSorted(upcoming, (a, b) {
    final c = _itemStart(a).compareTo(_itemStart(b));
    return c != 0 ? c : _itemKey(a).compareTo(_itemKey(b));
  });
  final sortedWeekly = _stableSorted(
      weekly, (a, b) => a.next.millisecondsSinceEpoch.compareTo(b.next.millisecondsSinceEpoch));
  final sortedPast =
      _stableSorted(past, (a, b) => _itemEnd(b).compareTo(_itemEnd(a)));

  final years = <int, List<AgendaItem>>{};
  for (final item in sortedPast) {
    final year = DateTime.fromMillisecondsSinceEpoch(_itemEnd(item) + istMs, isUtc: true).year;
    years.putIfAbsent(year, () => []).add(item);
  }
  return Agenda(
    today: sortedToday,
    upcoming: sortedUpcoming,
    weekly: sortedWeekly,
    past: [for (final e in years.entries) PastYear(e.key, e.value)],
  );
}

/// Dart's List.sort is not stable; the site's (JS) sort is. Ties keep their
/// input order here so both lists come out the same.
List<T> _stableSorted<T>(List<T> list, int Function(T a, T b) compare) {
  final indexed = [for (var i = 0; i < list.length; i++) (i, list[i])];
  indexed.sort((a, b) {
    final c = compare(a.$2, b.$2);
    return c != 0 ? c : a.$1.compareTo(b.$1);
  });
  return [for (final e in indexed) e.$2];
}
