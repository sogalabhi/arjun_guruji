import 'dart:async';

import 'package:arjun_guruji/core/links/link_resolver.dart';
import 'package:arjun_guruji/core/links/web_slugs.dart';
import 'package:arjun_guruji/core/services/connectivity_service.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/usecases/audio_usecase.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_event.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_categories_page.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_list_page.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/pages/audio_player_page.dart';
import 'package:arjun_guruji/core/usecases/usecase.dart';
import 'package:arjun_guruji/features/Audiobooks/data/audiobook_catalog.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook_progress.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/book_links.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/pages/audiobook_page.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/pages/audiobooks_page.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/pages/listen_page.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/domain/repository/events_repository.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/event_details_page.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/events_page.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/series_page.dart';
import 'package:arjun_guruji/features/Gallery/presentation/pages/gallery_page.dart';
import 'package:arjun_guruji/features/Notifications/data/notification_seen_store.dart';
import 'package:arjun_guruji/features/Panchang/presentation/pages/panchang_page.dart';
import 'package:arjun_guruji/features/Search/presentation/pages/search_page.dart';
import 'package:arjun_guruji/features/Notifications/domain/notification.dart';
import 'package:arjun_guruji/features/Notifications/presentation/pages/notifications_page.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// Loads the programmes, or null if that failed.
typedef EventsLoader = Future<List<EventEntity>?> Function();

/// Loads the audio categories, or null if that failed.
typedef AudioLoader = Future<List<CategoryEntity>?> Function();

/// Opens [uri] outside the app. False if nothing could open it.
typedef UrlOpener = Future<bool> Function(Uri uri);

/// Starts playing track [index] of [category].
typedef TrackPlayer = void Function(BuildContext context, CategoryEntity category, int index);

/// The one place that turns a link (from an announcement, the Home popup or a
/// push message tap) into a screen. Uses the app's navigator key.
class AppLinkNavigator {
  final GlobalKey<NavigatorState> _navigatorKey;
  final EventsLoader? _loadEvents;
  final AudioLoader? _loadAudio;
  final UrlOpener? _openUrl;
  final TrackPlayer? _playTrack;
  final NotificationSeenStore? _seenStore;
  final AudiobookCatalog? _audiobooks;
  final AudiobookProgressStore? _audiobookStore;
  final DateTime Function() _now;

  bool _ready = false;
  final List<Future<void> Function()> _pending = [];

  AppLinkNavigator({
    GlobalKey<NavigatorState>? navigatorKey,
    EventsLoader? loadEvents,
    AudioLoader? loadAudio,
    UrlOpener? openUrl,
    TrackPlayer? playTrack,
    NotificationSeenStore? seenStore,
    AudiobookCatalog? audiobooks,
    AudiobookProgressStore? audiobookStore,
    DateTime Function()? now,
  })  : _navigatorKey = navigatorKey ?? ConnectivityService.navigatorKey,
        _loadEvents = loadEvents,
        _loadAudio = loadAudio,
        _openUrl = openUrl,
        _playTrack = playTrack,
        _seenStore = seenStore,
        _audiobooks = audiobooks,
        _audiobookStore = audiobookStore,
        _now = now ?? DateTime.now;

  /// Called once Home is on screen. Until then a tap (for example the one
  /// that launched the app) waits, so the splash screen does not replace it.
  void markReady() {
    _ready = true;
    final waiting = List.of(_pending);
    _pending.clear();
    for (final open in waiting) {
      unawaited(open());
    }
  }

  /// A tap on a push message. [data] is the FCM `data` map: `link` and
  /// `notificationId`. With no usable link the Notifications page opens.
  Future<void> handlePushTap(Map<String, dynamic> data) async {
    if (!_ready) {
      _pending.add(() => handlePushTap(data));
      return;
    }
    final id = data['notificationId'];
    if (id is String && id.isNotEmpty) {
      unawaited((_seenStore ?? sl<NotificationSeenStore>()).markRead([id]));
    }
    await openTarget(resolvePushTap(data));
  }

