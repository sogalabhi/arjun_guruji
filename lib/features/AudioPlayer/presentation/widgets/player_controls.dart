import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/queue_rules.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_event.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_state.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/widgets/audio_widgets.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

const Color _navy = Color.fromARGB(255, 1, 0, 54);

/// Seek bar with elapsed and total time, and Back 10 s / Forward 10 s.
class PlayerSeekBar extends StatefulWidget {
  const PlayerSeekBar({super.key});

  @override
  State<PlayerSeekBar> createState() => _PlayerSeekBarState();
}

class _PlayerSeekBarState extends State<PlayerSeekBar> {
  double? _drag; // milliseconds while the thumb is held

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GlobalAudioPlayerBloc>();
    return BlocBuilder<GlobalAudioPlayerBloc, GlobalAudioPlayerState>(
      buildWhen: (a, b) =>
          a.currentPosition != b.currentPosition ||
          a.totalDuration != b.totalDuration ||
          a.hasError != b.hasError,
      builder: (context, state) {
        final total = state.totalDuration.inMilliseconds.toDouble();
        final known = total > 0;
        final position = _drag ??
            state.currentPosition.inMilliseconds
                .toDouble()
                .clamp(0, known ? total : 1);
        final shown = Duration(milliseconds: position.round());
        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: Colors.white,
                inactiveTrackColor: Colors.white30,
                thumbColor: Colors.white,
                overlayColor: Colors.white24,
                disabledActiveTrackColor: Colors.white54,
                disabledInactiveTrackColor: Colors.white24,
                disabledThumbColor: Colors.white54,
              ),
              child: Slider(
                min: 0,
                max: known ? total : 1,
                value: known ? position.toDouble() : 0,
                semanticFormatterCallback: (v) => context.tr('audio.seekValue', {
                  'a': spokenTime(Duration(milliseconds: v.round()), context.tr),
                  'b': spokenTime(state.totalDuration, context.tr),
                }),
                onChanged: known ? (v) => setState(() => _drag = v) : null,
                onChangeEnd: known
                    ? (v) {
                        bloc.add(SeekAudio(Duration(milliseconds: v.round())));
                        setState(() => _drag = null);
                      }
                    : null,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(formatTime(shown),
                      style:
                          const TextStyle(color: Colors.white, fontSize: 16)),
                  Text(formatTime(state.totalDuration),
                      style:
                          const TextStyle(color: Colors.white, fontSize: 16)),
                ],
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: 4,
                children: [
                  _SkipButton(
                    label: context.tr('audio.backSkip'),
                    icon: Icons.replay_10_rounded,
                    onPressed: () => bloc.add(SkipAudio(-skipInterval)),
                  ),
                  _SkipButton(
                    label: context.tr('audio.forwardSkip'),
                    icon: Icons.forward_10_rounded,
                    iconAfter: true,
                    onPressed: () => bloc.add(const SkipAudio(skipInterval)),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SkipButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool iconAfter;
  final VoidCallback onPressed;

  const _SkipButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.iconAfter = false,
  });

  @override
  Widget build(BuildContext context) {
    final text = Text(label,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600));
    final iconWidget = Icon(icon, size: 24);
    return OutlinedButton(
      onPressed: () {
        Haptics.tap();
        onPressed();
      },
      style: OutlinedButton.styleFrom(
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        side: const BorderSide(color: Colors.white54, width: 2),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: iconAfter
            ? [text, const SizedBox(width: 6), iconWidget]
            : [iconWidget, const SizedBox(width: 6), text],
      ),
    );
  }
}

