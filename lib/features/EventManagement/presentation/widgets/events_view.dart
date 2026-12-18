import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_format.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_schedule.dart';
import 'package:arjun_guruji/features/Panchang/presentation/pages/panchang_page.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/widgets/event_widgets.dart';
import 'package:flutter/material.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';
import 'package:arjun_guruji/core/i18n/format.dart' as i18n;

enum EventsViewMode { list, calendar }

/// The Events screen body: a List | Calendar switch over one loaded list of
/// programmes. Takes the events and the current time, so it needs no
/// Firebase or GetIt.
class EventsView extends StatefulWidget {
  final List<EventEntity> events;
  final DateTime now;

  /// When set, the view can be pulled down to refresh.
  final Future<void> Function()? onRefresh;

  const EventsView({
    super.key,
    required this.events,
    required this.now,
    this.onRefresh,
  });

  @override
  State<EventsView> createState() => _EventsViewState();
}

class _EventsViewState extends State<EventsView> {
  EventsViewMode _mode = EventsViewMode.list;
  int? _selectedDay;
  bool _showAllPast = false;

  int get _today => istDay(widget.now.millisecondsSinceEpoch);

  @override
  Widget build(BuildContext context) {
    final events = cleanEvents(widget.events);
    final nav = EventNav(events: events, now: widget.now);
    final body = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _ModeSwitch(
          mode: _mode,
          onChanged: (mode) => setState(() => _mode = mode),
        ),
        const SizedBox(height: 12),
        if (_mode == EventsViewMode.calendar)
          _CalendarSection(
            events: events,
            now: widget.now,
            nav: nav,
            selectedDay: _selectedDay ?? _today,
            onSelect: (day) => setState(() => _selectedDay = day),
          )
        else
          _AgendaSection(
            events: events,
            now: widget.now,
            nav: nav,
            showAllPast: _showAllPast,
            onTogglePast: () => setState(() => _showAllPast = !_showAllPast),
          ),
      ],
    );
    final refresh = widget.onRefresh;
    return EventsColumn(
      child: refresh == null
          ? body
          : RefreshIndicator(onRefresh: refresh, child: body),
    );
  }
}

