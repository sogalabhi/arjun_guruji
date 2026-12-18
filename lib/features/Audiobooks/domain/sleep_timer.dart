// The audiobook sleep timer: pure rules, no timers or audio here.

/// Minutes offered in the sheet.
const List<int> sleepMinutes = [5, 10, 15, 30, 45, 60];

/// How long the volume fades out before a timed sleep pauses playback.
const Duration sleepFade = Duration(seconds: 8);

enum SleepMode { time, endOfChapter }

class SleepTimer {
  final SleepMode mode;

  /// When a timed sleep pauses playback. Null for end of chapter.
  final DateTime? until;

  const SleepTimer._(this.mode, this.until);

  const SleepTimer.endOfChapter() : this._(SleepMode.endOfChapter, null);

  SleepTimer.after(Duration d, DateTime now)
      : this._(SleepMode.time, now.add(d));

  bool get isEndOfChapter => mode == SleepMode.endOfChapter;

  /// Time left, never negative. Null for end of chapter.
  Duration? remaining(DateTime now) {
    final u = until;
    if (u == null) return null;
    final left = u.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  bool isDone(DateTime now) => remaining(now) == Duration.zero;

  /// Volume (0 to 1) at [now]: full, then a quadratic fade over the last [sleepFade].
  double volumeAt(DateTime now) {
    final left = remaining(now);
    if (left == null || left >= sleepFade) return 1;
    final f = left.inMicroseconds / sleepFade.inMicroseconds;
    return f * f;
  }

  @override
  bool operator ==(Object other) =>
      other is SleepTimer && other.mode == mode && other.until == until;

  @override
  int get hashCode => Object.hash(mode, until);
}

/// The speeds on the speed button.
const List<double> audiobookSpeeds = [0.75, 1.0, 1.25, 1.5, 2.0];

/// The speed after [current]: the next one in the list, wrapping; anything unknown goes to 1.
double nextSpeed(double current) {
  final i = audiobookSpeeds.indexOf(current);
  if (i < 0) return 1.0;
  return audiobookSpeeds[(i + 1) % audiobookSpeeds.length];
}

/// "1×", "0.75×", "1.25×".
String speedLabel(double s) {
  final t = s == s.roundToDouble() ? s.toInt().toString() : '$s';
  return '$t×';
}

/// "4:59" style countdown for the sleep button.
String sleepCountdown(Duration d) {
  final total = d.isNegative ? 0 : d.inSeconds;
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = (total % 60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}
