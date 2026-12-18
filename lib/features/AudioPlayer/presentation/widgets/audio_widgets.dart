import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/core/i18n/tr.dart';

/// Accent used for the current track and for switched-on controls.
const Color audioAccent = Color(0xFFFFD54F);

/// Cover artwork. An empty address, or one that fails to load, shows a music note.
class ArtworkImage extends StatelessWidget {
  final String url;
  final BoxFit fit;
  final double? size;

  const ArtworkImage(
      {super.key, required this.url, this.fit = BoxFit.cover, this.size});

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      color: Colors.white12,
      alignment: Alignment.center,
      child: const Icon(Icons.music_note, color: Colors.white70, size: 36),
    );
    if (url.trim().isEmpty) return fallback;
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      width: size,
      height: size,
      placeholder: (context, url) => Container(color: Colors.white12),
      errorWidget: (context, url, error) => fallback,
    );
  }
}

/// Three bars that move while [playing]. Still when paused or when the phone
/// asks to reduce motion. Decorative: the words next to it carry the meaning.
class Equalizer extends StatefulWidget {
  final bool playing;
  final Color color;

  const Equalizer({super.key, required this.playing, this.color = audioAccent});

  @override
  State<Equalizer> createState() => _EqualizerState();
}

class _EqualizerState extends State<Equalizer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _update();
  }

  @override
  void didUpdateWidget(Equalizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
  }

  void _update() {
    final moving = widget.playing && !Motion.reduced(context);
    if (moving && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!moving && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 18,
        height: 18,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final still = !_controller.isAnimating;
            double h(double phase, double rest) {
              if (still) return rest;
              final t = (_controller.value + phase) % 1.0;
              return 0.25 + 0.75 * (t < 0.5 ? t * 2 : (1 - t) * 2);
            }

            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final bar in [h(0, 0.45), h(0.33, 0.8), h(0.66, 0.6)])
                  Container(
                    width: 4,
                    height: 18 * bar,
                    decoration: BoxDecoration(
                      color: widget.color,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// "Now playing" / "Paused" / "Loading" for the current track, in words.
String nowPlayingLabel(
    {required bool isPlaying,
    required bool isLoading,
    bool hasError = false,
    Tr tr = Tr.en}) {
  if (hasError) return tr('audio.couldntPlay');
  if (isLoading) return tr('audio.loading');
  return isPlaying ? tr('audio.nowPlaying') : tr('audio.paused');
}
