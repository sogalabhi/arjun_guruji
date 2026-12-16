import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_list_page.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/widgets/audio_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/audio_bloc.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';

class AudioCategoriesPage extends StatelessWidget {
  const AudioCategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GradientAppBar(
        title: 'Audio Categories',
      ),
      body: BlocProvider(
        create: (context) => sl<AudioBloc>()..add(const FetchAllAudio()),
        child: GradientBackground(
          child: Column(
            children: [
              const SizedBox(
                height: 16.0,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(32.0),
                  child: BlocBuilder<AudioBloc, AudioState>(
                    builder: (context, state) {
                      if (state is Loading) {
                        return const Center(child: CircularProgressIndicator());
                      } else if (state is AudioLoaded) {
                        final categories = state.audios;
                        if (categories.isEmpty) {
                          return _AudioMessage(
                            title: 'No audio yet',
                            message:
                                'Audio needs an internet connection. Check your internet and try again.',
                            onRetry: () => context
                                .read<AudioBloc>()
                                .add(const FetchAllAudio()),
                          );
                        }
                        return GridView.builder(
                          // Room to scroll the last tiles above the mini player.
                          padding: const EdgeInsets.only(bottom: 96),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 1.0,
                          ),
                          itemCount: categories.length,
                          itemBuilder: (context, index) {
                            final category = categories[index];
                            return Semantics(
                              button: true,
                              label:
                                  '${category.name}, ${category.trackCountLabel}',
                              excludeSemantics: true,
                              child: GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          AudioListPage(category: category),
                                    ),
                                  );
                                },
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    boxShadow: const [
                                      BoxShadow(
                                          color: Colors.black26,
                                          blurRadius: 5,
                                          offset: Offset(2, 2))
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        Hero(
                                          tag: 'category-image-${category.id}',
                                          child: ArtworkImage(
                                              url: category.imageUrl),
                                        ),
                                        Container(
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Colors.black.withAlpha(
                                                    (0.6 * 255).toInt()),
                                                Colors.transparent
                                              ],
                                              begin: Alignment.bottomCenter,
                                              end: Alignment.topCenter,
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          bottom: 10,
                                          left: 10,
                                          right: 10,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                category.name,
                                                style: const TextStyle(
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                              ),
                                              Text(
                                                category.trackCountLabel,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  color: Colors.white,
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
                      } else if (state is Error) {
                        return _AudioMessage(
                          title: state.message,
                          message:
                              'Audio is online-only. Connect to the internet to load tracks.',
                          onRetry: () => context
                              .read<AudioBloc>()
                              .add(const FetchAllAudio()),
                        );
                      } else {
                        return const Center(
                            child: Text('Something went wrong!',
                                style: TextStyle(color: Colors.white)));
                      }
                    },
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

/// Offline / empty message with a large Try again button.
class _AudioMessage extends StatelessWidget {
  final String title;
  final String message;
  final VoidCallback onRetry;

  const _AudioMessage({
    required this.title,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 72, color: Colors.white70),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(fontSize: 16, color: Colors.white),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 56,
              child: FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color.fromARGB(255, 1, 0, 54),
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                ),
                child: const Text('Try again',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
