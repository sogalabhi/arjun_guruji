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
import 'package:flutter/rendering.dart';

class HomePageContent extends StatelessWidget {
  const HomePageContent({super.key});

  @override
  Widget build(BuildContext context) {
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

    // The page fills the screen: the tiles, search and Today card take what
    // they need and Guruji's photo grows into the rest. On a short screen or
    // with large text, the photo stays small and the page scrolls instead.
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final double scale = textScale < 1 ? 1.0 : textScale;
    // Three tiles a row; two when the phone's text is set large, so the
    // names still fit.
    final int columns = textScale > 1.3 ? 2 : 3;
    final double tileHeight = 76 + 22 * scale;

    final rows = <Widget>[
      for (var start = 0; start < menuItems.length; start += columns)
        SizedBox(
          height: tileHeight,
          child: Row(
            children: [
              for (var i = start; i < start + columns; i++)
                Expanded(
                  child: i < menuItems.length
                      ? AnimatedGridItem(
                          item: menuItems[i], index: i, columns: columns)
                      : const SizedBox(),
                ),
            ],
          ),
        ),
    ];

    return GradientBackground(
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: LayoutBuilder(
              builder: (context, viewport) => SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: viewport.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _MinHeight(
                            height: 68,
                            child: const _Header(),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                          child: TodayCard(),
                        ),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(16, 16, 16, 12),
                          child: HomeSearchBar(),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                          child: Column(children: rows),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Guruji's photo. It takes the height the rest of the page leaves, up to a
/// third of the screen. When that leaves only a small photo, his name sits to
/// its right (as on the website); a big photo stands alone, centred.
class _Header extends StatelessWidget {
  const _Header();

  static const _bigFrom = 140.0;

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height / 3;
    final photo = Image.asset(
      'assets/mainimg.png',
      fit: BoxFit.contain,
      semanticLabel: 'Sri Arjuna Avadhoota Guruji',
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: LayoutBuilder(
        builder: (context, box) {
          final height = box.maxHeight < maxHeight ? box.maxHeight : maxHeight;
          if (height >= _bigFrom) {
            return Center(child: SizedBox(height: height, child: photo));
          }
          return Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: height, width: height, child: photo),
              const SizedBox(width: 16),
              Flexible(
                child: SizedBox(
                  height: height,
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sri Arjuna\nAvadhoota Guruji',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                height: 1.3),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'SNSDS Trust · Mysuru',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 15),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Reports a fixed natural height, so the page knows the least room the
/// header needs while the header itself fills whatever it is given.
class _MinHeight extends SingleChildRenderObjectWidget {
  final double height;
  const _MinHeight({required this.height, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMinHeight(height);

  @override
  void updateRenderObject(BuildContext context, _RenderMinHeight renderObject) {
    renderObject.height = height;
  }
}

class _RenderMinHeight extends RenderProxyBox {
  _RenderMinHeight(this._height);

  double _height;
  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicHeight(double width) => _height;
  @override
  double computeMaxIntrinsicHeight(double width) => _height;
  @override
  double computeMinIntrinsicWidth(double height) => 0;
  @override
  double computeMaxIntrinsicWidth(double height) => 0;
}
