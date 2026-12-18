import 'dart:async';

import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/core/i18n/format.dart' as i18n;
import 'package:arjun_guruji/core/i18n/language_scope.dart';
import 'package:arjun_guruji/core/i18n/tr.dart';
import 'package:arjun_guruji/core/panchang/cities.dart';
import 'package:arjun_guruji/core/panchang/dates.dart' as pd;
import 'package:arjun_guruji/core/panchang/kannada.dart';
import 'package:arjun_guruji/core/panchang/panchang_engine.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/domain/repository/events_repository.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_format.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_schedule.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/event_details_page.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/events_page.dart';
import 'package:arjun_guruji/features/Panchang/data/panchang_loader.dart';
import 'package:arjun_guruji/features/Panchang/presentation/pages/panchang_page.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_state.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

const Color _tile = Color(0xFFFFD146);
const Color _white80 = Color(0xCCFFFFFF);
const Color _white85 = Color(0xD9FFFFFF);
const Color _line = Color(0x33FFFFFF);

/// Loads the programmes, or throws / returns null when that fails.
typedef TodayEventsLoader = Future<List<EventEntity>?> Function();

Future<List<EventEntity>?> _defaultEvents() async {
  final result = await sl<EventsRepository>().getAllEvents();
  return result.fold((_) => null, (events) => events);
}

/// Home's "Today" card (the website's `TodayCard.jsx`): today's date, then the
/// Panchanga in Kannada on the left and the programme running now, today or
/// next on the right. Each side loads on its own and has its own Try again.
class TodayCard extends StatefulWidget {
  /// Replaceable in tests.
  final DateTime Function()? now;
  final TodayEventsLoader? loadEvents;
  final PanchangLoader? loadPanchang;

  /// Used when there is no Settings bloc above (tests).
  final String? city;

  const TodayCard({super.key, this.now, this.loadEvents, this.loadPanchang, this.city});

  @override
  State<TodayCard> createState() => _TodayCardState();
}

class _TodayCardState extends State<TodayCard> {
  late DateTime _now;
  Timer? _ticker;
  Future<List<EventEntity>?>? _events;
  String? _panchangKey;
  Future<PanchangDay?>? _panchang;

  @override
  void initState() {
    super.initState();
    _now = (widget.now ?? DateTime.now)();
    _events = _fetchEvents();
    // Keep "happening now" and "today" right while Home stays open.
    _ticker = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _now = (widget.now ?? DateTime.now)());
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<List<EventEntity>?> _fetchEvents() async {
    try {
      return await (widget.loadEvents ?? _defaultEvents)();
    } catch (_) {
      return null;
    }
  }

  Future<PanchangDay?> _panchangFor(String dateKey, String city) {
    final key = '$dateKey|$city';
    if (_panchangKey != key) {
      _panchangKey = key;
      _panchang = Future<PanchangDay?>(() => (widget.loadPanchang ?? loadPanchang)(dateKey, city, detailed: false));
    }
    return _panchang!;
  }

  @override
  Widget build(BuildContext context) {
    SettingsBloc? bloc;
    try {
      bloc = context.read<SettingsBloc>();
    } catch (_) {}
    if (bloc == null) return _buildCard(context, cityOrDefault(widget.city));
    return BlocBuilder<SettingsBloc, SettingsState>(
      bloc: bloc,
      buildWhen: (a, b) => a.settings.panchangCity != b.settings.panchangCity,
      builder: (context, state) => _buildCard(context, cityOrDefault(state.settings.panchangCity)),
    );
  }

