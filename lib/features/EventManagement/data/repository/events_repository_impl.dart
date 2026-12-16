import 'package:arjun_guruji/features/EventManagement/data/datasource/events_remote_datastructure.dart';
import 'package:arjun_guruji/features/EventManagement/data/datasource/events_local_ds.dart';
import 'package:arjun_guruji/features/EventManagement/data/model/events_model.dart';
import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/domain/repository/events_repository.dart';
import 'package:dartz/dartz.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

class EventsRepositoryImpl implements EventsRepository {
  final EventRemoteDataSource remoteDataSource;
  final EventsLocalDataSource localDataSource;

  /// Whether the device has a network connection. Injectable for tests.
  final Future<bool> Function() isOnline;

  const EventsRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    this.isOnline = _hasConnection,
  });

  static Future<bool> _hasConnection() async {
    final result = await Connectivity().checkConnectivity();
    return result.isNotEmpty && !result.every((r) => r == ConnectivityResult.none);
  }

  /// Online: the whole collection is small, so always load it fresh and keep a
  /// copy. (Comparing `lastUpdated` first downloaded every document anyway, and
  /// edits made in the Firebase console without touching `lastUpdated` never
  /// reached phones.) Offline, or if loading fails: the saved copy.
  @override
  Future<Either<String, List<EventEntity>>> getAllEvents() async {
    final cached = localDataSource.getCachedEvents();
    List<EventEntity> fromCache() => cached.map(EventModel.toEntity).toList();

    if (!await isOnline()) {
      return cached.isEmpty ? const Left('No events found (offline)') : Right(fromCache());
    }
    try {
      final remote = await remoteDataSource.getAllEvents();
      if (remote.isEmpty) {
        await localDataSource.clearCache();
        return const Right([]);
      }
      await localDataSource.cacheEvents(remote);
      return Right(remote.map(EventModel.toEntity).toList());
    } catch (e) {
      return cached.isEmpty ? Left(e.toString()) : Right(fromCache());
    }
  }

  @override
  Future<Either<String, void>> updateInterestedCount({
    required String eventId,
    required bool increment,
  }) async {
    try {
      await remoteDataSource.updateInterestedCount(
        eventId: eventId,
        increment: increment,
      );
      return const Right(null);
    } catch (e) {
      return Left(e.toString());
    }
  }
}
