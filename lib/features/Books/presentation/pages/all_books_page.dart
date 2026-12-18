import 'package:arjun_guruji/core/search/search.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/core/widgets/image_grid_view.dart';
import 'package:arjun_guruji/core/widgets/search_bar.dart';
import 'package:arjun_guruji/features/Books/presentation/bloc/books_bloc.dart';
import 'package:arjun_guruji/features/Books/presentation/open_book.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

class AllBooksPage extends StatefulWidget {
  const AllBooksPage({super.key});

  @override
  AllBooksPageState createState() => AllBooksPageState();
}

class AllBooksPageState extends State<AllBooksPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<BooksBloc>()..add(const FetchAllBooks()),
      child: Scaffold(
        appBar: GradientAppBar(
          title: context.tr('books.allTitle'),
        ),
        body: GradientBackground(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              children: [
                SearchBarWidget(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  hintText: context.tr('books.searchHint'),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      final bloc = context.read<BooksBloc>();
                      bloc.add(const FetchAllBooks());
                      await bloc.stream
                          .firstWhere(
                            (state) => state is BooksLoaded || state is Error,
                          )
                          .timeout(const Duration(seconds: 4),
                              onTimeout: () => const BooksState.initial());
                    },
                    child: BlocBuilder<BooksBloc, BooksState>(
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
                        } else if (state is BooksLoaded) {
                          final filteredBooks = searchTitles(
                              state.books, _searchQuery, (b) => b.title);
                          return ImageGridView(
                            items: filteredBooks,
                            getImageUrl: (book) => book.imageUrl,
                            getImageBytes: (book) => book.imageBytes,
                            getTitle: (book) => book.title,
                            getOnTap: (book) => () => openBook(context, book),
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
