import 'package:arjun_guruji/features/Audiobooks/domain/sleep_timer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final t0 = DateTime(2026, 1, 1, 22);

  test('the sheet offers 5, 10, 15, 30, 45 and 60 minutes', () {
    expect(sleepMinutes, [5, 10, 15, 30, 45, 60]);
  });

  test('a timed sleep counts down and is done at zero', () {
    final s = SleepTimer.after(const Duration(minutes: 5), t0);
    expect(s.isEndOfChapter, isFalse);
    expect(s.remaining(t0), const Duration(minutes: 5));
    expect(s.remaining(t0.add(const Duration(minutes: 4, seconds: 59))),
        const Duration(seconds: 1));
    expect(s.isDone(t0.add(const Duration(minutes: 4, seconds: 59))), isFalse);
    expect(s.isDone(t0.add(const Duration(minutes: 5))), isTrue);
    expect(s.remaining(t0.add(const Duration(hours: 1))), Duration.zero);
  });

  test('volume is full, then fades over the last 8 seconds down to silence',
      () {
    final s = SleepTimer.after(const Duration(minutes: 5), t0);
    final end = t0.add(const Duration(minutes: 5));
    expect(s.volumeAt(t0), 1);
    expect(s.volumeAt(end.subtract(const Duration(seconds: 8))), 1);
    expect(s.volumeAt(end.subtract(const Duration(seconds: 4))),
        closeTo(0.25, 1e-9));
    expect(s.volumeAt(end.subtract(const Duration(seconds: 1))),
        closeTo(1 / 64, 1e-9));
    expect(s.volumeAt(end), 0);
  });

  test('end of chapter has no clock and no fade', () {
    const s = SleepTimer.endOfChapter();
    expect(s.isEndOfChapter, isTrue);
    expect(s.remaining(t0), isNull);
    expect(s.isDone(t0), isFalse);
    expect(s.volumeAt(t0), 1);
  });

  group('speed', () {
    test('cycles 0.75, 1, 1.25, 1.5, 2 and wraps', () {
      expect(audiobookSpeeds, [0.75, 1.0, 1.25, 1.5, 2.0]);
      expect(nextSpeed(0.75), 1.0);
      expect(nextSpeed(1.0), 1.25);
      expect(nextSpeed(1.5), 2.0);
      expect(nextSpeed(2.0), 0.75);
      expect(nextSpeed(3.3), 1.0);
    });

    test('labels', () {
      expect(speedLabel(1), '1×');
      expect(speedLabel(0.75), '0.75×');
      expect(speedLabel(1.25), '1.25×');
      expect(speedLabel(2), '2×');
    });
  });

  test('countdown text', () {
    expect(sleepCountdown(const Duration(minutes: 4, seconds: 59)), '4:59');
    expect(sleepCountdown(const Duration(hours: 1)), '1:00:00');
    expect(sleepCountdown(const Duration(seconds: -3)), '0:00');
  });
}
