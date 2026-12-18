import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/Astottaras/presentation/pages/all_astottara_page.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_categories_page.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/pages/audiobooks_page.dart';
import 'package:arjun_guruji/features/Books/presentation/pages/all_books_page.dart';
import 'package:arjun_guruji/features/Contact/presentation/pages/contact_page.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/events_page.dart';
import 'package:arjun_guruji/features/Gallery/presentation/pages/gallery_page.dart';
import 'package:arjun_guruji/features/Home/presentation/widgets/animated_grid_item.dart';
import 'package:arjun_guruji/features/Home/presentation/widgets/home_search_bar.dart';
import 'package:arjun_guruji/features/Home/presentation/widgets/today_card.dart';
import 'package:arjun_guruji/features/Panchang/presentation/pages/panchang_page.dart';
import 'package:arjun_guruji/features/Lyrics/presentation/pages/lyrics_categories_page.dart';
import 'package:flutter/material.dart';

class HomePageContent extends StatelessWidget {
  const HomePageContent({super.key});

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;

    final List<Map<String, dynamic>> menuItems = [
      {
        "title": "Books",
        "subtitle": "Books",
        "imagePath": 'assets/mainbook.png',
        "page": const AllBooksPage(),
      },
      {
        "title": "Audiobooks",
        "subtitle": "Audiobooks",
        "imagePath": 'assets/mainaudiobook.png',
        "page": const AudiobooksPage(),
      },
      {
        "title": "Astottara",
        "subtitle": "Astottara",
        "imagePath": 'assets/mainastottaras.png',
        "page": const AllAstottaraPage(),
      },
      {
        "title": "Audio",
        "subtitle": "Audio",
        "imagePath": 'assets/mainaudio.png',
        "page": const AudioCategoriesPage(),
      },
      {
        "title": "Lyrics",
        "subtitle": "Lyrics",
        "imagePath": 'assets/mainlyrics.png',
        "page": const AllLyricsPage(),
      },
      {
        "title": "Events",
        "subtitle": "Events",
        "imagePath": 'assets/maincalendar.png',
        "page": const EventsPage(),
      },
      {
        "title": "Panchang",
        "subtitle": "Panchang",
        "imagePath": 'assets/mainpanchang.png',
        "page": const PanchangPage(),
      },
      {
        "title": "Gallery",
        "subtitle": "Gallery",
        "imagePath": 'assets/maingallery.png',
        "page": const GalleryPage(),
      },
      {
        "title": "Contact",
        "subtitle": "Contact",
        "imagePath": 'assets/mainlinks.png',
        "page": const ContactPage(),
      },
    ];

    // One scroll for the whole page, laid out like the website's Home:
    // photo and name, the Today card, search, then the tiles.
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    // Three tiles a row on phones (four on wide screens); two when the
    // phone's text is set large, so the names still fit.
    final int columns = screenWidth >= 600 ? 4 : (textScale > 1.3 ? 2 : 3);
    final double tileHeight = 76 + 22 * (textScale < 1 ? 1.0 : textScale);
    return GradientBackground(
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  sliver: SliverList.list(
                    children: const [
                      _Header(),
                      SizedBox(height: 16),
                      TodayCard(),
                      SizedBox(height: 16),
                      HomeSearchBar(),
                      SizedBox(height: 12),
                    ],
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                  // A Wrap rather than a grid, so a short last row sits in
                  // the middle instead of leaving a gap on the right.
                  sliver: SliverToBoxAdapter(
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth / columns;
                        return Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            for (var i = 0; i < menuItems.length; i++)
                              SizedBox(
                                width: width,
                                height: tileHeight,
                                child: AnimatedGridItem(
                                  item: menuItems[i],
                                  index: i,
                                  columns: columns,
                                ),
                              ),
                          ],
                        );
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

/// Guruji's photo and name, as at the top of the website's Home.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white30, width: 2),
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/mainimg.png',
              fit: BoxFit.cover,
              semanticLabel: 'Sri Arjuna Avadhoota Guruji',
            ),
          ),
        ),
        const SizedBox(width: 16),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Text(
                  'Sri Arjuna\nAvadhoota Guruji',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      height: 1.3),
                ),
              ),
              SizedBox(height: 6),
              Text(
                'SNSDS Trust · Mysuru',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