/// "List | Calendar" segmented switch.
class _ModeSwitch extends StatelessWidget {
  final EventsViewMode mode;
  final ValueChanged<EventsViewMode> onChanged;
  const _ModeSwitch({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget segment(EventsViewMode value, String label, IconData icon) {
      final selected = mode == value;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: label,
          onTap: () => onChanged(value),
          excludeSemantics: true,
          child: Material(
            color: selected ? eventTile : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => onChanged(value),
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon,
                          size: 22, color: selected ? eventNavy : Colors.white),
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: selected ? eventNavy : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0x1AFFFFFF),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          segment(EventsViewMode.list, context.tr('events.list'), Icons.view_list),
          segment(EventsViewMode.calendar, context.tr('events.calendar'), Icons.calendar_month),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// List
// ---------------------------------------------------------------------------

const int _pastShown = 5;

class _AgendaSection extends StatelessWidget {
  final List<EventEntity> events;
  final DateTime now;
  final EventNav nav;
  final bool showAllPast;
  final VoidCallback onTogglePast;

  const _AgendaSection({
    required this.events,
    required this.now,
    required this.nav,
    required this.showAllPast,
    required this.onTogglePast,
  });

  Widget _item(AgendaItem item, {bool past = false}) => switch (item) {
        EventItem() => EventRow(
            key: ValueKey('event-${item.event.id}'),
            event: item.event,
            nav: nav,
            mode: past ? EventRowMode.past : EventRowMode.date,
          ),
        SeriesItem() => SeriesRow(
            key: ValueKey('series-${item.series.name}'),
            series: item.series,
            now: now,
            nav: nav,
            past: past,
          ),
      };

  @override
  Widget build(BuildContext context) {
    final plan = agenda(events, now);
    final nowMs = now.millisecondsSinceEpoch;
    var budget = showAllPast ? 1 << 30 : _pastShown;
    final pastShown = <PastYear>[];
    for (final year in plan.past) {
      final take = budget.clamp(0, year.items.length);
      if (take > 0) {
        pastShown.add(PastYear(year.year, year.items.take(take).toList()));
      }
      budget -= take;
    }
    final currentYear = yearOf(nowMs);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (plan.today.isNotEmpty) ...[
          EventSectionTitle(context.tr('events.todayHeading', {'date': shortDate(nowMs, context.tr)}),
              padding: const EdgeInsets.only(top: 8, bottom: 4)),
          EventRowList(children: [
            for (final item in plan.today)
              EventRow(
                key: ValueKey('today-${item.event.id}'),
                event: item.event,
                nav: nav,
                mode: EventRowMode.time,
                weekly: item.weekly,
                live: item.live,
              ),
          ]),
        ],
        EventSectionTitle(context.tr('events.comingUp'),
            padding:
                EdgeInsets.only(top: plan.today.isEmpty ? 8 : 28, bottom: 4)),
        if (plan.upcoming.isNotEmpty)
          EventRowList(
              children: [for (final item in plan.upcoming) _item(item)])
        else
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              '${context.tr('events.noSpecial')}'
              '${plan.weekly.isNotEmpty ? ' ${context.tr('events.weeklyContinue')}' : ''}',
              style: const TextStyle(
                  color: Colors.white, fontSize: 17, height: 1.4),
            ),
          ),
        if (plan.weekly.isNotEmpty) ...[
          EventSectionTitle(context.tr('events.everyWeek')),
          EventRowList(children: [
            for (final group in plan.weekly)
              for (final event in group.events)
                WeeklyRow(
                  key: ValueKey('weekly-${event.id}'),
                  event: event,
                  next: group.next,
                  now: now,
                  nav: nav,
                ),
          ]),
        ],
        if (plan.pastCount > 0) ...[
          EventSectionTitle(context.tr('events.past')),
          for (final year in pastShown) ...[
            if (plan.past.length > 1 || year.year != currentYear)
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 2),
                child: Text(
                  '${year.year}',
                  style: const TextStyle(
                    color: Color(0xB3FFFFFF),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            EventRowList(children: [
              for (final item in year.items) _item(item, past: true),
            ]),
          ],
          if (plan.pastCount > _pastShown)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: OutlinedButton.icon(
                onPressed: onTogglePast,
                style: eventSecondaryButtonStyle,
                icon: Icon(showAllPast ? Icons.expand_less : Icons.expand_more),
                label: Text(showAllPast
                    ? context.tr('events.showFewer')
                    : context.tr('events.showOlder', {'n': plan.pastCount - _pastShown})),
              ),
            ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Calendar
// ---------------------------------------------------------------------------

class _CalendarSection extends StatelessWidget {
  final List<EventEntity> events;
  final DateTime now;
  final EventNav nav;
  final int selectedDay;
  final ValueChanged<int> onSelect;

  const _CalendarSection({
    required this.events,
    required this.now,
    required this.nav,
    required this.selectedDay,
    required this.onSelect,
  });

  // The calendar runs from 1900 to 2100, like the website.
  static final int _minDay = dayFromYmd(1900, 1, 1);
  static final int _maxDay = dayFromYmd(2100, 12, 31);

  bool _sameMonth(int a, int b) =>
      keyFromDay(a).substring(0, 7) == keyFromDay(b).substring(0, 7);

  @override
  Widget build(BuildContext context) {
    final today = istDay(now.millisecondsSinceEpoch);
    final cells = monthCells(selectedDay);
    final dayEvents = eventsOnDay(events, selectedDay);
    final thisMonth = _sameMonth(selectedDay, today);
    final prev = shiftMonth(selectedDay, -1);
    final next = shiftMonth(selectedDay, 1);
    final tr = context.tr;
    final selectedLong = formatDayLong(selectedDay, tr);

    Widget navButton(String label, IconData icon, int target, bool enabled) =>
        SizedBox(
          width: 56,
          height: 52,
          child: IconButton(
            tooltip: label,
            iconSize: 32,
            color: Colors.white,
            disabledColor: const Color(0x4DFFFFFF),
            onPressed: enabled ? () => onSelect(target) : null,
            icon: Icon(icon),
          ),
        );

    final rows = <Widget>[];
    for (var i = 0; i < cells.length; i += 7) {
      rows.add(Row(
        children: [
          for (final day in cells.sublist(i, i + 7))
            Expanded(
              child: day == null
                  ? const SizedBox(height: 56)
                  : _DayCell(
                      day: day,
                      count: eventsOnDay(events, day).length,
                      selected: day == selectedDay,
                      isToday: day == today,
                      onTap: () => onSelect(day),
                    ),
            ),
        ],
      ));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            navButton(tr('events.prevMonth'), Icons.chevron_left, prev,
                prev >= _minDay),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  monthTitle(selectedDay, tr),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            navButton(tr('events.nextMonth'), Icons.chevron_right, next,
                next <= _maxDay),
          ],
        ),
        const SizedBox(height: 4),
        ExcludeSemantics(
          child: Row(
            children: [
              for (var wd = 0; wd < 7; wd++)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      i18n.weekdayName(tr, wd, short: true),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Color(0xB3FFFFFF), fontSize: 15),
                    ),
                  ),
                ),
            ],
          ),
        ),
        ...rows,
        if (!thisMonth)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => onSelect(today),
                style: eventSecondaryButtonStyle,
                icon: const Icon(Icons.today),
                label: Text(tr('events.backToToday')),
              ),
            ),
          ),
        EventSectionTitle(selectedLong,
            padding: const EdgeInsets.only(top: 24, bottom: 4)),
        if (dayEvents.isNotEmpty)
          EventRowList(children: [
            for (final event in dayEvents)
              EventRow(
                key: ValueKey('day-${event.id}'),
                event: event,
                nav: nav,
                mode: EventRowMode.time,
                weekly: event.type == 'recurring',
              ),
          ])
        else
          _EmptyDay(
            events: events,
            day: selectedDay,
            onPick: onSelect,
          ),
        _PanchangLink(day: selectedDay),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  final int day;
  final int count;
  final bool selected;
  final bool isToday;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.count,
    required this.selected,
    required this.isToday,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final date = formatDayLong(day, tr);
    final label = (count == 0
            ? tr('events.dayNone', {'date': date})
            : tr.plural('events.dayCount', count, {'date': date})) +
        (isToday ? tr('events.dayToday') : '');
    final textColor = selected ? eventNavy : Colors.white;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Center(
        child: SizedBox(
          width: 52,
          height: 56,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onTap,
              child: Container(
                margin: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? eventTile : Colors.transparent,
                  border: isToday && !selected
                      ? Border.all(color: eventTile, width: 2)
                      : null,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${DateTime.fromMillisecondsSinceEpoch(day * dayMs, isUtc: true).day}',
                        style: TextStyle(
                          color: textColor,
                          fontSize: 18,
                          fontWeight: selected || isToday
                              ? FontWeight.w700
                              : FontWeight.w500,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        key: count > 0 ? ValueKey('dot-$day') : null,
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: count == 0
                              ? Colors.transparent
                              : selected
                                  ? eventNavy
                                  : eventTile,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  final List<EventEntity> events;
  final int day;
  final ValueChanged<int> onPick;
  const _EmptyDay(
      {required this.events, required this.day, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final next = nextProgrammeDay(events, day);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('events.dayEmpty'),
            style: const TextStyle(color: Colors.white, fontSize: 17),
          ),
          if (next != null)
            _UnderlinedLink(
              label: context.tr('events.nextProgrammeOn', {'date': formatDateShort(istDayStart(next), context.tr)}),
              onTap: () => onPick(next),
            ),
        ],
      ),
    );
  }
}

class _PanchangLink extends StatelessWidget {
  final int day;
  const _PanchangLink({required this.day});

  @override
  Widget build(BuildContext context) {
    final d = DateTime.fromMillisecondsSinceEpoch(day * dayMs, isUtc: true);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: _UnderlinedLink(
        label: context.tr('events.panchangForDay'),
        trailing: Icons.chevron_right,
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => PanchangPage(date: DateTime(d.year, d.month, d.day)),
        )),
      ),
    );
  }
}

class _UnderlinedLink extends StatelessWidget {
  final String label;
  final IconData? trailing;
  final VoidCallback onTap;
  const _UnderlinedLink(
      {required this.label, required this.onTap, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      button: true,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    decoration: TextDecoration.underline,
                    decorationColor: Color(0x80FFFFFF),
                  ),
                ),
              ),
              if (trailing != null)
                Icon(trailing, color: Colors.white, size: 24),
            ],
          ),
        ),
      ),
    );
  }
}
