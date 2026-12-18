import 'package:arjun_guruji/core/i18n/tr.dart';

// Pure queue rules for the audio player, matching the website's `queue.js`.
// No Flutter, just_audio or Firebase imports, so plain `dart test` can load it.
//
// `random` arguments are numbers in [0, 1), e.g. `Random().nextDouble()`.

/// Repeat setting. Cycles Off -> All -> One -> Off.
enum AudioRepeat { off, all, one }

/// Playing more than this many seconds makes Previous restart the track.
const int previousRestartSeconds = 3;

/// Size of the Back / Forward buttons.
const Duration skipInterval = Duration(seconds: 10);

AudioRepeat nextRepeat(AudioRepeat mode) =>
    AudioRepeat.values[(mode.index + 1) % AudioRepeat.values.length];

/// Words for the Repeat button: Off / All / One.
String repeatLabel(AudioRepeat mode, [Tr tr = Tr.en]) => switch (mode) {
      AudioRepeat.off => tr('audio.repeatOff'),
      AudioRepeat.all => tr('audio.repeatAll'),
      AudioRepeat.one => tr('audio.repeatOne'),
    };

// The app has always stored just_audio's LoopMode index (off 0, one 1, all 2).
// Keep reading and writing that, so a saved setting survives the upgrade.
int repeatToStored(AudioRepeat mode) => switch (mode) {
      AudioRepeat.off => 0,
      AudioRepeat.one => 1,
      AudioRepeat.all => 2,
    };

AudioRepeat repeatFromStored(Object? stored) => switch (stored) {
      1 => AudioRepeat.one,
      2 => AudioRepeat.all,
      _ => AudioRepeat.off,
    };

/// A random index that is never [current]. A list of one (or none) returns 0.
int randomOther(int length, int current, double random) {
  if (length <= 1) return 0;
  final r = random.isNaN ? 0.0 : random.clamp(0.0, 0.999999);
  final n = (r * (length - 1)).floor();
  return n >= current ? n + 1 : n;
}

/// Index to play after the current one, or null to stop (end of list, Repeat off).
int? nextIndex({
  required int index,
  required int length,
  required bool shuffle,
  required AudioRepeat repeat,
  required double random,
}) {
  if (length <= 0) return null;
  if (shuffle) return randomOther(length, index, random);
  final next = index + 1;
  if (next < length) return next;
  return repeat == AudioRepeat.off ? null : 0;
}

/// What Previous does: restart the track, or go to [index].
class PreviousAction {
  final bool restart;
  final int? index;
  const PreviousAction.restart()
      : restart = true,
        index = null;
  const PreviousAction.goTo(int this.index) : restart = false;

  @override
  bool operator ==(Object other) =>
      other is PreviousAction &&
      other.restart == restart &&
      other.index == index;

  @override
  int get hashCode => Object.hash(restart, index);

  @override
  String toString() =>
      restart ? 'PreviousAction.restart' : 'PreviousAction.goTo($index)';
}

/// Previous restarts the track after more than 3 seconds; otherwise it goes
/// back one track (wrapping to the last), or to a random other track with Shuffle.
PreviousAction previousAction({
  required Duration position,
  required int index,
  required int length,
  required bool shuffle,
  required double random,
}) {
  if (length <= 0 ||
      position > const Duration(seconds: previousRestartSeconds)) {
    return const PreviousAction.restart();
  }
  if (shuffle) return PreviousAction.goTo(randomOther(length, index, random));
  return PreviousAction.goTo(index <= 0 ? length - 1 : index - 1);
}

/// What to do when a track finishes.
sealed class EndedAction {
  const EndedAction();
}

class ReplayTrack extends EndedAction {
  const ReplayTrack();
}

class StopPlayback extends EndedAction {
  const StopPlayback();
}

class PlayIndex extends EndedAction {
  final int index;
  const PlayIndex(this.index);

  @override
  bool operator ==(Object other) => other is PlayIndex && other.index == index;

  @override
  int get hashCode => index.hashCode;

  @override
  String toString() => 'PlayIndex($index)';
}

/// One replays. All goes to the next track and wraps. Off goes to the next
/// track and stops after the last one, so Play all plays the whole list.
/// With Shuffle on, playback continues with random other tracks.
/// (The app used to stop after every track with Repeat off; the website
/// deliberately does not, and the app now matches it.)
EndedAction endedAction({
  required AudioRepeat repeat,
  required int index,
  required int length,
  required bool shuffle,
  required double random,
}) {
  if (repeat == AudioRepeat.one) return const ReplayTrack();
  final target = nextIndex(
    index: index,
    length: length,
    shuffle: shuffle,
    repeat: repeat,
    random: random,
  );
  return target == null ? const StopPlayback() : PlayIndex(target);
}

/// Keeps a seek inside the track. An unknown duration only clamps the lower end.
Duration clampSeek(Duration position, Duration? duration) {
  final p = position.isNegative ? Duration.zero : position;
  if (duration != null && duration > Duration.zero && p > duration) {
    return duration;
  }
  return p;
}

/// Time text for the seek bar: m:ss, or h:mm:ss from an hour up.
String formatTime(Duration d) {
  final total = d.isNegative ? 0 : d.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = (total % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}

/// "1 minute 20 seconds", for screen readers.
String spokenTime(Duration d, [Tr tr = Tr.en]) {
  final total = d.isNegative ? 0 : d.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  final parts = <String>[
    if (h > 0) tr.plural('time.hour', h),
    if (m > 0) tr.plural('time.minute', m),
    if (s > 0 || (h == 0 && m == 0)) tr.plural('time.second', s),
  ];
  return parts.join(' ');
}
