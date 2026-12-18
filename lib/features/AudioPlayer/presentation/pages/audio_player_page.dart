import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/audio.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_event.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_state.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/widgets/audio_widgets.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/widgets/player_controls.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// The three things the main panel can show.
enum PlayerView { image, lyrics, upNext }

const String errorMessage =
    "Couldn't play this track. Check your internet and try again.";
const String noLyricsMessage = 'No lyrics for this track';

/// Full player. Leaving it just keeps the audio playing: there is no dialog.
class AudioPlayerPage extends StatefulWidget {
  final CategoryEntity category;
  final int index;

  const AudioPlayerPage({
    super.key,
    required this.category,
    required this.index,
  });

  @override
  State<AudioPlayerPage> createState() => AudioPlayerPageState();
}

class AudioPlayerPageState extends State<AudioPlayerPage> {
  PlayerView _view = PlayerView.image;
  late final GlobalAudioPlayerBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = context.read<GlobalAudioPlayerBloc>();
    // Tells the bloc the full player is showing, which hides the mini player.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bloc.add(const SetPlayerPageOpen(true));
    });
  }

  @override
  void dispose() {
    // The bloc outlives this page: leaving brings the mini player back.
    if (!_bloc.isClosed) _bloc.add(const SetPlayerPageOpen(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GlobalAudioPlayerBloc, GlobalAudioPlayerState>(
      buildWhen: (a, b) =>
          a.currentCategory != b.currentCategory ||
          a.currentIndex != b.currentIndex ||
          a.isPlaying != b.isPlaying ||
          a.isLoading != b.isLoading ||
          a.hasError != b.hasError,
      builder: (context, state) {
        // Until the bloc has this category loaded, show the track that was tapped.
        final loaded = state.currentCategory?.id == widget.category.id;
        final category = loaded ? state.currentCategory! : widget.category;
        final index = loaded ? state.currentIndex : widget.index;
        final audio =
            category.audios[index.clamp(0, category.audios.length - 1)];
        final playing = loaded && state.isPlaying && !state.hasError;

        return Scaffold(
          appBar: GradientAppBar(title: context.tr('audio.playerTitle')),
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              Positioned.fill(child: _BlurredBackdrop(url: audio.imageUrl)),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final scale = MediaQuery.textScalerOf(context).scale(1.0);
                    // About this much height is taken by the rows around the panel.
                    final fixed = 400 * max(1.0, min(scale, 1.6));
                    final panelHeight = box.maxHeight - fixed;
                    final scrolls = panelHeight < 240;
                    final panel = _Panel(
                      view: _view,
                      audio: audio,
                      category: category,
                      index: index,
                      playing: playing,
                      state: state,
                    );
                    final body = Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                          child: ViewSwitch(
                            view: _view,
                            onChanged: (v) => setState(() => _view = v),
                          ),
                        ),
                        if (scrolls)
                          SizedBox(height: 300, child: panel)
                        else
                          Expanded(child: panel),
                        if (state.hasError && loaded) const _ErrorBanner(),
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: PlayerSeekBar(),
                        ),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                          child: PlayerControls(),
                        ),
                      ],
                    );
                    return scrolls ? SingleChildScrollView(child: body) : body;
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BlurredBackdrop extends StatelessWidget {
  final String url;
  const _BlurredBackdrop({required this.url});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (url.trim().isNotEmpty) ArtworkImage(url: url),
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(color: Colors.black.withAlpha(150)),
        ),
      ],
    );
  }
}

/// Image / Lyrics / Up next, with a pill that slides under the chosen one.
class ViewSwitch extends StatelessWidget {
  final PlayerView view;
  final ValueChanged<PlayerView> onChanged;

  const ViewSwitch({super.key, required this.view, required this.onChanged});

  static const _labelKeys = {
    PlayerView.image: 'audio.view.art',
    PlayerView.lyrics: 'audio.view.lyrics',
    PlayerView.upNext: 'audio.view.queue',
  };

