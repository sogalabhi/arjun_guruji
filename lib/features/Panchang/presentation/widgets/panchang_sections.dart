import 'package:arjun_guruji/core/panchang/formatting.dart';
import 'package:arjun_guruji/core/panchang/kannada.dart';
import 'package:arjun_guruji/core/panchang/panchang_engine.dart';
import 'package:flutter/material.dart';

const Color _tile = Color(0xFFFFD146);
const Color _navy = Color(0xFF010036);
const Color _white85 = Color(0xD9FFFFFF);
const Color _white80 = Color(0xCCFFFFFF);
const Color _divider = Color(0x33FFFFFF);
const String _knFont = 'notosanskannada';

/// The whole Panchang for one day, in the same sections and wording as the
/// website's `/panchang` page: header, four field cards, every change from
/// sunrise to the next sunrise, and the notes on the timings.
class PanchangDetailsView extends StatelessWidget {
  final PanchangDay day;
  final String dateKey;
  final String language; // 'kn' or 'en'
  final bool extended;

  const PanchangDetailsView({
    super.key,
    required this.day,
    required this.dateKey,
    required this.language,
    required this.extended,
  });

  bool get _kn => language == 'kn';
  String _text(String kn, String en) => _kn ? kn : en;
  String _name(String value, [String? kind]) => translateName(value, language: language, kind: kind);
  String _time(num? ms) => panchangTime(ms, dateKey, extended: extended, language: language);
  String _period(num? a, num? b) => '${_time(a)} – ${_time(b)}';

