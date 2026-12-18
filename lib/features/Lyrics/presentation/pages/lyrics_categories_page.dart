import 'package:arjun_guruji/core/search/search.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/core/widgets/search_bar.dart';
import 'package:arjun_guruji/features/Lyrics/domain/entity/lyrics.dart';
import 'package:arjun_guruji/features/Lyrics/domain/lyrics_category_image.dart';
import 'package:arjun_guruji/features/Lyrics/presentation/open_lyric.dart';
import 'package:arjun_guruji/features/Lyrics/presentation/bloc/lyrics_bloc.dart';
import 'package:arjun_guruji/features/Lyrics/presentation/pages/lyrics_listview_page.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

class AllLyricsPage extends StatefulWidget {
  const AllLyricsPage({super.key});

  @override
  AllLyricsPageState createState() => AllLyricsPageState();
}

class AllLyricsPageState extends State<AllLyricsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool get _searching => _searchQuery.trim().isNotEmpty;

  /// Every song whose title matches, from every category, best matches first.
  Widget _allLyricsResults(BuildContext context, List<Lyrics> all) {
    final found = searchTitles(all, _searchQuery, (l) => l.title);
    if (found.isEmpty) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            context.tr('search.nothingFound'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
        ),
      );
    }
    return ListView.separated(
      itemCount: found.length,
      separatorBuilder: (context, index) => const Divider(),
      itemBuilder: (context, index) {
        final data = found[index];
        return ListTile(
          minVerticalPadding: 8,
          leading: Image.network(
            lyricsCategoryImage(data.category),
            width: 48,
            height: 48,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox(width: 48, height: 48),
          ),
          title: Text(
            data.title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          subtitle: Text(
            data.category,
            style: const TextStyle(fontSize: 14, color: Colors.white70),
          ),
          onTap: () => openLyric(context, data),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<LyricsBloc>()..add(const LyricsEvent.fetchAllLyrics()),
      child: Scaffold(
        appBar: GradientAppBar(
          title: context.tr('lyrics.categories'),
        ),
        body: GradientBackground(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                SearchBarWidget(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchQuery = value),
                  hintText: context.tr('lyrics.search'),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      final bloc = context.read<LyricsBloc>();
                      bloc.add(const LyricsEvent.fetchAllLyrics());
                      await bloc.stream.firstWhere(
                        (state) => state is LyricsLoaded || state is Error,
                      ).timeout(const Duration(seconds: 4), onTimeout: () => const LyricsState.initial());
                    },
                    child: BlocBuilder<LyricsBloc, LyricsState>(
                      builder: (context, state) {
                        if (state is Loading) {
                          return GridView.builder(
                            itemCount: 6,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 0.7,
                            ),
                            itemBuilder: (context, index) {
                              return Shimmer.fromColors(
                                baseColor: Colors.grey[300]!,
                                highlightColor: Colors.grey[100]!,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              );
                            },
                          );
                        } else if (state is LyricsLoaded && _searching) {
                          return _allLyricsResults(context, state.lyrics);
                        } else if (state is LyricsLoaded) {
                          final filteredLyrics = state.lyrics
                              .map((e) => e.category)
                              .toSet()
                              .toList()
                            ..sort((a, b) => a.compareTo(b));
                          return GridView.builder(
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 10,
                              childAspectRatio: 0.7,
                            ),
                            itemCount: filteredLyrics.length,
                            itemBuilder: (context, index) {
                              final category = filteredLyrics[index];
                              return InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => LyricsListPage(
                                        category: category,
                                      ),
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
                                        Image.network(
                                          lyricsCategoryImage(category),
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              const ColoredBox(
                                                  color: Color(0xFF332FFF)),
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
                                          child: Text(
                                            category,
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          );
                        } else if (state is Error) {
                          return SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            child: SizedBox(
                              height: 400,
                              child: Center(
                                child: Text(
                                  context.tr('common.loadError'),
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                            ),
                          );
                        } else {
                          return SingleChildScrollView(
                            physics: AlwaysScrollableScrollPhysics(),
                            child: SizedBox(
                              height: 400,
                              child: Center(
                                child: Text(
                                  context.tr('lyrics.noCategories'),
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ),
                            ),
                          );
                        }
                      },
                    ),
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