  Widget _buildCard(BuildContext context, String city) {
    final nowMs = _now.millisecondsSinceEpoch;
    final dateKey = pd.dateKeyOf(nowMs);
    final ist = DateTime.fromMillisecondsSinceEpoch(nowMs + istMs, isUtc: true);
    final tr = context.tr;
    final dateLine = tr('today.dateIst', {
      'date': '${i18n.weekdayName(tr, ist.weekday % 7)}, ${ist.day} ${i18n.monthName(tr, ist.month - 1)}',
    });
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _line),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              container: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.calendar_today, color: _tile, size: 22)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(header: true, child: Text(tr('today.title'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
                        Text(dateLine, style: const TextStyle(fontSize: 16, color: _white80)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: _line),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _panchangColumn(context, dateKey, city, nowMs)),
                  Container(width: 1, margin: const EdgeInsets.symmetric(horizontal: 10), color: _line),
                  Expanded(child: _programmeColumn(context)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- left: Panchanga ----

  Widget _panchangColumn(BuildContext context, String dateKey, String city, int nowMs) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FutureBuilder<PanchangDay?>(
          future: _panchangFor(dateKey, city),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return _Skeleton(label: context.tr('today.loadingPanchang'));
            }
            final day = snapshot.data;
            if (snapshot.hasError || day == null) {
              return _Failure(
                message: context.tr('today.panchangError'),
                onRetry: () => setState(() => _panchangKey = null),
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(city, style: const TextStyle(fontSize: 16, color: _white80)),
                const SizedBox(height: 2),
                _Almanac(day: day, nowMs: nowMs),
              ],
            );
          },
        ),
        const Spacer(),
        _MoreLink(
          label: context.tr('nav.panchang'),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PanchangPage())),
        ),
      ],
    );
  }

  // ---- right: programme ----

  Widget _programmeColumn(BuildContext context) {
    return FutureBuilder<List<EventEntity>?>(
      future: _events,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _Skeleton(label: context.tr('today.loadingProgramme'));
        }
        final events = snapshot.data;
        if (events == null) {
          return _Failure(
            message: context.tr('today.programmeError'),
            onRetry: () => setState(() => _events = _fetchEvents()),
          );
        }
        final live = happeningNow(events, _now);
        final programme = live.isNotEmpty ? live.first : nextProgramme(events, _now);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (programme == null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(context.tr('today.none'), style: const TextStyle(fontSize: 16, color: _white85)),
              )
            else
              _ProgrammeTile(
                programme: programme,
                now: _now,
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => EventDetailsPage(event: programme.event, events: events, now: _now),
                )),
              ),
            if (live.length > 1) ...[
              const Spacer(),
              _MoreLink(
                label: context.tr('today.moreLive', {'n': live.length - 1}),
                arrow: false,
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EventsPage())),
              ),
            ],
          ],
        );
      },
    );
  }
}

/// "ಸಂವತ್ಸರ, ಆಯನ, ಋತು, ಮಾಸ, ಪಕ್ಷ, ತಿಥಿ (ಅಂತ್ಯ ವರೆಗೆ), ವಾರ": the traditional
/// sankalpa order, at sunrise.
class _Almanac extends StatelessWidget {
  final PanchangDay day;
  final int nowMs;
  const _Almanac({required this.day, required this.nowMs});

  String _n(String name, [String? kind]) => translateName(name, kind: kind);

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final end = day.tithiEnd;
    final ends = end == null
        ? ''
        : istDay(end) > istDay(nowMs)
            ? 'ನಾಳೆ ${formatTime(end, tr)} ವರೆಗೆ'
            : '${formatTime(end, tr)} ವರೆಗೆ';
    final plain = [
      _n(day.samvatsara, 'samvatsara'),
      _n(day.ayana),
      _n(day.ritu),
      '${day.isAdhika ? 'ಅಧಿಕ ' : ''}${_n(day.lunarMonth, 'masa')}',
      _n(day.paksha),
    ].join(', ');
    return Semantics(
      label: tr('today.panchangaLabel'),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(fontFamily: 'notosanskannada', fontSize: 16, height: 1.5, color: Colors.white),
          children: [
            TextSpan(text: '$plain, '),
            TextSpan(text: _n(day.tithiName, 'tithi'), style: const TextStyle(fontWeight: FontWeight.w600, color: _tile)),
            if (ends.isNotEmpty) TextSpan(text: ' ($ends)', style: const TextStyle(color: _white85)),
            TextSpan(text: ', ${kannadaWeekdays[day.weekday]}'),
          ],
        ),
      ),
    );
  }
}

