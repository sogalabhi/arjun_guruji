import 'dart:async';

import 'package:arjun_guruji/core/links/app_link_navigator.dart';
import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/core/widgets/brand_colors.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/Gallery/presentation/pages/full_page_viewer_page.dart';
import 'package:arjun_guruji/features/Notifications/data/notification_seen_store.dart';
import 'package:arjun_guruji/features/Notifications/domain/notification.dart';
import 'package:arjun_guruji/features/Notifications/domain/notification_logic.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';

import '../bloc/notification_bloc.dart';
import '../bloc/notification_event.dart';
import '../bloc/notification_state.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';


/// Announcements, newest first, grouped Today / This week / Earlier.
/// Opening the page marks them all as read.
///
/// [bloc], [store], [openLink] and [clock] can be given (tests do); otherwise
/// the app's own are used.
class NotificationsPage extends StatefulWidget {
  final NotificationBloc? bloc;
  final NotificationSeenStore? store;
  final Future<void> Function(String link)? openLink;
  final DateTime Function()? clock;

  const NotificationsPage({
    super.key,
    this.bloc,
    this.store,
    this.openLink,
    this.clock,
  });

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  late final NotificationBloc _bloc = widget.bloc ?? sl<NotificationBloc>();
  late final NotificationSeenStore _store = widget.store ?? sl<NotificationSeenStore>();

  /// Announcements that were new when the page opened: they keep their
  /// "New" mark while the page stays open.
  final Set<String> _newIds = {};

  @override
  void initState() {
    super.initState();
    _bloc.add(const FetchNotifications());
  }

  @override
  void dispose() {
    if (widget.bloc == null) _bloc.close();
    super.dispose();
  }

  DateTime _now() => (widget.clock ?? DateTime.now)();

  Future<void> _onLoaded(List<NotificationEntity> list) async {
    final seen = await _store.load();
    if (!mounted) return;
    setState(() => _newIds.addAll(unreadOf(list, seen).map((n) => n.id)));
    await _store.markAllRead(list);
  }

  Future<void> _refresh() {
    final done = Completer<void>();
    _bloc.add(FetchNotifications(refresh: true, done: done));
    return done.future.timeout(const Duration(seconds: 15), onTimeout: () {});
  }

  void _retry() => _bloc.add(const FetchNotifications());

  Future<void> _open(NotificationEntity n) async {
    final link = n.onTapLink;
    if (link == null) return;
    final open = widget.openLink ?? sl<AppLinkNavigator>().openLink;
    await open(link);
  }

