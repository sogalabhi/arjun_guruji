import 'package:arjun_guruji/core/search/search.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/features/Lyrics/domain/lyrics_category_image.dart';
import 'package:arjun_guruji/features/Lyrics/presentation/bloc/lyrics_bloc.dart';
import 'package:arjun_guruji/features/Lyrics/presentation/open_lyric.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

class LyricsListPage extends StatefulWidget {
  final String category;
  const LyricsListPage({super.key, required this.category});

  @override
  LyricsListPageState createState() => LyricsListPageState();
}

class LyricsListPageState extends State<LyricsListPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<LyricsBloc>()..add(const LyricsEvent.fetchAllLyrics()),
      child: Scaffold(
        appBar: GradientAppBar(
          title: context.tr('nav.lyrics'),
        ),
        body: GradientBackground(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: context.tr('lyrics.searchHint'),
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    prefixIcon: Icon(Icons.search, color: Colors.grey[400]),
                    filled: true,
                    fillColor: Colors.white.withAlpha((0.1 * 255).toInt()),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30.0),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  style: const TextStyle(color: Colors.white),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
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
                          return Center(
                            child: Shimmer.fromColors(
                              baseColor: Colors.grey[300]!,
                              highlightColor: Colors.grey[100]!,
                              child: Container(
                                width: double.infinity,
                                height: 60,
                                margin: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          );
                        } else if (state is LyricsLoaded) {
                          final filteredLyrics = searchTitles(
                              state.lyrics
                                  .where((lyrics) =>
                                      lyrics.category.toLowerCase() ==
                                      widget.category.toLowerCase())
                                  .toList(),
                              _searchQuery,
                              (lyrics) => lyrics.title);

                          return ListView.separated(
                            itemCount: filteredLyrics.length,
                            separatorBuilder: (context, index) => const Divider(),
                            itemBuilder: (context, index) {
                              final data = filteredLyrics[index];
                              return ListTile(
                                leading: Image.network(
                                  lyricsCategoryImage(data.category),
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      const SizedBox(width: 48, height: 48),
                                ),
                                title: Text(
                                  data.title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                onTap: () => openLyric(context, data),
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
                                  context.tr('common.noData'),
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