class _ProgrammeTile extends StatelessWidget {
  final Programme programme;
  final DateTime now;
  final VoidCallback onTap;
  const _ProgrammeTile({required this.programme, required this.now, required this.onTap});

  static String _short(int ms, Tr tr) => shortDate(ms, tr).replaceFirst(',', '');

  /// Short enough for half the card: "Until 1:00 PM", "Today · 6:00 PM",
  /// "Thu 15 Oct · Weekly", "Sat 17 Oct – Sun 18 Oct".
  static String when(Programme p, DateTime nowTime, [Tr tr = Tr.en]) {
    final e = p.event;
    final now = nowTime.millisecondsSinceEpoch;
    if (p.live) {
      if (p.dateOnly) {
        return istDay(e.endMs) > istDay(now) ? tr('today.until', {'when': _short(e.endMs, tr)}) : tr('today.allDayToday');
      }
      return tr('today.until', {'when': istDay(e.endMs) > istDay(now) ? _short(e.endMs, tr) : formatTime(e.endMs, tr)});
    }
    final day = p.today ? tr('common.today') : _short(p.occurrence, tr);
    final multiDay = !p.recurring && istDay(e.startMs) != istDay(e.endMs);
    if (multiDay) return '$day – ${_short(e.endMs, tr)}';
    if (p.recurring) return tr('today.weekly', {'day': day});
    return p.dateOnly ? day : '$day · ${formatTime(e.startMs, tr)}';
  }

  @override
  Widget build(BuildContext context) {
    final tr = context.tr;
    final label = programme.live ? tr('today.happeningNow') : (programme.today ? tr('today.todaysProgramme') : tr('today.nextProgramme'));
    return Semantics(
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (programme.live)
                Row(children: [
                  const _PulseDot(),
                  const SizedBox(width: 8),
                  Flexible(child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _tile))),
                ])
              else
                Text(label, style: const TextStyle(fontSize: 16, color: _tile)),
              const SizedBox(height: 4),
              Text(
                programme.event.name,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontFamily: 'notosanskannada', fontSize: 17, fontWeight: FontWeight.w600, height: 1.3),
              ),
              const SizedBox(height: 4),
              Text(when(programme, now, tr), style: const TextStyle(fontSize: 16, color: _white85)),
              const SizedBox(height: 4),
              _MoreLink(label: tr('today.details'), onTap: null),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoreLink extends StatelessWidget {
  final String label;
  final bool arrow;
  final VoidCallback? onTap;
  const _MoreLink({required this.label, required this.onTap, this.arrow = true});

  @override
  Widget build(BuildContext context) {
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(label, style: const TextStyle(fontSize: 16, decoration: TextDecoration.underline, decorationColor: Colors.white54, color: Colors.white)),
            ),
            if (arrow) ...[const SizedBox(width: 4), const Icon(Icons.arrow_forward, size: 18, color: Colors.white)],
          ],
        ),
      ),
    );
    if (onTap == null) return content; // part of a larger tap target
    return Semantics(link: true, button: true, child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(8), child: content));
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot();

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A steady dot when the phone asks for less motion.
    if (Motion.reduced(context)) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: FadeTransition(
        opacity: Tween<double>(begin: 0.35, end: 1).animate(_controller),
        child: Container(width: 11, height: 11, decoration: const BoxDecoration(color: _tile, shape: BoxShape.circle)),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  final String label;
  const _Skeleton({required this.label});

  @override
  Widget build(BuildContext context) {
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
        );
    return Semantics(
      label: label,
      liveRegion: true,
      child: ExcludeSemantics(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [bar(96, 18), bar(double.infinity, 28)])),
    );
  }
}

class _Failure extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _Failure({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(message, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 20),
            label: Text(context.tr('common.tryAgain'), style: const TextStyle(fontSize: 16)),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white54),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
          ),
        ],
      ),
    );
  }
}
