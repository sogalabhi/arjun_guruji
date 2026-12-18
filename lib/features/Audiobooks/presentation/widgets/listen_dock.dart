import 'dart:async';

import 'package:arjun_guruji/core/reader/reading_palette.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/queue_rules.dart'
    show formatTime, spokenTime;
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_state.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/sleep_timer.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// The controls under the text: progress bar and times, previous chapter, back 10 s,
/// play/pause, forward 10 s, next chapter, then speed, sleep timer and the chapter list.
class ListenDock extends StatelessWidget {
  final ReadingPalette palette;
  final Audiobook book;
  final AudiobookChapter chapter;
  final List<double> marks;

  /// Seconds into the chapter (the player's, or the preview's when something else plays).
  final ValueListenable<double> position;
  final void Function(bool playing) onToggle;
  final VoidCallback onSeekStart;
  final ValueChanged<double> onSeekPreview;
  final ValueChanged<double> onSeekEnd;
  final ValueChanged<int> onSkip;
  final ValueChanged<int> onChapter;
  final ValueChanged<double> onSpeed;
  final VoidCallback onSleep;
  final VoidCallback onChapters;
  final VoidCallback onRetry;

  const ListenDock({
    super.key,
    required this.palette,
    required this.book,
    required this.chapter,
    required this.marks,
    required this.position,
    required this.onToggle,
    required this.onSeekStart,
    required this.onSeekPreview,
    required this.onSeekEnd,
    required this.onSkip,
    required this.onChapter,
    required this.onSpeed,
    required this.onSleep,
    required this.onChapters,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final idx = book.indexOf(chapter.n);
    final prev = idx > 0 ? book.chapters[idx - 1] : null;
    final next = idx + 1 < book.chapters.length ? book.chapters[idx + 1] : null;
    return Material(
      color: palette.bar,
      child: Container(
        decoration:
            BoxDecoration(border: Border(top: BorderSide(color: palette.line))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: BlocBuilder<GlobalAudioPlayerBloc, GlobalAudioPlayerState>(
                buildWhen: (a, b) =>
                    a.isPlaying != b.isPlaying ||
                    a.isLoading != b.isLoading ||
                    a.hasError != b.hasError ||
                    a.currentCategory?.id != b.currentCategory?.id ||
                    a.currentIndex != b.currentIndex ||
                    a.audiobookSpeed != b.audiobookSpeed ||
                    a.sleep != b.sleep,
                builder: (context, s) {
                  final attached = s.currentCategory?.id == book.categoryId &&
                      s.currentIndex == idx;
                  final failed = attached && s.hasError;
                  final playing = attached && s.isPlaying && !failed;
                  final loading = playing && s.isLoading;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (failed)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                    context.tr('ab.checkInternet'),
                                    style: TextStyle(
                                        color: palette.ink, fontSize: 16)),
                              ),
                              TextButton.icon(
                                onPressed: onRetry,
                                icon: const Icon(Icons.refresh),
                                label: Text(context.tr('common.tryAgain'),
                                    style: const TextStyle(fontSize: 16)),
                                style: TextButton.styleFrom(
                                    foregroundColor: palette.accentLine,
                                    minimumSize: const Size(48, 48)),
                              ),
                            ],
                          ),
                        ),
                      _ProgressBar(
                        palette: palette,
                        duration: chapter.duration,
                        marks: marks,
                        position: position,
                        onStart: onSeekStart,
                        onPreview: onSeekPreview,
                        onEnd: onSeekEnd,
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final c in [
                            _ControlSpec(
                                context.tr('ab.prevChapter'),
                                context.tr('ab.prevShort'),
                                Icons.skip_previous_rounded,
                                prev == null ? null : () => onChapter(prev.n)),
                            _ControlSpec(context.tr('audio.skipBackSr'), context.tr('audio.skipBack'),
                                Icons.replay_10_rounded, () => onSkip(-10)),
                          ])
                            _Control(spec: c, palette: palette),
                          _PlayButton(
                              palette: palette,
                              playing: playing,
                              loading: loading,
                              onPressed: () => onToggle(playing)),
                          for (final c in [
                            _ControlSpec(context.tr('audio.skipForwardSr'), context.tr('audio.skipForward'),
                                Icons.forward_10_rounded, () => onSkip(10)),
                            _ControlSpec(
                                context.tr('ab.nextChapter'),
                                context.tr('ab.nextShort'),
                                Icons.skip_next_rounded,
                                next == null ? null : () => onChapter(next.n)),
                          ])
                            _Control(spec: c, palette: palette),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: _Tool(
                              palette: palette,
                              semantics: context.tr('ab.speedLabel', {
                                'x': speedLabel(s.audiobookSpeed).replaceAll('×', ''),
                              }),
                              top: Text(speedLabel(s.audiobookSpeed),
                                  style: TextStyle(
                                      color: palette.ink,
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700)),
                              label: context.tr('ab.speed'),
                              onTap: () => onSpeed(s.audiobookSpeed),
                            ),
                          ),
                          Expanded(
                            child: _Tool(
                              palette: palette,
                              semantics: context.tr('ab.sleepTimer'),
                              on: s.sleep != null,
                              top: Icon(Icons.bedtime_outlined,
                                  size: 24,
                                  color: s.sleep != null
                                      ? palette.accentLine
                                      : palette.muted),
                              label: s.sleep == null ? context.tr('ab.sleep') : null,
                              labelWidget: s.sleep == null
                                  ? null
                                  : _SleepLabel(
                                      sleep: s.sleep!, palette: palette),
                              onTap: onSleep,
                            ),
                          ),
                          Expanded(
                            child: _Tool(
                              palette: palette,
                              semantics: context.tr('ab.allChapters'),
                              top: Icon(Icons.format_list_numbered_rounded,
                                  size: 24, color: palette.muted),
                              label: context.tr('ab.chapters'),
                              onTap: onChapters,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ControlSpec {
  final String semantics;
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  const _ControlSpec(this.semantics, this.label, this.icon, this.onTap);
}

class _Control extends StatelessWidget {
  final _ControlSpec spec;
  final ReadingPalette palette;
  const _Control({required this.spec, required this.palette});

  @override
  Widget build(BuildContext context) {
    final enabled = spec.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: spec.semantics,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: spec.onTap,
        child: Opacity(
          opacity: enabled ? 1 : 0.3,
          child: SizedBox(
            width: 62,
            height: 62,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(spec.icon, color: palette.ink, size: 30),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(spec.label,
                      maxLines: 1,
                      style: TextStyle(color: palette.muted, fontSize: 14)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PlayButton extends StatelessWidget {
  final ReadingPalette palette;
  final bool playing;
  final bool loading;
  final VoidCallback onPressed;
  const _PlayButton(
      {required this.palette,
      required this.playing,
      required this.loading,
      required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: playing ? context.tr('audio.pause') : context.tr('audio.play'),
      excludeSemantics: true,
      child: SizedBox(
        width: 72,
        height: 72,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Material(
              color: palette.accent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onPressed,
                child: SizedBox(
                  width: 64,
                  height: 64,
                  child: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      color: palette.onAccent,
                      size: 38),
                ),
              ),
            ),
            if (loading)
              IgnorePointer(
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: CircularProgressIndicator(
                      key: const ValueKey('loading-ring'),
                      strokeWidth: 3,
                      color: palette.accentLine),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tool extends StatelessWidget {
  final ReadingPalette palette;
  final String semantics;
  final Widget top;
  final String? label;
  final Widget? labelWidget;
  final bool on;
  final VoidCallback onTap;
  const _Tool(
      {required this.palette,
      required this.semantics,
      required this.top,
      required this.onTap,
      this.label,
      this.labelWidget,
      this.on = false});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(
          height: 56,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                top,
                labelWidget ??
                    Text(label ?? '',
                        style: TextStyle(color: palette.muted, fontSize: 14)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A live m:ss countdown, or "End of ch.".
class _SleepLabel extends StatefulWidget {
  final SleepTimer sleep;
  final ReadingPalette palette;
  const _SleepLabel({required this.sleep, required this.palette});

  @override
  State<_SleepLabel> createState() => _SleepLabelState();
}

class _SleepLabelState extends State<_SleepLabel> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
        const Duration(seconds: 1), (_) => mounted ? setState(() {}) : null);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.sleep.remaining(DateTime.now());
    return Text(
      left == null ? context.tr('ab.endOfChShort') : sleepCountdown(left),
      style: TextStyle(
          color: widget.palette.accentLine,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()]),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final ReadingPalette palette;
  final double duration;
  final List<double> marks;
  final ValueListenable<double> position;
  final VoidCallback onStart;
  final ValueChanged<double> onPreview;
  final ValueChanged<double> onEnd;
  const _ProgressBar(
      {required this.palette,
      required this.duration,
      required this.marks,
      required this.position,
      required this.onStart,
      required this.onPreview,
      required this.onEnd});

  static const double _overlay = 22;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: position,
      builder: (context, pos, _) {
        final t = pos.clamp(0.0, duration);
        return Column(
          children: [
            SizedBox(
              height: 48,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 6,
                      activeTrackColor: palette.accent,
                      inactiveTrackColor: palette.line,
                      thumbColor: palette.accent,
                      overlayColor: palette.accentWash,
                      thumbShape:
                          const RoundSliderThumbShape(enabledThumbRadius: 10),
                      overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: _overlay),
                      trackShape: const RoundedRectSliderTrackShape(),
                    ),
                    child: Semantics(
                      label: context.tr('ab.position'),
                      value: context.tr('audio.seekValue', {
                        'a': spokenTime(Duration(seconds: t.floor()), context.tr),
                        'b': spokenTime(Duration(seconds: duration.floor()), context.tr),
                      }),
                      child: Slider(
                        min: 0,
                        max: duration,
                        value: t,
                        onChangeStart: (_) => onStart(),
                        onChanged: onPreview,
                        onChangeEnd: onEnd,
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: CustomPaint(
                      size: const Size(double.infinity, 6),
                      painter: _Ticks(marks, palette.bar, _overlay),
                    ),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(formatTime(Duration(seconds: t.floor())),
                      style: _timeStyle(palette)),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                      '−${formatTime(Duration(seconds: (duration - t).floor()))}',
                      style: _timeStyle(palette)),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  static TextStyle _timeStyle(ReadingPalette p) => TextStyle(
      color: p.muted,
      fontSize: 14,
      fontFeatures: const [FontFeature.tabularFigures()]);
}

/// Small gaps in the bar where each paragraph starts.
class _Ticks extends CustomPainter {
  final List<double> marks;
  final Color color;
  final double inset;
  _Ticks(this.marks, this.color, this.inset);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width - inset * 2;
    final p = Paint()..color = color;
    for (final m in marks) {
      final x = inset + w * m;
      canvas.drawRect(
          Rect.fromCenter(
              center: Offset(x, size.height / 2), width: 2, height: 6),
          p);
    }
  }

  @override
  bool shouldRepaint(_Ticks o) => o.marks != marks || o.color != color;
}
