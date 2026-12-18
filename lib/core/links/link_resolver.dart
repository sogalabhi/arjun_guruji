import 'package:arjun_guruji/core/panchang/dates.dart' show validDate;

/// Where a link from an announcement or a push message should go.
///
/// Pure Dart: no Flutter, no Firebase, so it can be tested on its own.
sealed class LinkTarget {
  const LinkTarget();
}

/// Nothing to open (no link, or not a usable link).
class NoTarget extends LinkTarget {
  const NoTarget();
  @override
  bool operator ==(Object other) => other is NoTarget;
  @override
  int get hashCode => 0;
}

/// The Notifications page. Used by a push tap that has no link.
class NotificationsTarget extends LinkTarget {
  const NotificationsTarget();
  @override
  bool operator ==(Object other) => other is NotificationsTarget;
  @override
  int get hashCode => 1;
}

/// The Events screen.
class EventsTarget extends LinkTarget {
  const EventsTarget();
  @override
  bool operator ==(Object other) => other is EventsTarget;
  @override
  int get hashCode => 2;
}

/// One programme, by the website's link name (see web_slugs.dart) or its
/// Firestore id; when nothing matches, the Events screen opens instead.
class EventTarget extends LinkTarget {
  final String idOrSlug;
  const EventTarget(this.idOrSlug);
  @override
  bool operator ==(Object other) => other is EventTarget && other.idOrSlug == idOrSlug;
  @override
  int get hashCode => Object.hash(3, idOrSlug);
}

/// A festival or multi-day programme, by series name.
class SeriesTarget extends LinkTarget {
  final String name;
  const SeriesTarget(this.name);
  @override
  bool operator ==(Object other) => other is SeriesTarget && other.name == name;
  @override
  int get hashCode => Object.hash(4, name);
}

/// The photo gallery.
class GalleryTarget extends LinkTarget {
  const GalleryTarget();
  @override
  bool operator ==(Object other) => other is GalleryTarget;
  @override
  int get hashCode => 15;
}

/// The audio categories screen.
class AudioHomeTarget extends LinkTarget {
  const AudioHomeTarget();
  @override
  bool operator ==(Object other) => other is AudioHomeTarget;
  @override
  int get hashCode => 5;
}

/// One audio category.
class AudioCategoryTarget extends LinkTarget {
  final String categoryId;
  const AudioCategoryTarget(this.categoryId);
  @override
  bool operator ==(Object other) => other is AudioCategoryTarget && other.categoryId == categoryId;
  @override
  int get hashCode => Object.hash(6, categoryId);
}

/// One track inside a category.
class AudioTrackTarget extends LinkTarget {
  final String categoryId;
  final String trackId;
  const AudioTrackTarget(this.categoryId, this.trackId);
  @override
  bool operator ==(Object other) =>
      other is AudioTrackTarget && other.categoryId == categoryId && other.trackId == trackId;
  @override
  int get hashCode => Object.hash(7, categoryId, trackId);
}

/// The Search screen, with the box filled in ([query] may be empty).
class SearchTarget extends LinkTarget {
  final String query;
  const SearchTarget(this.query);
  @override
  bool operator ==(Object other) => other is SearchTarget && other.query == query;
  @override
  int get hashCode => Object.hash(9, query);
}

/// The audiobook shelf.
class AudiobooksTarget extends LinkTarget {
  const AudiobooksTarget();
  @override
  bool operator ==(Object other) => other is AudiobooksTarget;
  @override
  int get hashCode => 12;
}

/// One audiobook's page (its chapter list).
class AudiobookTarget extends LinkTarget {
  final String bookId;
  const AudiobookTarget(this.bookId);
  @override
  bool operator ==(Object other) => other is AudiobookTarget && other.bookId == bookId;
  @override
  int get hashCode => Object.hash(13, bookId);
}

/// One audiobook chapter's read-along screen, optionally opened [seconds] in (`?t=`).
class AudiobookChapterTarget extends LinkTarget {
  final String bookId;
  final int chapter;
  final int? seconds;
  const AudiobookChapterTarget(this.bookId, this.chapter, [this.seconds]);
  @override
  bool operator ==(Object other) =>
      other is AudiobookChapterTarget &&
      other.bookId == bookId &&
      other.chapter == chapter &&
      other.seconds == seconds;
  @override
  int get hashCode => Object.hash(14, bookId, chapter, seconds);
}

/// The Panchang page, for [date] ("YYYY-MM-DD") or today when [date] is null.
class PanchangTarget extends LinkTarget {
  final String? date;
  const PanchangTarget([this.date]);
  @override
  bool operator ==(Object other) => other is PanchangTarget && other.date == date;
  @override
  int get hashCode => Object.hash(10, date);
}

/// Anything else: open in the phone's browser or the matching app.
class ExternalTarget extends LinkTarget {
  final Uri uri;
  const ExternalTarget(this.uri);
  @override
  bool operator ==(Object other) => other is ExternalTarget && other.uri == uri;
  @override
  int get hashCode => Object.hash(8, uri);
}

