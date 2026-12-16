import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:arjun_guruji/core/links/app_link_navigator.dart';
import 'package:flutter/foundation.dart';

/// Website links opened in the app (Android App Links): the one that launched
/// the app and any that arrive while it runs. Each goes to [AppLinkNavigator],
/// which opens the matching screen once Home is showing.
class DeepLinkService {
  final AppLinkNavigator _navigator;
  final Stream<Uri> Function() _links;
  StreamSubscription<Uri>? _subscription;

  DeepLinkService(this._navigator, {Stream<Uri> Function()? links})
      : _links = links ?? (() => AppLinks().uriLinkStream);

  /// Starts listening. The stream gives the launch link first, then later ones.
  void start() {
    _subscription ??= _links().listen(
      _navigator.handleIncomingLink,
      onError: (Object e) => debugPrint('Could not read an incoming link: $e'),
    );
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    _subscription = null;
  }
}
