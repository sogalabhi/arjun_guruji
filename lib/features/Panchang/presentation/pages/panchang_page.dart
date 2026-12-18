import 'package:arjun_guruji/core/panchang/cities.dart';
import 'package:arjun_guruji/core/panchang/dates.dart';
import 'package:arjun_guruji/core/panchang/panchang_engine.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/EventManagement/domain/services/event_format.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/widgets/event_widgets.dart';
import 'package:arjun_guruji/features/Panchang/data/panchang_loader.dart';
import 'package:arjun_guruji/features/Panchang/presentation/widgets/city_picker_sheet.dart';
import 'package:arjun_guruji/features/Panchang/presentation/widgets/panchang_sections.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_event.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';
import 'package:arjun_guruji/core/i18n/tr.dart';

/// The full Panchang for one day (the website's `/panchang`): date controls,
/// the city, language and time format, and every field offline.
///
/// [date] is a calendar date (its year, month and day are what count); null
/// means today in India. [dateKey] ("YYYY-MM-DD") is the same thing for links.
class PanchangPage extends StatefulWidget {
  final DateTime? date;
  final String? dateKey;

  /// Replaceable in tests.
  final PanchangLoader? loader;

  /// Today, for tests.
  final DateTime Function()? now;

  const PanchangPage({super.key, this.date, this.dateKey, this.loader, this.now});

  @override
  State<PanchangPage> createState() => _PanchangPageState();
}

class _PanchangPageState extends State<PanchangPage> {
  late String _dateKey;
  // Starts in the app language (Settings / Home bar); the switch below changes
  // only this page, and a change of the app language is followed again.
  String _language = 'en';
  String? _siteLanguage;
  bool _extended = true;
  String? _futureKey;
  Future<PanchangDay?>? _future;

  String get _today => dateKeyOf((widget.now ?? DateTime.now)().millisecondsSinceEpoch);

  @override
  void initState() {
    super.initState();
    final fromKey = widget.dateKey;
    final d = widget.date;
    if (fromKey != null && validDate(fromKey)) {
      _dateKey = fromKey;
    } else if (d != null && validDate(dateKeyFromParts(d.year, d.month, d.day))) {
      _dateKey = dateKeyFromParts(d.year, d.month, d.day);
    } else {
      _dateKey = _today;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final site = context.tr.lang;
    if (_siteLanguage != site) {
      _siteLanguage = site;
      _language = site;
    }
  }

  Future<PanchangDay?> _load(String city) {
    final key = '$_dateKey|$city';
    if (_futureKey != key) {
      _futureKey = key;
      _future = (widget.loader ?? loadPanchang)(_dateKey, city, detailed: true);
    }
    return _future!;
  }

  void _setDate(String key) {
    if (!validDate(key) || key == _dateKey) return;
    setState(() => _dateKey = key);
  }

  Future<void> _pickDate() async {
    final current = dateMillis(_dateKey)!;
    final d = DateTime.fromMillisecondsSinceEpoch(current + istMs, isUtc: true);
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(d.year, d.month, d.day),
      firstDate: DateTime(1900, 1, 1),
      lastDate: DateTime(2100, 12, 31),
      helpText: Tr(_language)('panchang.chooseDate'),
    );
    if (picked != null) _setDate(dateKeyFromParts(picked.year, picked.month, picked.day));
  }

  Future<void> _pickCity(String current) async {
    final city = await showCityPicker(context, current);
    if (city != null && mounted) context.read<SettingsBloc>().add(UpdatePanchangCity(city));
  }

