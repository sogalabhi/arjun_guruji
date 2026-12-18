import 'dart:async';

import 'package:arjun_guruji/core/links/app_link_navigator.dart';
import 'package:arjun_guruji/core/notifications/push_permission.dart';
import 'package:arjun_guruji/core/notifications/push_service.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/features/Home/presentation/widgets/home_page_content.dart';
import 'package:arjun_guruji/features/Home/presentation/widgets/notification_bell.dart';
import 'package:arjun_guruji/features/Home/presentation/widgets/notification_sheet.dart';
import 'package:arjun_guruji/features/Home/presentation/widgets/push_permission_prompt.dart';
import 'package:arjun_guruji/features/Notifications/presentation/bloc/notification_badge_cubit.dart';
import 'package:arjun_guruji/features/Notifications/presentation/pages/notifications_page.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:arjun_guruji/features/Settings/presentation/pages/settings_page.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:upgrader/upgrader.dart';
import 'package:arjun_guruji/core/i18n/language_button.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  late final NotificationBadgeCubit _badge = sl<NotificationBadgeCubit>();
  bool _sheetOpen = false;
  Timer? _promptTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _badge.refresh(offerPopup: true);
    PushService.foregroundMessages.addListener(_onPush);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Home is up: a push tap that launched the app can open now.
      sl<AppLinkNavigator>().markReady();
      _schedulePermissionPrompt();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    PushService.foregroundMessages.removeListener(_onPush);
    _promptTimer?.cancel();
    _badge.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _badge.refresh();
  }

  void _onPush() => _badge.refresh();

  // ---- "Get notified" explanation ----

  Future<void> _schedulePermissionPrompt() async {
    try {
      final permissions = sl<PushPermissionService>();
      final opens = await permissions.registerAppOpen();
      _tryPrompt(permissions, promptDelay(opens), attemptsLeft: 6);
    } catch (_) {
      // Permission state is a nicety; never break Home for it.
    }
  }

  void _tryPrompt(PushPermissionService permissions, Duration after, {required int attemptsLeft}) {
    _promptTimer?.cancel();
    _promptTimer = Timer(after, () async {
      if (!mounted) return;
      // Wait while the announcement sheet (or another page) is on top.
      if (!(ModalRoute.of(context)?.isCurrent ?? false) || _sheetOpen) {
        if (attemptsLeft > 0) {
          _tryPrompt(permissions, const Duration(seconds: 4), attemptsLeft: attemptsLeft - 1);
        }
        return;
      }
      try {
        final enabled = context.read<SettingsBloc>().state.settings.enableNotifications;
        if (await permissions.shouldPrompt(enabledInApp: enabled) && mounted) {
          await showPushPermissionPrompt(context, permissions);
        }
      } catch (_) {}
    });
  }

  // ---- Latest announcement as a bottom sheet ----

  Future<void> _showPopup(NotificationBadgeState state) async {
    final n = state.popup;
    if (n == null || _sheetOpen || !mounted) return;
    // Not over another page (for example one a push tap just opened).
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    _sheetOpen = true;
    // Once per announcement, whatever the user does with it.
    await _badge.popupShown(n);
    if (!mounted) return;
    await showNotificationSheet(
      context,
      n,
      onView: () => sl<AppLinkNavigator>().openNotification(n),
    );
    _sheetOpen = false;
  }

  Future<void> _openNotifications() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const NotificationsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _badge,
      child: BlocListener<NotificationBadgeCubit, NotificationBadgeState>(
        listenWhen: (a, b) => b.popup != null && a.popup?.id != b.popup?.id,
        listener: (_, state) => _showPopup(state),
        child: UpgradeAlert(
          child: Scaffold(
            appBar: GradientAppBar(
              title: "Arjun Guruji",
              actions: [
                const LanguageButton(),
                IconButton(
                  tooltip: context.tr('nav.settings'),
                  icon: const Icon(Icons.settings),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const SettingsPage(),
                    ),
                  ),
                ),
                BlocBuilder<NotificationBadgeCubit, NotificationBadgeState>(
                  builder: (context, state) => NotificationBell(
                    count: state.unread,
                    onPressed: _openNotifications,
                  ),
                ),
              ],
            ),
            body: const HomePageContent(),
          ),
        ),
      ),
    );
  }
}
