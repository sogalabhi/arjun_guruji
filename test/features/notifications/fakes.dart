import 'dart:async';

import 'package:arjun_guruji/features/Notifications/domain/notification.dart';
import 'package:arjun_guruji/features/Notifications/domain/repository/notifications_repository.dart';
import 'package:dartz/dartz.dart';

/// Answers fetches from a queue of results; the last one repeats.
class FakeNotificationsRepository implements NotificationsRepository {
  final List<Either<String, List<NotificationEntity>>> results;
  int fetches = 0;

  FakeNotificationsRepository(this.results);

  FakeNotificationsRepository.list(List<NotificationEntity> list) : results = [Right(list)];

  @override
  Future<Either<String, List<NotificationEntity>>> fetchNotifications() async {
    final i = fetches < results.length ? fetches : results.length - 1;
    fetches++;
    return results[i];
  }
}

NotificationEntity notice(
  String id,
  DateTime when, {
  String? title,
  String description = 'Details',
  String? link,
  String? image,
}) =>
    NotificationEntity(
      id: id,
      title: title ?? 'Title $id',
      description: description,
      dateTime: when,
      onTapLink: link,
      image: image,
    );
