import 'package:arjun_guruji/core/search/search.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/widgets/image_grid_view.dart';
import 'package:arjun_guruji/core/widgets/search_bar.dart';
import 'package:arjun_guruji/features/Astottaras/presentation/bloc/astottara_bloc.dart';
import 'package:arjun_guruji/features/Astottaras/presentation/open_astottara.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

class AllAstottaraPage extends StatefulWidget {
  const AllAstottaraPage({super.key});

  @override
  AllAstottaraPageState createState() => AllAstottaraPageState();
}

class AllAstottaraPageState extends State<AllAstottaraPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => sl<AstottarasBloc>()..add(const FetchAllAstottaras()),
      child: Scaffold(
        appBar: GradientAppBar(
          title: context.tr('astottara.title'),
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
                  hintText: context.tr('astottara.searchHint'),
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () async {
                      final bloc = context.read<AstottarasBloc>();
                      bloc.add(const FetchAllAstottaras());
                      await bloc.stream.firstWhere(
                        (state) => state is AstottarasLoaded || state is Error,
                      ).timeout(const Duration(seconds: 4), onTimeout: () => const AstottarasState.initial());
                    },
                    child: BlocBuilder<AstottarasBloc, AstottarasState>(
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
                        } else if (state is AstottarasLoaded) {
                          // A to Z when not searching, best matches first when searching.
                          final filteredAstottara = searchTitles(
                              [...state.astottaras]
                                ..sort((a, b) => a.title.compareTo(b.title)),
                              _searchQuery,
                              (a) => a.title);
                          return ImageGridView(
                            items: filteredAstottara,
                            getImageUrl: (astottara) => astottara.imageUrl,
                            getImageBytes: (astottara) => astottara.imageBytes,
                            getTitle: (astottara) => astottara.title,
                            getOnTap: (astottara) => astottara.content == null
                                ? null
                                : () => openAstottara(context, astottara),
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
