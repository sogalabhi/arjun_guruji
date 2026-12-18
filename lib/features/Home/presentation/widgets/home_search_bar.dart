import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/features/Search/presentation/pages/search_page.dart';
import 'package:flutter/material.dart';

/// The Home search bar. It looks like a search box and opens the Search screen.
class HomeSearchBar extends StatelessWidget {
  const HomeSearchBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Search books, audio, lyrics',
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Colors.white38),
        ),
        child: InkWell(
          customBorder:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onTap: () {
            Haptics.tap();
            Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SearchPage()),
            );
          },
          child: const SizedBox(
            height: 52,
            child: Row(
              children: [
                SizedBox(width: 16),
                Icon(Icons.search_rounded, color: Colors.white70, size: 22),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Search books, audio, lyrics…',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white70, fontSize: 17),
                  ),
                ),
                SizedBox(width: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
