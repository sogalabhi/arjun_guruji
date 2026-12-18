import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/core/motion/page_transitions.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_event.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_state.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_player_page.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/audiobook_nav.dart';
import 'package:arjun_guruji/core/services/connectivity_service.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/audio.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/widgets/audio_widgets.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';
import 'package:arjun_guruji/core/i18n/tr.dart';

const Color _barColor = Color(0xFF212121);

/// Mini player pinned to the bottom of every screen. Slides up on first play,
/// slides away when stopped, and expands into the full player when tapped.
class GlobalNowPlayingOverlay extends StatefulWidget {
  const GlobalNowPlayingOverlay({super.key});

  @override
  State<GlobalNowPlayingOverlay> createState() =>
      _GlobalNowPlayingOverlayState();
}

class _GlobalNowPlayingOverlayState extends State<GlobalNowPlayingOverlay> {
  final GlobalKey _barKey = GlobalKey();
  // Last state that had a track, so the bar keeps its content while sliding out.
  GlobalAudioPlayerState? _lastWithTrack;
  bool _wasPlayerPageOpen = false;

  void _openPlayer(GlobalAudioPlayerState state) {
    final navContext = ConnectivityService.navigatorKey.currentContext;
    if (navContext == null || state.currentCategory == null) return;

    // An audiobook chapter opens its read-along screen, not the music player.
    final audio = state.currentAudio;
    if (audio != null && audio.isAudiobook) {
      openListen(navContext, state.currentCategory!.id.split(':').last,
          audio.chapter ?? 0);
      return;
    }

    final page = AudioPlayerPage(
      category: state.currentCategory!,
      index: state.currentIndex,
    );
    final box = _barKey.currentContext?.findRenderObject() as RenderBox?;
    final Route<void> route =
        box == null || !box.hasSize || Motion.reduced(context)
            ? MaterialPageRoute(builder: (_) => page)
            : ExpandRoute(
                builder: (_) => page,
                sourceRect: box.localToGlobal(Offset.zero) & box.size,
                sourceColor: _barColor,
              );
    Navigator.of(navContext, rootNavigator: true).push(route);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GlobalAudioPlayerBloc, GlobalAudioPlayerState>(
      // The position changes several times a second; only the progress line follows it.
      buildWhen: (a, b) =>
          a.copyWith(
              currentPosition: Duration.zero, totalDuration: Duration.zero) !=
          b.copyWith(
              currentPosition: Duration.zero, totalDuration: Duration.zero),
      builder: (context, state) {
        if (state.currentCategory != null) _lastWithTrack = state;
        final shown = _lastWithTrack;
        if (shown == null) return const SizedBox.shrink();

        final visible =
            state.currentCategory != null && !state.isPlayerPageOpen;
        // Hiding for, or returning from, the full player is instant: the
        // expanding page covers the bar, so a slide would show it twice.
        final instant = state.isPlayerPageOpen || _wasPlayerPageOpen;
        _wasPlayerPageOpen = state.isPlayerPageOpen;
        final duration =
            instant ? Duration.zero : Motion.duration(context, Motion.standard);

        return Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: IgnorePointer(
            ignoring: !visible,
            child: AnimatedSlide(
              offset: visible ? Offset.zero : const Offset(0, 1.5),
              duration: duration,
              curve: visible ? MotionCurves.standard : Curves.easeInCubic,
              child: AnimatedOpacity(
                opacity: visible ? 1 : 0,
                duration: duration,
                child: SafeArea(
                  top: false,
                  child: Material(
                    color: Colors.transparent,
                    child: GestureDetector(
                      onTap: () => _openPlayer(state),
                      child: Container(
                        key: _barKey,
                        margin: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: _barColor,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(
                                color: Colors.black45,
                                blurRadius: 10,
                                offset: Offset(0, 4))
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Stack(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
                                child: Row(
                                  children: [
                                    Expanded(child: _TrackInfo(state: shown)),
                                    _MiniButton(
                                      icon: shown.isPlaying && !shown.hasError
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      label: shown.hasError
                                          ? context.tr('common.tryAgain')
                                          : (shown.isPlaying
                                              ? context.tr('audio.pause')
                                              : context.tr('audio.play')),
                                      onPressed: () {
                                        Haptics.tap();
                                        final bloc = context
                                            .read<GlobalAudioPlayerBloc>();
                                        if (state.isPlaying &&
                                            !state.hasError) {
                                          bloc.add(PauseAudio());
                                        } else {
                                          bloc.add(ResumeAudio());
                                        }
                                      },
                                    ),
                                    _MiniButton(
                                      icon: Icons.close_rounded,
                                      label: context.tr('common.close'),
                                      onPressed: () => context
                                          .read<GlobalAudioPlayerBloc>()
                                          .add(StopAudio()),
                                    ),
                                  ],
                                ),
                              ),
                              const Positioned(
                                  top: 0,
                                  left: 0,
                                  right: 0,
                                  child: _MiniProgress()),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Status in words, then the category: "Playing · Arati".
String _statusLine(GlobalAudioPlayerState state, AudioEntity? audio, Tr tr) {
  if (state.hasError) return tr('audio.tapTryAgain');
  if (state.isLoading) return tr('audio.mini.loading');
  final status = state.isPlaying ? tr('audio.playing') : tr('audio.paused');
  final category = audio?.category ?? '';
  return category.isEmpty ? status : '$status · $category';
}

/// Thin line along the top edge showing how far the track has played.
class _MiniProgress extends StatelessWidget {
  const _MiniProgress();

  @override
  Widget build(BuildContext context) {
    return BlocSelector<GlobalAudioPlayerBloc, GlobalAudioPlayerState, double>(
      selector: (s) {
        final total = s.totalDuration.inMilliseconds;
        if (total <= 0) return 0;
        return (s.currentPosition.inMilliseconds / total).clamp(0.0, 1.0);
      },
      builder: (context, fraction) => ExcludeSemantics(
        child: SizedBox(
          height: 3,
          child: Stack(
            children: [
              const Positioned.fill(child: ColoredBox(color: Colors.white24)),
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: fraction,
                    child: const ColoredBox(
                        color: audioAccent, child: SizedBox.expand()),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Icon over a text label, at least 56 dp tall.
class _MiniButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _MiniButton(
      {required this.icon, required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64, minHeight: 56),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 28),
              Text(label,
                  style: const TextStyle(color: Colors.white, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Thumbnail and title; crossfades when the track changes.
class _TrackInfo extends StatelessWidget {
  final GlobalAudioPlayerState state;

  const _TrackInfo({required this.state});

  @override
  Widget build(BuildContext context) {
    final audio = state.currentAudio;
    return AnimatedSwitcher(
      duration: Motion.duration(context, Motion.standard),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, if (current != null) current],
      ),
      child: Row(
        key: ValueKey('${state.currentCategory?.id}/${state.currentIndex}'),
        children: [
          // Thumbnail
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: ArtworkImage(url: audio?.imageUrl ?? '', size: 44),
          ),

          const SizedBox(width: 12),

          // Title & Subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  audio?.displayTitleIn(context.tr) ?? context.tr('audio.untitled'),
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  _statusLine(state, audio, context.tr),
                  style:
                      const TextStyle(color: Color(0xFFE0E0E0), fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