  @override
  Widget build(BuildContext context) {
    final d = day.details!;
    final weekday = _kn ? kannadaWeekdays[d.weekday] : englishWeekdays[d.weekday];
    final month = _kn ? kannadaMonths[d.month - 1] : englishMonths[d.month - 1];

    Widget until(String value, int? end, String kind) => _Until(
          value: _name(value, kind),
          end: end == null ? _text('ಅಂತ್ಯ ಸಮಯ ಲಭ್ಯವಿಲ್ಲ', 'End time unavailable') : '${_time(end)} ${_text('ವರೆಗೆ', 'until')}',
        );

    Widget moon(int? event, int? civil) => _Until(
          value: _time(event),
          end: civil == null ? _text('ಆಯ್ದ ದಿನದಲ್ಲಿ ಈ ಘಟನೆ ಇಲ್ಲ', 'No event on the selected civil day') : null,
        );

    final karana = d.karanas.isEmpty ? null : d.karanas.first;

    final cards = <_CardData>[
      _CardData(Icons.calendar_month, _text('ದಿನ ಮತ್ತು ಸಂವತ್ಸರ', 'Date and calendar'), [
        _Field(_text('ದಿನಾಂಕ', 'Date'), Text('${d.day} $month ${d.year}')),
        _Field(_text('ತಿಂಗಳು', 'Gregorian month'), Text(month)),
        _Field(_text('ವಾರ', 'Weekday'), Text(weekday)),
        _Field(_text('ಬಣ್ಣ', 'Weekday colour'), Text(_name(d.colour))),
        _Field(_text('ಗತಶಾಲಿವಾಹನ ಶಕ', 'Elapsed Shalivahana / Shaka year'), Text('${d.shaka}')),
        _Field(_text('ಗತಕಲಿ', 'Elapsed Kali year'), Text('${d.kali}')),
        _Field(_text('ಸಂವತ್ಸರ', 'Samvatsara'), Text(_name(d.samvatsara))),
        _Field(_text('ಆಯನ (ವೈದಿಕ)', 'Ayana (Vedic / sidereal)'), Text(_name(d.ayana))),
        _Field(_text('ಆಯನ (ದೃಕ್)', 'Ayana (Drik / tropical)'), Text(_name(d.drikAyana))),
        _Field(_text('ಋತು (ಚಾಂದ್ರಮಾನ)', 'Ritu (lunar)'), Text(_name(d.ritu))),
        _Field(_text('ಋತು (ದೃಕ್)', 'Ritu (solar / Drik)'), Text(_name(d.drikRitu))),
      ]),
      _CardData(Icons.wb_twilight, _text('ಸೂರ್ಯೋದಯದ ಪಂಚಾಂಗ', 'Panchanga at sunrise'), [
        _Field(_text('ಪಕ್ಷ', 'Paksha'), Text(_name(day.paksha))),
        _Field(_text('ಹಿಂದೂ ತಿಂಗಳು (ಅಮಾಂತ)', 'Lunar month (Amanta)'),
            Text('${d.isAdhika ? _text('ಅಧಿಕ ', 'Adhika ') : ''}${_name(day.lunarMonth)}')),
        _Field(_text('ತಿಥಿ', 'Tithi'), until(day.tithiName, d.tithiEnd, 'tithi')),
        _Field(_text('ನಕ್ಷತ್ರ', 'Nakshatra'), until(d.nakshatraName, d.nakshatraEnd, 'nakshatra')),
        _Field(_text('ಯೋಗ', 'Yoga'), until(d.yogaName, d.yogaEnd, 'yoga')),
        _Field(_text('ಕರಣ', 'Karana'),
            until(karana?.name ?? '—', karana != null && karana.endsWithinDay ? karana.end : null, 'karana')),
        _Field(_text('ಚಂದ್ರ ರಾಶಿ', 'Moon Rashi'), Text(_name(d.moonRashi, 'rashi'))),
        _Field(_text('ಸೂರ್ಯ ರಾಶಿ', 'Sun Rashi'), Text(_name(d.sunRashi, 'rashi'))),
      ]),
      _CardData(Icons.wb_sunny_outlined, _text('ಸೂರ್ಯ ಮತ್ತು ಚಂದ್ರ', 'Sun and Moon'), [
        _Field(_text('ಸೂರ್ಯೋದಯ', 'Sunrise'), Text(_time(day.sunrise))),
        _Field(_text('ಸೂರ್ಯಾಸ್ತ', 'Sunset'), Text(_time(day.sunset))),
        _Field(_text('ಹಗಲಿನ ಅವಧಿ', 'Day duration'), Text(panchangDuration(d.dayDuration, language: language))),
        _Field(_text('ರಾತ್ರಿಯ ಅವಧಿ', 'Night duration'), Text(panchangDuration(d.nightDuration, language: language))),
        _Field(_text('ಮರುದಿನದ ಸೂರ್ಯೋದಯ', 'Next sunrise'), Text(_time(d.nextSunrise))),
        _Field(_text('ಚಂದ್ರೋದಯ', 'Moonrise'), moon(d.moonrise, d.civilMoonrise)),
        _Field(_text('ಚಂದ್ರಾಸ್ತ', 'Moonset'), moon(d.moonset, d.civilMoonset)),
      ]),
      _CardData(Icons.schedule, _text('ಕಾಲ ಮತ್ತು ಮುಹೂರ್ತ', 'Kaala and Muhurta'), [
        _Field(_text('ರಾಹು ಕಾಲ', 'Rahu Kaala'), Text(_period(day.rahuStart, day.rahuEnd))),
        _Field(_text('ಯಮಗಂಡ', 'Yamaganda'), Text(_period(day.yamagandaStart, day.yamagandaEnd))),
        _Field(_text('ಗುಳಿಕ ಕಾಲ', 'Gulika Kaala'), Text(_period(day.gulikaStart, day.gulikaEnd))),
        _Field(
          _text('ಅಭಿಜಿತ್ ಮುಹೂರ್ತ', 'Abhijit Muhurta'),
          Text(d.abhijit != null
              ? _period(d.abhijit!.start, d.abhijit!.end)
              : _text('ಬುಧವಾರ ಅನ್ವಯಿಸುವುದಿಲ್ಲ', 'Not observed on Wednesdays')),
        ),
        _Field(
          _text('ದುರ್ಮುಹೂರ್ತ', 'Dur Muhurta'),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final w in d.durMuhurtas)
                Padding(padding: const EdgeInsets.only(bottom: 6), child: Text(_period(w.start, w.end))),
            ],
          ),
        ),
      ]),
    ];

    final transitions = <(String, List<PanchangWindow>, String)>[
      (_text('ತಿಥಿ ಬದಲಾವಣೆಗಳು', 'Tithi transitions'), d.tithis, 'tithi'),
      (_text('ನಕ್ಷತ್ರ ಬದಲಾವಣೆಗಳು', 'Nakshatra transitions'), d.nakshatras, 'nakshatra'),
      (_text('ಯೋಗ ಬದಲಾವಣೆಗಳು', 'Yoga transitions'), d.yogas, 'yoga'),
      (_text('ಎಲ್ಲ ಕರಣಗಳು', 'All Karanas'), d.karanas, 'karana'),
    ];

    return DefaultTextStyle.merge(
      style: TextStyle(color: Colors.white, fontFamily: _kn ? _knFont : null),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Header(
            title: '${_name(day.paksha)} ${_name(day.tithiName, 'tithi')}',
            city: day.city,
            line: _text('ಅಮಾಂತ ಪಂಚಾಂಗ · ಭಾರತೀಯ ಸಮಯ (IST)', 'Amanta Panchanga · All times in IST'),
            note: _text('ಸೂರ್ಯೋದಯದ ಅಂಶಗಳು; ಕೆಳಗೆ ದಿನದ ಎಲ್ಲಾ ಬದಲಾವಣೆಗಳು.',
                'Values at sunrise; all changes during the Panchanga day are listed below.'),
          ),
          const SizedBox(height: 16),
          for (final c in cards) ...[_FieldCard(data: c), const SizedBox(height: 16)],
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 4),
            child: Semantics(
              header: true,
              child: Text(
                _text('ಸೂರ್ಯೋದಯದಿಂದ ಮುಂದಿನ ಸೂರ್ಯೋದಯದವರೆಗೆ', 'From sunrise to next sunrise'),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          const SizedBox(height: 8),
          for (final (title, windows, kind) in transitions) ...[
            _TransitionCard(
              title: title,
              rows: [
                for (final w in windows)
                  _TransitionRow(
                    title: '${kind == 'tithi' ? '${_name(w.index < 15 ? 'Shukla' : 'Krishna')} ' : ''}${_name(w.name, kind)}',
                    period: _period(w.start, w.end),
                    continues: !w.endsWithinDay ? _text('ಮುಂದಿನ ಸೂರ್ಯೋದಯದವರೆಗೆ ಮುಂದುವರಿಯುತ್ತದೆ', 'Continues through next sunrise') : null,
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          _About(
            title: _text('ಸಮಯ ಮತ್ತು ಪಂಚಾಂಗ ಪದ್ಧತಿ', 'About these timings'),
            paragraphs: [
              _text('ಎಲ್ಲ ಸಮಯಗಳು IST. 30:29:03 ಎಂದರೆ ಮರುದಿನ ಬೆಳಿಗ್ಗೆ 06:29:03. ಗಡಿಯಾರ ರೂಪವನ್ನು ಆರಿಸಿದರೂ ಮರುದಿನದ ಸೂಚನೆ ಉಳಿಯುತ್ತದೆ.',
                  'All times use IST. 30:29:03 means 06:29:03 the following morning. Clock format retains the next-day label.'),
              _text('ಚಂದ್ರೋದಯ ಮತ್ತು ಚಂದ್ರಾಸ್ತವು ಆಯ್ದ ದಿನದ ಸೂರ್ಯೋದಯದ ನಂತರದ ಮೊದಲ ಘಟನೆಗಳು. ಸೂರ್ಯೋದಯಕ್ಕೂ ಮುನ್ನದ ಘಟನೆ ಹಿಂದಿನ ಪಂಚಾಂಗ ದಿನಕ್ಕೆ ಸೇರಿದೆ.',
                  'Moonrise and moonset are the first events after the selected sunrise. An event before sunrise belongs to the preceding Panchanga day.'),
              _text('ಚಾಂದ್ರಮಾನ ಋತು ಮತ್ತು ಶಕ/ಕಲಿ ವರ್ಷಗಳು ಅಮಾಂತ ತಿಂಗಳನ್ನು ಅನುಸರಿಸುತ್ತವೆ. ವೈದಿಕ ಆಯನವು ನಿರಯಣ ಸೂರ್ಯನನ್ನು, ದೃಕ್ ಆಯನ ಮತ್ತು ಋತು ಸಾಯನ ಸೂರ್ಯನನ್ನು ಅನುಸರಿಸುತ್ತವೆ. ವಾರದ ಬಣ್ಣವು ಸಾಂಪ್ರದಾಯಿಕ ಸೂಚನೆ.',
                  'Lunar seasons and elapsed Shaka/Kali years follow Amanta months. Vedic Ayana uses the sidereal Sun; Drik Ayana and seasons use the tropical Sun. Weekday colours are a traditional association.'),
              '${_text('ಸ್ಥಳ', 'Location')}: ${_num(d.latitude)}° N, ${_num(d.longitude)}° E · ${_text('ಲೆಕ್ಕಾಚಾರದ ಎತ್ತರ', 'Calculation elevation')}: ${_num(d.elevation)} m. '
                  '${_text('ಸ್ಥಳ ಮತ್ತು ಪಂಚಾಂಗ ಪದ್ಧತಿಯಿಂದ ಪ್ರಕಟಿತ ಸಮಯಗಳಲ್ಲಿ ಸ್ವಲ್ಪ ವ್ಯತ್ಯಾಸ ಇರಬಹುದು.', 'Location and calendar conventions can cause small differences from published almanacs.')}',
              '${_text('ಆಯ್ದ ದಿನ', 'Selected civil day')}: $dateKey. '
                  '${_text('ಕರಣಗಳ ಅಂತಿಮ ಸಾಲು ಮುಂದಿನ ಸೂರ್ಯೋದಯದಲ್ಲಿ ಮುಗಿಯುವ ಪ್ರದರ್ಶನ ಅವಧಿ; ಅದು ಕರಣದ ನಿಜವಾದ ಅಂತ್ಯವಲ್ಲ.', 'The final transition row is clipped at next sunrise; that boundary is not the element’s actual end time.')}',
            ],
          ),
        ],
      ),
    );
  }

  /// 12.9 not 12.90; 0 not 0.0 (as JavaScript prints a number).
  static String _num(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

class _Field {
  final String label;
  final Widget value;
  const _Field(this.label, this.value);
}

class _CardData {
  final IconData icon;
  final String title;
  final List<_Field> fields;
  const _CardData(this.icon, this.title, this.fields);
}

BoxDecoration _cardBox() => BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: _divider),
    );

class _Header extends StatelessWidget {
  final String title, city, line, note;
  const _Header({required this.title, required this.city, required this.line, required this.note});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: _tile, borderRadius: BorderRadius.circular(16)),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: _navy),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: Text(title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700))),
            const SizedBox(height: 8),
            Row(children: [
              const Icon(Icons.location_on, size: 20, color: _navy),
              const SizedBox(width: 6),
              Expanded(child: Text('$city · $line', style: const TextStyle(fontSize: 16))),
            ]),
            const SizedBox(height: 8),
            Text(note, style: const TextStyle(fontSize: 15)),
          ],
        ),
      ),
    );
  }
}

