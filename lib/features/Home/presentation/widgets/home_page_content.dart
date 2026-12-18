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
import 'package:arjun_guruji/features/Lyrics/presentation/pages/lyrics_categories_page.dart';
import 'package:flutter/material.dart';


class HomePageContent extends StatelessWidget {
  const HomePageContent({super.key});

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final double screenHeight = MediaQuery.of(context).size.height;
    final int columns = screenWidth < 600 ? 2 : 4;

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

    return GradientBackground(
      child: SafeArea(
        child: Column(
          children: [
            // The header scrolls by itself if big text makes it taller than
            // about half the screen, so the tiles below always stay reachable.
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: screenHeight * 0.55),
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    Center(
                      child: Image.asset(
                        "assets/mainimg.png",
                        height: screenHeight / 5,
                        width: screenWidth / 1.4,
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const HomeSearchBar(),
                    const SizedBox(height: 12),
                    const TodayCard(),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 60),
                child: GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: 5,
                    mainAxisSpacing: 5,
                    childAspectRatio: 1,
                  ),
                  itemCount: menuItems.length,
                  itemBuilder: (context, index) {
                    final item = menuItems[index];

                    return AnimatedGridItem(
                      item: item,
                      index: index,
                      columns: columns,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
