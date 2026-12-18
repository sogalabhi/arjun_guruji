import 'package:arjun_guruji/core/i18n/format.dart';
import 'package:arjun_guruji/core/i18n/tr.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/queue_rules.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:arjun_guruji/features/Notifications/domain/notification_logic.dart';
import 'package:flutter_test/flutter_test.dart';

final _kannadaLetters = RegExp(r'[\u0C80-\u0CFF]');
final _westernDigits = RegExp(r'[0-9]');
final _kannadaDigits = RegExp(r'[\u0CE6-\u0CEF]');

void main() {
  test('weekday and month names follow the language', () {
    expect(weekdayName(Tr.en, 6), 'Saturday');
    expect(weekdayName(Tr.kn, 6), 'ಶನಿವಾರ');
    expect(monthName(Tr.en, 9), 'October');
    expect(monthName(Tr.kn, 9), 'ಅಕ್ಟೋಬರ್');
    expect(monthName(Tr.kn, 11, short: true), 'ಡಿಸೆಂ');
  });

  test('the clock: AM/PM in English, part of the day in Kannada, Western digits', () {
    // 6 PM IST as "IST wall clock" milliseconds.
    final sixPm = DateTime.utc(2026, 10, 10, 18, 0).millisecondsSinceEpoch;
    expect(formatClock(Tr.en, sixPm), '6:00 PM');
    expect(formatClock(Tr.kn, sixPm), 'ಸಂಜೆ 6:00');
    expect(formatClock(Tr.kn, DateTime.utc(2026, 10, 10, 7, 5).millisecondsSinceEpoch), 'ಬೆಳಿಗ್ಗೆ 7:05');
    expect(formatClock(Tr.kn, DateTime.utc(2026, 10, 10, 13, 30).millisecondsSinceEpoch), 'ಮಧ್ಯಾಹ್ನ 1:30');
    expect(formatClock(Tr.kn, DateTime.utc(2026, 10, 10, 23, 0).millisecondsSinceEpoch), 'ರಾತ್ರಿ 11:00');
    expect(formatClock(Tr.kn, double.nan), '—');
  });

  test('notice dates and "x ago" in both languages', () {
    final now = DateTime(2026, 12, 18, 12);
    expect(formatNoticeDate(DateTime(2026, 12, 12), Tr.en), '12 Dec 2026');
    expect(formatNoticeDate(DateTime(2026, 12, 12), Tr.kn), '12 ಡಿಸೆಂ 2026');
    expect(relativeTime(now.subtract(const Duration(minutes: 5)), now), '5 minutes ago');
    final kn = relativeTime(now.subtract(const Duration(minutes: 5)), now, Tr.kn);
    expect(kn, contains('5'));
    expect(kn, matches(_kannadaLetters));
    expect(relativeTime(now.subtract(const Duration(days: 1)), now, Tr.kn), Tr.kn('time.yesterday'));
    expect(relativeTime(DateTime(2026, 11, 2), now, Tr.kn), '2 ನವೆಂ 2026');
  });

  test('spoken times and lengths', () {
    expect(spokenTime(const Duration(minutes: 1, seconds: 20)), '1 minute 20 seconds');
    final kn = spokenTime(const Duration(minutes: 1, seconds: 20), Tr.kn);
    expect(kn, matches(_kannadaLetters));
    expect(lengthLabel(const Duration(hours: 4, minutes: 22)), '4 h 22 min');
    final len = lengthLabel(const Duration(hours: 4, minutes: 22), Tr.kn);
    expect(len, matches(_kannadaLetters));
    expect(len, contains('4'));
    expect(len, contains('22'));
  });

  test('numbers stay Western digits in Kannada', () {
    final text = [
      formatNoticeDate(DateTime(2026, 12, 12), Tr.kn),
      spokenTime(const Duration(hours: 2, minutes: 5), Tr.kn),
      Tr.kn.plural('events.photoCount', 12),
    ].join(' ');
    expect(text, matches(_westernDigits));
    expect(text, isNot(matches(_kannadaDigits)));
  });
}