  /// A website link (https://arjunguruji.vercel.app/events/...) that Android
  /// handed to the app instead of the browser. Waits for Home like a push tap.
  /// Only the paths the app declares (events, audio, notices, panchang, search, gallery) arrive here; any
  /// other address is ignored rather than sent back to the browser.
  Future<void> handleIncomingLink(Uri uri) async {
    if (!_ready) {
      _pending.add(() => handleIncomingLink(uri));
      return;
    }
    final target = resolveLink(uri.toString());
    if (target is NoTarget || target is ExternalTarget) return;
    await openTarget(target);
  }

  /// Opens a link. A link that goes nowhere is ignored.
  Future<void> openLink(String link) => openTarget(resolveLink(link));

  /// The Home popup's View: marks it read, then opens its link, or the
  /// Notifications page if it has none.
  Future<void> openNotification(NotificationEntity n) async {
    unawaited((_seenStore ?? sl<NotificationSeenStore>()).markRead([n.id]));
    final target = resolveLink(n.onTapLink);
    await openTarget(target is NoTarget ? const NotificationsTarget() : target);
  }

  Future<void> openTarget(LinkTarget target) async {
    final navigator = _navigatorKey.currentState;
    if (navigator == null) return;
    switch (target) {
      case NoTarget():
        return;
      case NotificationsTarget():
        _push(navigator, const NotificationsPage());
      case EventsTarget():
        _push(navigator, const EventsPage());
      case EventTarget(:final idOrSlug):
        await _openEvent(navigator, idOrSlug);
      case SeriesTarget(:final name):
        await _openSeries(navigator, name);
      case PanchangTarget(:final date):
        _push(navigator, PanchangPage(dateKey: date));
      case GalleryTarget():
        _push(navigator, const GalleryPage());
      case SearchTarget(:final query):
        _push(navigator, SearchPage(initialQuery: query));
      case AudioHomeTarget():
        _push(navigator, const AudioCategoriesPage());
      case AudioCategoryTarget(:final categoryId):
        await _openAudio(navigator, categoryId, null);
      case AudioTrackTarget(:final categoryId, :final trackId):
        await _openAudio(navigator, categoryId, trackId);
      case AudiobooksTarget():
        _push(navigator, AudiobooksPage(catalog: _audiobooks, store: _audiobookStore));
      case AudiobookTarget(:final bookId):
        await _openAudiobook(navigator, bookId, null, null);
      case AudiobookChapterTarget(:final bookId, :final chapter, :final seconds):
        await _openAudiobook(navigator, bookId, chapter, seconds);
      case ExternalTarget(:final uri):
        await _openExternal(uri);
    }
  }

  // ---- in-app destinations ----

  Future<void> _openEvent(NavigatorState navigator, String idOrSlug) async {
    final events = await _busy(navigator, _events);
    if (events == null || !navigator.mounted) return _push(navigator, const EventsPage());
    final event = findEventByLink(events, idOrSlug);
    if (event == null) return _push(navigator, const EventsPage());
    _push(navigator, EventDetailsPage(event: event, events: events, now: _now()));
  }

  Future<void> _openSeries(NavigatorState navigator, String name) async {
    final events = await _busy(navigator, _events);
    if (events == null || !navigator.mounted) return _push(navigator, const EventsPage());
    final series = findSeriesByLink(events, name);
    if (series == null) return _push(navigator, const EventsPage());
    _push(navigator, SeriesPage(series: series, events: events, now: _now()));
  }

  Future<void> _openAudio(NavigatorState navigator, String categoryId, String? trackId) async {
    final categories = await _busy(navigator, _audio);
    if (categories == null || !navigator.mounted) {
      return _push(navigator, const AudioCategoriesPage());
    }
    final found = categories.where((c) => c.id == categoryId || c.id == _decoded(categoryId));
    if (found.isEmpty) return _push(navigator, const AudioCategoriesPage());
    final category = found.first;
    if (trackId != null) {
      final index = category.audios.indexWhere((a) => a.id == trackId || a.id == _decoded(trackId));
      if (index >= 0) {
        _push(navigator, AudioListPage(category: category));
        final ctx = _navigatorKey.currentContext;
        if (ctx == null || !ctx.mounted) return;
        (_playTrack ?? _defaultPlayTrack)(ctx, category, index);
        return;
      }
    }
    _push(navigator, AudioListPage(category: category));
  }

