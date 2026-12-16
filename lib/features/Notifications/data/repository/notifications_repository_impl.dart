import 'package:dartz/dartz.dart';
import '../../domain/notification.dart';
import '../../domain/repository/notifications_repository.dart';
import '../datasource/notifications_remote_ds.dart';

/// What the screens show when announcements cannot be loaded.
const String notificationsLoadError =
    "Couldn't load announcements. Check your internet and try again.";

class NotificationsRepositoryImpl implements NotificationsRepository {
  final NotificationsRemoteDataSource remoteDataSource;

  NotificationsRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<String, List<NotificationEntity>>> fetchNotifications() async {
    try {
      final models = await remoteDataSource.fetchNotifications();
      return Right(models.map((model) => model.toEntity()).toList());
    } catch (_) {
      // The details are of no use to the reader.
      return const Left(notificationsLoadError);
    }
  }
}
