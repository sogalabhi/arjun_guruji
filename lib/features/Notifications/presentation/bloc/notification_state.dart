import 'package:equatable/equatable.dart';
import '../../domain/notification.dart';

abstract class NotificationState extends Equatable {
  const NotificationState();

  @override
  List<Object?> get props => [];
}

class NotificationInitial extends NotificationState {}

class NotificationLoading extends NotificationState {}

class NotificationLoaded extends NotificationState {
  final List<NotificationEntity> notifications;

  /// A refresh failed and [notifications] is the older list.
  final bool refreshFailed;

  const NotificationLoaded(this.notifications, {this.refreshFailed = false});

  @override
  List<Object?> get props => [notifications, refreshFailed];
}

class NotificationError extends NotificationState {
  /// For logs only: screens show their own friendly text.
  final String message;
  const NotificationError(this.message);

  @override
  List<Object?> get props => [message];
}