  static void _defaultPlayTrack(BuildContext context, CategoryEntity category, int index) {
    context.read<GlobalAudioPlayerBloc>().add(PlayAudio(category: category, index: index));
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AudioPlayerPage(category: category, index: index),
    ));
  }

  /// An audiobook, or one of its chapters. An unknown book opens the shelf and an
  /// unknown chapter opens the book's page.
  Future<void> _openAudiobook(
      NavigatorState navigator, String bookId, int? chapter, int? seconds) async {
    final catalog = _audiobooks ?? AudiobookCatalog.instance;
    Audiobook? book;
    try {
      book = await catalog.book(bookId);
    } catch (_) {}
    if (!navigator.mounted) return;
    if (book == null) {
      return _push(navigator, AudiobooksPage(catalog: _audiobooks, store: _audiobookStore));
    }
    if (chapter == null || book.chapter(chapter) == null) {
      return _push(navigator,
          AudiobookPage(bookId: book.id, catalog: _audiobooks, store: _audiobookStore));
    }
    _push(
        navigator,
        ListenPage(
          bookId: book.id,
          chapter: chapter,
          startSeconds: seconds?.toDouble(),
          catalog: _audiobooks,
          store: _audiobookStore,
          onRead: openWrittenBook,
        ));
  }

  Future<void> _openExternal(Uri uri) async {
    var ok = false;
    try {
      ok = await (_openUrl ?? _defaultOpenUrl)(uri);
    } catch (_) {}
    if (!ok) {
      final ctx = _navigatorKey.currentContext;
      if (ctx != null && ctx.mounted) {
        ScaffoldMessenger.maybeOf(ctx)?.showSnackBar(SnackBar(
          content: Text(ctx.tr('events.openLinkError'), style: const TextStyle(fontSize: 16)),
        ));
      }
    }
  }

  static Future<bool> _defaultOpenUrl(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);

  // ---- helpers ----

  // Does not wait for the page to be closed again.
  void _push(NavigatorState navigator, Widget page) {
    unawaited(navigator.push(MaterialPageRoute<void>(builder: (_) => page)));
  }

  String _decoded(String s) {
    try {
      return Uri.decodeComponent(s);
    } catch (_) {
      return s;
    }
  }

  Future<List<EventEntity>?> _events() async {
    if (_loadEvents != null) return _loadEvents!();
    final result = await sl<EventsRepository>().getAllEvents();
    return result.fold((_) => null, (events) => events);
  }

  Future<List<CategoryEntity>?> _audio() async {
    if (_loadAudio != null) return _loadAudio!();
    final result = await sl<FetchAudioUseCase>()(NoParams());
    return result.fold((_) => null, (categories) => categories);
  }

  /// Runs [work] behind a small "Opening..." dialog, so a slow connection
  /// does not look like a dead tap.
  Future<T?> _busy<T>(NavigatorState navigator, Future<T?> Function() work) async {
    final ctx = navigator.context;
    var shown = false;
    if (ctx.mounted) {
      shown = true;
      unawaited(showDialog<void>(
        context: ctx,
        barrierDismissible: false,
        builder: (_) => const PopScope(canPop: false, child: _OpeningDialog()),
      ));
    }
    try {
      return await work();
    } catch (_) {
      return null;
    } finally {
      if (shown && navigator.mounted) navigator.pop();
    }
  }
}

class _OpeningDialog extends StatelessWidget {
  const _OpeningDialog();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3)),
            const SizedBox(width: 20),
            Flexible(child: Text(context.tr('links.opening'), style: const TextStyle(fontSize: 18))),
          ],
        ),
      ),
    );
  }
}
