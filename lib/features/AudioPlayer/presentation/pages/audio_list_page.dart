import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/audio.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_event.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_state.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_player_page.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/widgets/audio_widgets.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

const Color _navy = Color.fromARGB(255, 1, 0, 54);

/// One category: artwork, Play all and Shuffle, then its numbered tracks.
class AudioListPage extends StatelessWidget {
  final CategoryEntity category;

  const AudioListPage({super.key, required this.category});

  void _openPlayer(BuildContext context, int index) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AudioPlayerPage(category: category, index: index),
      ),
    );
  }

  // The play event goes out before the player opens, so sound starts from the tap.
  void _playAll(BuildContext context) {
    final bloc = context.read<GlobalAudioPlayerBloc>();
    bloc.add(const SetShuffleMode(false));
    bloc.add(PlayAudio(category: category, index: 0, fresh: true));
    _openPlayer(context, 0);
  }

  void _shuffle(BuildContext context) {
    final bloc = context.read<GlobalAudioPlayerBloc>();
    final index = Random().nextInt(category.audios.length);
    bloc.add(const SetShuffleMode(true));
    bloc.add(PlayAudio(category: category, index: index, fresh: true));
    _openPlayer(context, index);
  }

  void _playTrack(BuildContext context, int index) {
    context
        .read<GlobalAudioPlayerBloc>()
        .add(PlayAudio(category: category, index: index));
    _openPlayer(context, index);
  }

  @override
  Widget build(BuildContext context) {
    final audios = category.audios;
    return Scaffold(
      appBar: GradientAppBar(title: category.name),
      body: GradientBackground(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Hero(
                      tag: 'category-image-${category.id}',
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: ArtworkImage(url: category.imageUrl),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr.plural('audio.tracks', category.audios.length),
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    const SizedBox(height: 12),
                    if (audios.isNotEmpty)
                      Row(
                        children: [
                          Expanded(
                            child: _BigButton(
                              icon: Icons.play_arrow_rounded,
                              label: context.tr('audio.playAll'),
                              filled: true,
                              onPressed: () => _playAll(context),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _BigButton(
                              icon: Icons.shuffle_rounded,
                              label: context.tr('audio.shuffle'),
                              filled: false,
                              onPressed: () => _shuffle(context),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
            if (audios.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      context.tr('audio.noTracksSoon'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 18),
                    ),
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: audios.length,
                itemBuilder: (context, index) => _TrackRow(
                  category: category,
                  index: index,
                  onTap: () => _playTrack(context, index),
                ),
              ),
            // Room to scroll the last track above the mini player.
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
      ),
    );
  }
}

class _BigButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onPressed;

  const _BigButton({
    required this.icon,
    required this.label,
    required this.filled,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 26),
        const SizedBox(width: 8),
        Flexible(
          child: Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        ),
      ],
    );
    return SizedBox(
      height: 56,
      child: filled
          ? FilledButton(
              onPressed: () {
                Haptics.tap();
                onPressed();
              },
              style: FilledButton.styleFrom(
                backgroundColor: audioAccent,
                foregroundColor: _navy,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: child,
            )
          : OutlinedButton(
              onPressed: () {
                Haptics.tap();
                onPressed();
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white70, width: 2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: child,
            ),
    );
  }
}

class _TrackRow extends StatelessWidget {
  final CategoryEntity category;
  final int index;
  final VoidCallback onTap;

  const _TrackRow(
      {required this.category, required this.index, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final AudioEntity audio = category.audios[index];
    return BlocBuilder<GlobalAudioPlayerBloc, GlobalAudioPlayerState>(
      // Position ticks do not change a row.
      buildWhen: (a, b) =>
          a.isCurrent(category, index) != b.isCurrent(category, index) ||
          (b.isCurrent(category, index) &&
              (a.isPlaying != b.isPlaying ||
                  a.isLoading != b.isLoading ||
                  a.hasError != b.hasError)),
      builder: (context, state) {
        final isCurrent = state.isCurrent(category, index);
        final color = isCurrent ? audioAccent : Colors.white;
        return Container(
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.white24)),
          ),
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 64),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 32,
                      child: Text(
                        '${index + 1}',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: color, fontSize: 16),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            audio.displayTitleIn(context.tr),
                            style: TextStyle(
                              color: color,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                          if (isCurrent || audio.hasLyrics)
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Wrap(
                                spacing: 12,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  if (isCurrent)
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Equalizer(
                                            playing: state.isPlaying &&
                                                !state.hasError),
                                        const SizedBox(width: 6),
                                        Text(
                                          nowPlayingLabel(
                                            tr: context.tr,
                                            isPlaying: state.isPlaying,
                                            isLoading: state.isLoading,
                                            hasError: state.hasError,
                                          ),
                                          style: TextStyle(
                                            color: color,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  if (audio.hasLyrics) const _LyricsTag(),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _LyricsTag extends StatelessWidget {
  const _LyricsTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white54),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(context.tr('audio.hasLyrics'),
          style: const TextStyle(color: Colors.white, fontSize: 14)),
    );
  }
}