/// Sites that can have `/events/...` or `/audio/...` paths of their own;
/// these are never treated as the app's website.
const _otherSites = [
  'youtube.com',
  'youtu.be',
  'facebook.com',
  'fb.com',
  'fb.watch',
  'instagram.com',
  'whatsapp.com',
  'wa.me',
  'twitter.com',
  'x.com',
  't.me',
];

bool _isOtherSite(String host) {
  final h = host.toLowerCase();
  return _otherSites.any((s) => h == s || h.endsWith('.$s'));
}

/// Maps `onTapLink` / the FCM `link` value to somewhere in the app, or to an
/// external URL.
///
///  * `/events`                          -> Events screen
///  * `/events/<id-or-slug>`             -> that programme
///  * `/events/series/<name>`            -> that series
///  * `/notices`                         -> Notifications page
///  * `/audio`                           -> audio categories
///  * `/audio/<categoryId>`              -> that category
///  * `/audio/<categoryId>/<trackId>`    -> that track
///  * `/search` or `/search?q=<words>`   -> Search, with the box filled in
///  * `/audiobooks`                      -> audiobook shelf
///  * `/audiobooks/<bookId>`             -> that audiobook
///  * `/audiobooks/<bookId>/<chapter>`   -> that chapter's read-along (`?t=` seconds)
///  * `/panchang` or `/panchang?date=YYYY-MM-DD` -> Panchang (an unreadable date means today)
///
/// These work for the website address, for any other host (except well-known
/// sites such as YouTube) and for bare paths like `/events/abc`.
/// Everything else with a scheme becomes [ExternalTarget]. An empty or
/// unreadable link is [NoTarget].
LinkTarget resolveLink(String? link) {
  final raw = link?.trim() ?? '';
  if (raw.isEmpty) return const NoTarget();

  Uri uri;
  try {
    uri = Uri.parse(raw);
  } on FormatException {
    return const NoTarget();
  }

  final hasScheme = uri.hasScheme;
  final isWeb = uri.scheme == 'http' || uri.scheme == 'https';

  if (hasScheme && !isWeb) {
    // mailto:, tel:, upi:, instagram: ... go to the phone.
    return ExternalTarget(uri);
  }
  if (isWeb && uri.host.isEmpty) return const NoTarget();
  if (isWeb && _isOtherSite(uri.host)) return ExternalTarget(uri);

  // A bare "events/abc" (no leading slash, no host) is read as a path too.
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (!hasScheme && uri.host.isEmpty && segments.isEmpty) return const NoTarget();

  final inApp = _resolvePath(segments, uri);
  if (inApp != null) return inApp;

  if (isWeb) return ExternalTarget(uri);

  // "www.example.com/page" typed without https://.
  if (!hasScheme && !raw.startsWith('/') && segments.first.contains('.')) {
    try {
      return ExternalTarget(Uri.parse('https://$raw'));
    } on FormatException {
      return const NoTarget();
    }
  }
  return const NoTarget();
}

LinkTarget? _resolvePath(List<String> segments, Uri uri) {
  if (segments.isEmpty) return null;
  final first = segments.first.toLowerCase();

  if (first == 'events') {
    if (segments.length == 1) return const EventsTarget();
    if (segments[1].toLowerCase() == 'series') {
      if (segments.length >= 3) {
        return SeriesTarget(segments.sublist(2).join('/'));
      }
      return const EventsTarget();
    }
    return EventTarget(segments[1]);
  }

  if (first == 'notices') return const NotificationsTarget();

  if (first == 'panchang') {
    final date = (uri.queryParameters['date'] ?? '').trim();
    return PanchangTarget(validDate(date) ? date : null);
  }

  if (first == 'gallery') return const GalleryTarget();

  if (first == 'search') return SearchTarget((uri.queryParameters['q'] ?? '').trim());

  if (first == 'audiobooks') {
    if (segments.length == 1) return const AudiobooksTarget();
    if (segments.length == 2) return AudiobookTarget(segments[1].toLowerCase());
    final chapter = int.tryParse(segments[2]);
    if (chapter == null || chapter < 0) return AudiobookTarget(segments[1].toLowerCase());
    final t = int.tryParse(uri.queryParameters['t'] ?? '');
    return AudiobookChapterTarget(segments[1].toLowerCase(), chapter, t != null && t >= 0 ? t : null);
  }

  if (first == 'audio') {
    if (segments.length == 1) return const AudioHomeTarget();
    if (segments.length == 2) return AudioCategoryTarget(segments[1]);
    return AudioTrackTarget(segments[1], segments[2]);
  }
  return null;
}

/// What a push tap should do, given the message's `data` map:
/// its `link` if it has a usable one, otherwise the Notifications page.
LinkTarget resolvePushTap(Map<String, dynamic>? data) {
  final link = data?['link'];
  final target = resolveLink(link is String ? link : null);
  return target is NoTarget ? const NotificationsTarget() : target;
}
