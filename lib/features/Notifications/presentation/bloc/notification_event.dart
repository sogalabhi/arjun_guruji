import 'dart:async';

import 'package:equatable/equatable.dart';

abstract class NotificationEvent extends Equatable {
  const NotificationEvent();

  @override
  List<Object?> get props => [];
}

class FetchNotifications extends NotificationEvent {
  /// A pull to refresh: keep showing the current list while loading.
  final bool refresh;

  /// Completed when this fetch is finished (for the refresh spinner).
  final Completer<void>? done;

  const FetchNotifications({this.refresh = false, this.done});

  @override
  List<Object?> get props => [refresh, done];
}
