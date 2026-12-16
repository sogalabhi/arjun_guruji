// Ports the website's test/audioQueue.test.js (and the time cases).
import 'package:flutter_test/flutter_test.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/queue_rules.dart';

const randoms = [0.0, 0.1, 0.34, 0.5, 0.67, 0.9, 0.999999, 1.0];

Duration s(num seconds) => Duration(milliseconds: (seconds * 1000).round());

void main() {
  test('repeat cycles Off, All, One and back', () {
    expect(AudioRepeat.values,
        [AudioRepeat.off, AudioRepeat.all, AudioRepeat.one]);
    expect(nextRepeat(AudioRepeat.off), AudioRepeat.all);
    expect(nextRepeat(AudioRepeat.all), AudioRepeat.one);
    expect(nextRepeat(AudioRepeat.one), AudioRepeat.off);
  });

  test('repeat is shown as Off / All / One', () {
    expect(repeatLabel(AudioRepeat.off), 'Off');
    expect(repeatLabel(AudioRepeat.all), 'All');
    expect(repeatLabel(AudioRepeat.one), 'One');
  });

  test(
      'repeat keeps the stored numbers the app already used (off 0, one 1, all 2)',
      () {
    expect(repeatToStored(AudioRepeat.off), 0);
    expect(repeatToStored(AudioRepeat.one), 1);
    expect(repeatToStored(AudioRepeat.all), 2);
    for (final m in AudioRepeat.values) {
      expect(repeatFromStored(repeatToStored(m)), m);
    }
    expect(repeatFromStored(null), AudioRepeat.off);
    expect(repeatFromStored('x'), AudioRepeat.off);
    expect(repeatFromStored(99), AudioRepeat.off);
  });

  test('random other track never equals the current one and stays in range',
      () {
    for (final length in [2, 3, 7]) {
      for (var current = 0; current < length; current++) {
        for (final r in randoms) {
          final n = randomOther(length, current, r);
          expect(n, isNot(current));
          expect(n, inInclusiveRange(0, length - 1));
        }
      }
    }
    expect(randomOther(1, 0, 0.7), 0);
    expect(randomOther(0, 0, 0.7), 0);
  });

  group('next', () {
    int? next(int index, AudioRepeat repeat,
            {int length = 3, bool shuffle = false, double r = 0.5}) =>
        nextIndex(
            index: index,
            length: length,
            shuffle: shuffle,
            repeat: repeat,
            random: r);

    test('moves forward, wraps with repeat, stops at the end with repeat off',
        () {
      expect(next(0, AudioRepeat.off), 1);
      expect(next(1, AudioRepeat.off), 2);
      expect(next(2, AudioRepeat.off), isNull);
      expect(next(2, AudioRepeat.all), 0);
      expect(next(2, AudioRepeat.one), 0);
    });

    test('with shuffle picks another track, even with repeat off', () {
      for (final r in randoms) {
        final n = next(1, AudioRepeat.off, length: 4, shuffle: true, r: r);
        expect(n, isNot(1));
        expect(n, inInclusiveRange(0, 3));
      }
    });

    test('single-track and empty lists', () {
      expect(next(0, AudioRepeat.off, length: 1), isNull);
      expect(next(0, AudioRepeat.all, length: 1), 0);
      expect(next(0, AudioRepeat.off, length: 1, shuffle: true), 0);
      expect(next(0, AudioRepeat.all, length: 0), isNull);
    });
  });

  group('previous', () {
    PreviousAction prev(num position, int index,
            {int length = 4, bool shuffle = false, double r = 0.5}) =>
        previousAction(
            position: s(position),
            index: index,
            length: length,
            shuffle: shuffle,
            random: r);

    test(
        'restarts after 3 seconds, otherwise goes back and wraps to the last track',
        () {
      expect(prev(3.5, 2), const PreviousAction.restart());
      expect(prev(120, 0), const PreviousAction.restart());
      expect(prev(3, 2), const PreviousAction.goTo(1));
      expect(prev(0, 2), const PreviousAction.goTo(1));
      expect(prev(1, 0), const PreviousAction.goTo(3));
    });

    test('with shuffle goes to a random other track', () {
      for (final r in randoms) {
        final a = prev(0, 2, length: 5, shuffle: true, r: r);
        expect(a.restart, isFalse);
        expect(a.index, isNot(2));
        expect(a.index, inInclusiveRange(0, 4));
      }
      expect(
          prev(9, 2, length: 5, shuffle: true), const PreviousAction.restart());
    });

    test('single-track and empty lists', () {
      expect(prev(0, 0, length: 1), const PreviousAction.goTo(0));
      expect(prev(0, 0, length: 0), const PreviousAction.restart());
    });
  });

  group('when a track ends', () {
    EndedAction ended(AudioRepeat repeat,
            {int index = 1,
            int length = 3,
            bool shuffle = false,
            double r = 0.5}) =>
        endedAction(
            repeat: repeat,
            index: index,
            length: length,
            shuffle: shuffle,
            random: r);

    test(
        'One replays, All advances and wraps, Off advances then stops at the end',
        () {
      expect(ended(AudioRepeat.one), isA<ReplayTrack>());
      expect(ended(AudioRepeat.all), const PlayIndex(2));
      expect(ended(AudioRepeat.off), const PlayIndex(2));
      expect(ended(AudioRepeat.off, index: 2), isA<StopPlayback>());
      expect(ended(AudioRepeat.all, index: 2), const PlayIndex(0));
      expect(ended(AudioRepeat.one, index: 2), isA<ReplayTrack>());
      expect(ended(AudioRepeat.all, index: 0, length: 1), const PlayIndex(0));
      expect(ended(AudioRepeat.all, length: 0), isA<StopPlayback>());
    });

    test('Off with shuffle keeps going with another track', () {
      final a = ended(AudioRepeat.off, shuffle: true) as PlayIndex;
      expect(a.index, isNot(1));
    });

    test('All with shuffle plays another track', () {
      for (final r in randoms) {
        final a =
            ended(AudioRepeat.all, index: 0, shuffle: true, r: r) as PlayIndex;
        expect(a.index, isNot(0));
      }
    });
  });

  test('seeking is clamped to the track', () {
    expect(clampSeek(s(-10), s(200)), Duration.zero);
    expect(clampSeek(s(50), s(200)), s(50));
    expect(clampSeek(s(215), s(200)), s(200));
    // Unknown duration only clamps the lower end.
    expect(clampSeek(s(215), Duration.zero), s(215));
    expect(clampSeek(s(215), null), s(215));
    expect(clampSeek(s(-5), null), Duration.zero);
  });

  test('time is shown as m:ss or h:mm:ss', () {
    expect(formatTime(Duration.zero), '0:00');
    expect(formatTime(s(5.9)), '0:05');
    expect(formatTime(s(80)), '1:20');
    expect(formatTime(s(600)), '10:00');
    expect(formatTime(s(3600)), '1:00:00');
    expect(formatTime(s(3725)), '1:02:05');
    expect(formatTime(s(-4)), '0:00');
  });

  test('spoken time reads naturally', () {
    expect(spokenTime(s(80)), '1 minute 20 seconds');
    expect(spokenTime(s(300)), '5 minutes');
    expect(spokenTime(s(1)), '1 second');
    expect(spokenTime(Duration.zero), '0 seconds');
    expect(spokenTime(s(3720)), '1 hour 2 minutes');
  });

  test('the skip buttons jump 10 seconds', () {
    expect(skipInterval, const Duration(seconds: 10));
  });
}