/// Previous, Play/Pause, Next, then the Shuffle and Repeat toggles.
/// Every control has a visible text label.
class PlayerControls extends StatelessWidget {
  const PlayerControls({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GlobalAudioPlayerBloc>();
    return BlocBuilder<GlobalAudioPlayerBloc, GlobalAudioPlayerState>(
      buildWhen: (a, b) =>
          a.isPlaying != b.isPlaying ||
          a.isLoading != b.isLoading ||
          a.hasError != b.hasError ||
          a.isShuffleEnabled != b.isShuffleEnabled ||
          a.repeatMode != b.repeatMode,
      builder: (context, state) {
        final playing = state.isPlaying && !state.hasError;
        final playLabel = state.hasError
            ? context.tr('common.tryAgain')
            : (playing ? context.tr('audio.pause') : context.tr('audio.play'));
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: _SideButton(
                    icon: Icons.skip_previous_rounded,
                    label: context.tr('audio.previous'),
                    onPressed: () => bloc.add(PlayPreviousAudio()),
                  ),
                ),
                Expanded(
                  child: _PlayButton(
                    label: playLabel,
                    playing: playing,
                    loading: state.isLoading && !state.hasError,
                    onPressed: () =>
                        bloc.add(playing ? PauseAudio() : ResumeAudio()),
                  ),
                ),
                Expanded(
                  child: _SideButton(
                    icon: Icons.skip_next_rounded,
                    label: context.tr('audio.next'),
                    onPressed: () => bloc.add(PlayNextAudio()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: _TogglePill(
                    icon: Icons.shuffle_rounded,
                    label: context.tr('audio.shuffleState', {
                      'state': context.tr(state.isShuffleEnabled ? 'common.on' : 'common.off'),
                    }),
                    on: state.isShuffleEnabled,
                    onPressed: () => bloc.add(ToggleShuffleMode()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TogglePill(
                    icon: state.repeatMode == AudioRepeat.one
                        ? Icons.repeat_one_rounded
                        : Icons.repeat_rounded,
                    label: context.tr('audio.repeatState', {
                      'state': repeatLabel(state.repeatMode, context.tr),
                    }),
                    on: state.repeatMode != AudioRepeat.off,
                    onPressed: () => bloc.add(ToggleLoopMode()),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _SideButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _SideButton(
      {required this.icon, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Haptics.tap();
          onPressed();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72, minWidth: 64),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 36, color: Colors.white),
              Text(label,
                  style: const TextStyle(color: Colors.white, fontSize: 16)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Large Play/Pause. A ring turns round it while loading, and it stays tappable.
class _PlayButton extends StatelessWidget {
  final String label;
  final bool playing;
  final bool loading;
  final VoidCallback onPressed;

  const _PlayButton({
    required this.label,
    required this.playing,
    required this.loading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Haptics.tap();
          onPressed();
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 76,
              height: 76,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(
                        color: audioAccent, shape: BoxShape.circle),
                    child: AnimatedSwitcher(
                      duration: Motion.duration(context, Motion.quick),
                      child: Icon(
                        playing
                            ? Icons.pause_rounded
                            : Icons.play_arrow_rounded,
                        key: ValueKey(playing),
                        size: 44,
                        color: _navy,
                      ),
                    ),
                  ),
                  if (loading)
                    const IgnorePointer(
                      child: SizedBox(
                        width: 76,
                        height: 76,
                        child: CircularProgressIndicator(
                          strokeWidth: 4,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Text(label,
                style: const TextStyle(color: Colors.white, fontSize: 16)),
          ],
        ),
      ),
    );
  }
}

/// Shuffle / Repeat: state in words ("On", "Off", "All", "One") and in colour.
class _TogglePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool on;
  final VoidCallback onPressed;

  const _TogglePill({
    required this.icon,
    required this.label,
    required this.on,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final fg = on ? _navy : Colors.white;
    return Semantics(
      button: true,
      toggled: on,
      child: Material(
        color: on ? audioAccent : Colors.transparent,
        shape: StadiumBorder(
            side:
                BorderSide(color: on ? audioAccent : Colors.white54, width: 2)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            Haptics.select();
            onPressed();
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: fg),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: fg, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
