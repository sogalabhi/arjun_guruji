import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// One thing the Search screen can find and open: a book, an astottara, an
/// audio track, a lyric...
class SearchEntry {
  /// Unique across all sources.
  final String key;

  /// What is searched and shown.
  final String title;

  /// Shown under the title: "Book", "Audio · Arati".
  final String section;

  /// Small icon next to [section].
  final IconData icon;

  final String imageUrl;
  final Uint8List? imageBytes;

  /// Opens the item in the app's existing screen.
  final void Function(BuildContext context) open;

  const SearchEntry({
    required this.key,
    required this.title,
    required this.section,
    required this.icon,
    required this.open,
    this.imageUrl = '',
    this.imageBytes,
  });
}

/// Where search entries come from. Each source loads on its own, so one that
/// fails (audio, offline) does not hide the others.
///
/// To make something searchable, add a [SearchSource] to the list in
/// `defaultSearchSources()` (data/search_sources.dart).
class SearchSource {
  /// Short, stable name.
  final String id;

  /// Plain name for messages: "Could not load audio."
  final String label;

  /// What is already on the phone, or null if this source has no cache. Shown
  /// at once, so search works offline.
  final List<SearchEntry>? Function()? cached;

  /// Loads the current entries. Throws when it cannot.
  final Future<List<SearchEntry>> Function() load;

  /// Whether to load again when [cached] had entries. Off for sources whose
  /// load is heavy and which their own screen refreshes anyway.
  final bool refreshWhenCached;

  const SearchSource({
    required this.id,
    required this.label,
    required this.load,
    this.cached,
    this.refreshWhenCached = true,
  });
}
