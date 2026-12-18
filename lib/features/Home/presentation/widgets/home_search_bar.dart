import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/features/Search/presentation/pages/search_page.dart';
import 'package:flutter/material.dart';

/// The Home search bar. It looks like a search box and opens the Search screen.
class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Semantics(
        button: true,
        label: 'Search books, audio, lyrics',
        excludeSemantics: true,
        child: Material(
          color: Colors.white.withAlpha((0.14 * 255).toInt()),
          shape: const StadiumBorder(side: BorderSide(color: Colors.white38)),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () {
              Haptics.tap();
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SearchPage()),
              );
            },
            child: const SizedBox(
              height: 56,
              child: Row(
                children: [
                  SizedBox(width: 16),
                  Icon(Icons.search_rounded, color: Colors.white, size: 26),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Search books, audio, lyrics…',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ),
                  SizedBox(width: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