class _FieldCard extends StatelessWidget {
  final _CardData data;
  const _FieldCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      decoration: _cardBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Row(children: [
              Icon(data.icon, color: _tile, size: 24),
              const SizedBox(width: 10),
              Expanded(child: Text(data.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: _tile))),
            ]),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < data.fields.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: _divider),
            _FieldRow(field: data.fields[i]),
          ],
        ],
      ),
    );
  }
}

class _FieldRow extends StatelessWidget {
  final _Field field;
  const _FieldRow({required this.field});

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.start,
          spacing: 16,
          runSpacing: 4,
          children: [
            Text(field.label, style: const TextStyle(fontSize: 16, color: _white80)),
            DefaultTextStyle.merge(
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
              child: field.value,
            ),
          ],
        ),
      ),
    );
  }
}

class _Until extends StatelessWidget {
  final String value;
  final String? end;
  const _Until({required this.value, this.end});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value),
        if (end != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(end!, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.normal, color: _white85)),
          ),
      ],
    );
  }
}

class _TransitionRow {
  final String title, period;
  final String? continues;
  const _TransitionRow({required this.title, required this.period, this.continues});
}

class _TransitionCard extends StatelessWidget {
  final String title;
  final List<_TransitionRow> rows;
  const _TransitionCard({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
      decoration: _cardBox(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Row(children: [
              const Icon(Icons.swap_vert, color: _tile, size: 24),
              const SizedBox(width: 10),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: _tile))),
            ]),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: _divider),
            MergeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rows[i].title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(rows[i].period, style: const TextStyle(fontSize: 16, color: _white85)),
                    if (rows[i].continues != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(rows[i].continues!, style: const TextStyle(fontSize: 15, color: _white80)),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _About extends StatelessWidget {
  final String title;
  final List<String> paragraphs;
  const _About({required this.title, required this.paragraphs});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: _cardBox(),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          minTileHeight: 56,
          leading: const Icon(Icons.info_outline, color: _tile),
          iconColor: Colors.white,
          collapsedIconColor: Colors.white,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Colors.white)),
          children: [
            for (final p in paragraphs)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(p, style: const TextStyle(fontSize: 16, height: 1.5, color: _white85)),
              ),
          ],
        ),
      ),
    );
  }
}