  @override
  Widget build(BuildContext context) {
    const views = PlayerView.values;
    return Semantics(
      container: true,
      label: context.tr('audio.show'),
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white38),
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: Motion.duration(context, Motion.standard),
              curve: MotionCurves.standard,
              alignment: Alignment(-1.0 + view.index, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / views.length,
                heightFactor: 1,
                child: Container(
                  key: const ValueKey('view-pill'),
                  decoration: BoxDecoration(
                    color: audioAccent,
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final v in views)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: v == view,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(26),
                        onTap: () {
                          if (v != view) Haptics.select();
                          onChanged(v);
                        },
                        child: Center(
                          child: Text(
                            context.tr(_labelKeys[v]!),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: v == view
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: v == view
                                  ? const Color.fromARGB(255, 1, 0, 54)
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  final PlayerView view;
  final AudioEntity audio;
  final CategoryEntity category;
  final int index;
  final bool playing;
  final GlobalAudioPlayerState state;

  const _Panel({
    required this.view,
    required this.audio,
    required this.category,
    required this.index,
    required this.playing,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final child = switch (view) {
      PlayerView.image => _ImagePanel(
          key: const ValueKey('image'),
          audio: audio,
          category: category,
          playing: playing),
      PlayerView.lyrics =>
        LyricsPanel(key: const ValueKey('lyrics'), audio: audio),
      PlayerView.upNext => QueuePanel(
          key: const ValueKey('queue'),
          category: category,
          currentIndex: index),
    };
    return AnimatedSwitcher(
      duration: Motion.duration(context, Motion.standard),
      child: child,
    );
  }
}

class _ImagePanel extends StatelessWidget {
  final AudioEntity audio;
  final CategoryEntity category;
  final bool playing;

  const _ImagePanel(
      {super.key,
      required this.audio,
      required this.category,
      required this.playing});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                // A little smaller while paused, as on the website.
                child: AnimatedScale(
                  scale: playing ? 1.0 : 0.92,
                  duration: Motion.duration(context, Motion.emphasis),
                  curve: MotionCurves.standard,
                  child: Hero(
                    tag: 'category-image-${category.id}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: ArtworkImage(url: audio.imageUrl),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            audio.displayTitleIn(context.tr),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 2, 24, 4),
          child: Text(
            audio.category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
        ),
      ],
    );
  }
}

/// Lyrics at the reader's saved text size.
class LyricsPanel extends StatelessWidget {
  final AudioEntity audio;

  const LyricsPanel({super.key, required this.audio});

  static double _readerFontSize(BuildContext context) {
    try {
      return context
          .select<SettingsBloc, double>((b) => b.state.settings.fontSize);
    } catch (_) {
      return 20; // no settings available: the reader's default
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!audio.hasLyrics) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            context.tr('audio.noLyrics'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
        ),
      );
    }
    return Semantics(
      container: true,
      label: context.tr('audio.lyricsRegion'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        child: SizedBox(
          width: double.infinity,
          child: Text(
            audio.lyrics.trim(),
            style: TextStyle(
                color: Colors.white,
                fontSize: _readerFontSize(context),
                height: 1.8),
          ),
        ),
      ),
    );
  }
}

/// The queue: the category's tracks with the current one highlighted. Tap plays it.
class QueuePanel extends StatefulWidget {
  final CategoryEntity category;
  final int currentIndex;

  const QueuePanel(
      {super.key, required this.category, required this.currentIndex});

  @override
  State<QueuePanel> createState() => _QueuePanelState();
}

class _QueuePanelState extends State<QueuePanel> {
  static const double _rowHeight = 64;
  // Opens with the current track near the middle.
  late final ScrollController _controller = ScrollController(
      initialScrollOffset:
          max(0, widget.currentIndex * _rowHeight - 2 * _rowHeight));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<GlobalAudioPlayerBloc>();
    final audios = widget.category.audios;
    return BlocBuilder<GlobalAudioPlayerBloc, GlobalAudioPlayerState>(
      buildWhen: (a, b) =>
          a.isPlaying != b.isPlaying ||
          a.isLoading != b.isLoading ||
          a.hasError != b.hasError,
      builder: (context, state) {
        return Semantics(
          label: context.tr('audio.view.queue'),
          container: true,
          child: ListView.builder(
            controller: _controller,
            itemCount: audios.length,
            itemBuilder: (context, i) {
              final isCurrent = i == widget.currentIndex;
              final color = isCurrent ? audioAccent : Colors.white;
              return Container(
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: Colors.white24)),
                ),
                child: InkWell(
                  onTap: () =>
                      bloc.add(PlayAudio(category: widget.category, index: i)),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: _rowHeight),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 28,
                            child: Text('${i + 1}',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: color, fontSize: 16)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              audios[i].displayTitleIn(context.tr),
                              style: TextStyle(
                                  color: color,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                          if (isCurrent) ...[
                            const SizedBox(width: 8),
                            Equalizer(
                                playing: state.isPlaying && !state.hasError),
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
                                  fontWeight: FontWeight.w600),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white70, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              context.tr('audio.trackError'),
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 56,
            child: FilledButton(
              onPressed: () =>
                  context.read<GlobalAudioPlayerBloc>().add(RetryAudio()),
              style: FilledButton.styleFrom(
                backgroundColor: audioAccent,
                foregroundColor: const Color.fromARGB(255, 1, 0, 54),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(context.tr('common.tryAgain'),
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}