  @override
  Widget build(BuildContext context) {
    final tr = Tr(_language);
    return Scaffold(
      appBar: GradientAppBar(title: tr('nav.panchang')),
      body: GradientBackground(
        child: BlocBuilder<SettingsBloc, SettingsState>(
          buildWhen: (a, b) => a.settings.panchangCity != b.settings.panchangCity,
          builder: (context, settingsState) {
            final city = cityOrDefault(settingsState.settings.panchangCity);
            return EventsColumn(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                children: [
                  _Controls(
                    dateKey: _dateKey,
                    today: _today,
                    city: city,
                    language: _language,
                    extended: _extended,
                    onDate: _setDate,
                    onPickDate: _pickDate,
                    onPickCity: () => _pickCity(city),
                    onLanguage: (v) => setState(() => _language = v),
                    onExtended: (v) => setState(() => _extended = v),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<PanchangDay?>(
                    key: ValueKey('$_dateKey|$city'),
                    future: _load(city),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) return _Loading(tr: tr);
                      final day = snapshot.data;
                      if (snapshot.hasError || day == null || day.details == null) {
                        return _Failed(tr: tr, onRetry: () => setState(() => _futureKey = null));
                      }
                      return PanchangDetailsView(day: day, dateKey: _dateKey, language: _language, extended: _extended);
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  final String dateKey, today, city, language;
  final bool extended;
  final ValueChanged<String> onDate;
  final VoidCallback onPickDate, onPickCity;
  final ValueChanged<String> onLanguage;
  final ValueChanged<bool> onExtended;

  const _Controls({
    required this.dateKey,
    required this.today,
    required this.city,
    required this.language,
    required this.extended,
    required this.onDate,
    required this.onPickDate,
    required this.onPickCity,
    required this.onLanguage,
    required this.onExtended,
  });

  @override
  Widget build(BuildContext context) {
    final kn = language == 'kn';
    final tr = Tr(language);
    final canPrev = validDate(addDays(dateKey, -1));
    final canNext = validDate(addDays(dateKey, 1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            formatDateLong(dateMillis(dateKey)!, tr),
            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _NavButton(
                icon: Icons.chevron_left,
                label: tr('common.previous'),
                semantics: tr('panchang.prevDaySr'),
                onPressed: canPrev ? () => onDate(addDays(dateKey, -1)) : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _NavButton(
                icon: Icons.today,
                label: tr('common.today'),
                semantics: tr('panchang.todaySr'),
                onPressed: dateKey == today ? null : () => onDate(today),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _NavButton(
                icon: Icons.chevron_right,
                label: tr('common.next'),
                semantics: tr('panchang.nextDaySr'),
                iconAfter: true,
                onPressed: canNext ? () => onDate(addDays(dateKey, 1)) : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _NavButton(icon: Icons.calendar_month, label: tr('panchang.pickDate'), semantics: tr('panchang.pickDate'), onPressed: onPickDate),
        const SizedBox(height: 8),
        _NavButton(
          icon: Icons.location_on_outlined,
          label: tr('panchang.cityChange', {'city': city}),
          semantics: tr('panchang.citySr', {'city': city}),
          onPressed: onPickCity,
        ),
        const SizedBox(height: 16),
        _Choice(
          label: tr('panchang.language'),
          children: [
            _Option(text: 'ಕನ್ನಡ', selected: kn, onTap: () => onLanguage('kn')),
            _Option(text: 'English', selected: !kn, onTap: () => onLanguage('en')),
          ],
        ),
        const SizedBox(height: 12),
        _Choice(
          label: tr('panchang.timeFormat'),
          children: [
            _Option(text: tr('panchang.timePanchanga'), selected: extended, onTap: () => onExtended(true)),
            _Option(text: tr('panchang.timeClock'), selected: !extended, onTap: () => onExtended(false)),
          ],
        ),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final String label, semantics;
  final bool iconAfter;
  final VoidCallback? onPressed;
  const _NavButton({required this.icon, required this.label, required this.semantics, required this.onPressed, this.iconAfter = false});

  @override
  Widget build(BuildContext context) {
    final iconWidget = Icon(icon, size: 22);
    return Semantics(
      label: semantics,
      button: true,
      excludeSemantics: true,
      enabled: onPressed != null,
      onTap: onPressed,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white38,
          side: BorderSide(color: onPressed == null ? Colors.white24 : Colors.white54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!iconAfter) ...[iconWidget, const SizedBox(width: 6)],
            Flexible(child: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
            if (iconAfter) ...[const SizedBox(width: 6), iconWidget],
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  final String label;
  final List<Widget> children;
  const _Choice({required this.label, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 16)),
        const SizedBox(height: 6),
        Row(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(child: children[i]),
          ],
        ]),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;
  const _Option({required this.text, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: text,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? eventTile : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? eventTile : Colors.white54),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (selected) const Padding(padding: EdgeInsets.only(right: 6), child: Icon(Icons.check, size: 20, color: eventNavy)),
                  Flexible(
                    child: Text(
                      text,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: selected ? eventNavy : Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  final Tr tr;
  const _Loading({required this.tr});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: tr('panchang.calculatingSr'),
      child: Column(
        children: [
          for (var i = 0; i < 4; i++)
            Container(
              height: i == 0 ? 110 : 170,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
            ),
          const SizedBox(height: 4),
          Text(tr('panchang.calculating'), style: const TextStyle(color: Colors.white, fontSize: 16)),
        ],
      ),
    );
  }
}

class _Failed extends StatelessWidget {
  final Tr tr;
  final VoidCallback onRetry;
  const _Failed({required this.tr, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.error_outline, color: Colors.white, size: 40),
        const SizedBox(height: 12),
        Text(
          tr('panchang.failed'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 17),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: Text(tr('common.tryAgain'), style: const TextStyle(fontSize: 17)),
          style: FilledButton.styleFrom(minimumSize: const Size(48, 52), backgroundColor: eventTile, foregroundColor: eventNavy),
        ),
      ],
    );
  }
}