  void _enlarge(String url) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => FullScreenImageViewer(imageUrls: [url], initialIndex: 0),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _bloc,
      child: Scaffold(
        appBar: GradientAppBar(title: context.tr('home.announcements')),
        body: GradientBackground(
          child: BlocConsumer<NotificationBloc, NotificationState>(
            listener: (context, state) {
              if (state is NotificationLoaded) {
                _onLoaded(state.notifications);
                if (state.refreshFailed) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: Text(context.tr('notices.refreshFailed'),
                        style: const TextStyle(fontSize: 16)),
                  ));
                }
              }
            },
            builder: (context, state) {
              if (state is NotificationLoaded) {
                if (state.notifications.isEmpty) {
                  return _Centered(onRefresh: _refresh, child: const _EmptyState());
                }
                return _list(state.notifications);
              }
              if (state is NotificationError) {
                return _Centered(
                  onRefresh: _refresh,
                  child: _ErrorState(onRetry: _retry),
                );
              }
              return const _LoadingSkeleton();
            },
          ),
        ),
      ),
    );
  }

  Widget _list(List<NotificationEntity> notifications) {
    final now = _now();
    final groups = groupNotifications(notifications, now);
    return RefreshIndicator(
      onRefresh: _refresh,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              for (final group in groups) ...[
                _GroupHeader(groupTitle(group.label, context.tr)),
                for (final n in group.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _NoticeCard(
                      notification: n,
                      isNew: _newIds.contains(n.id),
                      when: relativeTime(n.dateTime, now, context.tr),
                      onOpen: n.onTapLink == null ? null : () => _open(n),
                      onEnlarge: n.image == null ? null : () => _enlarge(n.image!),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupHeader extends StatelessWidget {
  final String label;
  const _GroupHeader(this.label);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8, left: 4),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: const TextStyle(
            color: Brand.yellow,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  final NotificationEntity notification;
  final bool isNew;
  final String when;
  final VoidCallback? onOpen;
  final VoidCallback? onEnlarge;

  const _NoticeCard({
    required this.notification,
    required this.isNew,
    required this.when,
    required this.onOpen,
    required this.onEnlarge,
  });

  @override
  Widget build(BuildContext context) {
    final image = notification.image;
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (isNew) ...[
                    Container(
                      key: const ValueKey('unread-dot'),
                      width: 12,
                      height: 12,
                      decoration: const BoxDecoration(
                        color: Brand.royal,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      context.tr('notices.new'),
                      style: const TextStyle(
                        color: Brand.royal,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(
                      when,
                      style: const TextStyle(
                        color: Color(0xFF4A4A5A),
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (image != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _Photo(url: image, onTap: onEnlarge!),
                ),
              Text(
                notification.title,
                style: const TextStyle(
                  color: Brand.navy,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
              if (notification.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  notification.description,
                  style: const TextStyle(
                    color: Color(0xFF1F1F2E),
                    fontSize: 16,
                    height: 1.45,
                  ),
                ),
              ],
              if (onOpen != null) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: onOpen,
                    icon: const Icon(Icons.open_in_new),
                    label: Text(context.tr('common.open')),
                    style: FilledButton.styleFrom(
                      backgroundColor: Brand.royal,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(120, 48),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Photo extends StatelessWidget {
  final String url;
  final VoidCallback onTap;
  const _Photo({required this.url, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.tr('notices.photoSr'),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Stack(
              alignment: Alignment.bottomRight,
              children: [
                Image.network(
                  url,
                  width: double.infinity,
                  fit: BoxFit.fitWidth,
                  // Keep a soft grey space while the picture loads, so the
                  // card doesn't jump when it arrives.
                  loadingBuilder: (_, child, progress) => progress == null
                      ? child
                      : _PhotoPlaceholder(),
                  errorBuilder: (_, __, ___) => Container(
                    height: 120,
                    color: const Color(0xFFE8E8F2),
                    alignment: Alignment.center,
                    child: const Icon(Icons.image_not_supported_outlined,
                        color: Color(0xFF4A4A5A)),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Brand.navy.withAlpha(200),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.zoom_in, color: Colors.white, size: 20),
                      const SizedBox(width: 4),
                      Text(context.tr('notices.enlarge'),
                          style: const TextStyle(color: Colors.white, fontSize: 14)),
                    ],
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

/// Centres a message but keeps it pull-to-refresh friendly.
class _Centered extends StatelessWidget {
  final Future<void> Function() onRefresh;
  final Widget child;
  const _Centered({required this.onRefresh, required this.child});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.notifications_none, color: Brand.yellow, size: 64),
        const SizedBox(height: 16),
        Text(
          context.tr('notices.emptyTitle'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          context.tr('notices.emptyHint'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.4),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.cloud_off, color: Brand.yellow, size: 64),
        const SizedBox(height: 16),
        Text(
          context.tr('notices.error'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.4),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: Text(context.tr('common.tryAgain')),
          style: FilledButton.styleFrom(
            backgroundColor: Brand.yellow,
            foregroundColor: Brand.navy,
            minimumSize: const Size(160, 52),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// Shimmering space for a picture that is still loading.
class _PhotoPlaceholder extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final box = Container(height: 200, color: _LoadingSkeleton._base);
    return Motion.reduced(context)
        ? box
        : Shimmer.fromColors(
            baseColor: _LoadingSkeleton._base,
            highlightColor: _LoadingSkeleton._highlight,
            child: box,
          );
  }
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  static const _base = Color(0xFFE6E6EF);
  static const _highlight = Color(0xFFF6F6FA);

  @override
  Widget build(BuildContext context) {
    Widget bar(double? width, double height, {double radius = 6}) => Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: _base,
            borderRadius: BorderRadius.circular(radius),
          ),
        );

    // Grey shapes where a card's time, picture, title and text will be.
    Widget lines(bool withPhoto) {
      final shapes = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          bar(90, 12),
          const SizedBox(height: 12),
          if (withPhoto) ...[
            bar(double.infinity, 180, radius: 12),
            const SizedBox(height: 14),
          ],
          bar(double.infinity, 18),
          const SizedBox(height: 8),
          bar(200, 18),
          const SizedBox(height: 14),
          bar(double.infinity, 12),
          const SizedBox(height: 8),
          bar(double.infinity, 12),
          const SizedBox(height: 8),
          bar(150, 12),
        ],
      );
      return Motion.reduced(context)
          ? shapes
          : Shimmer.fromColors(baseColor: _base, highlightColor: _highlight, child: shapes);
    }

    Widget card(bool withPhoto) => Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: lines(withPhoto),
        );

    return Semantics(
      label: context.tr('notices.loadingSr'),
      child: ExcludeSemantics(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 16, 0, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 80,
                      height: 14,
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
                card(true),
                card(false),
                card(false),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
