import 'package:arjun_guruji/features/EventManagement/data/datasource/events_local_ds.dart';
import 'package:arjun_guruji/features/EventManagement/data/datasource/events_remote_datastructure.dart';
import 'package:arjun_guruji/features/EventManagement/data/model/events_model.dart';
import 'package:arjun_guruji/features/EventManagement/data/repository/events_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';

EventModel model(String id, String title) => EventModel(
      id: id,
      title: title,
      eventType: 'Simple',
      startDate: DateTime.utc(2026, 12, 22, 18, 30),
      endDate: DateTime.utc(2026, 12, 22, 18, 30),
      venue: 'Sri Gurunivasa',
      city: 'Mysuru',
      place: '',
      description: '',
      interestedCount: 0,
      galleryLinks: const [],
      status: 'Upcoming',
      series: '',
    );

class FakeRemote implements EventRemoteDataSource {
  List<EventModel> events;
  Object? error;
  int calls = 0;
  FakeRemote(this.events);

  @override
  Future<List<EventModel>> getAllEvents() async {
    calls++;
    if (error != null) throw error!;
    return events;
  }

  @override
  Future<void> updateInterestedCount({required String eventId, required bool increment}) async {}
}

class FakeLocal implements EventsLocalDataSource {
  List<EventModel> saved;
  FakeLocal(this.saved);

  @override
  List<EventModel> getCachedEvents() => saved;
  @override
  Future<void> cacheEvents(List<EventModel> list) async => saved = list;
  @override
  Future<void> clearCache() async => saved = [];
}

List<String> titles(result) => result.fold((_) => <String>[], (events) => [for (final e in events) e.title as String]);

void main() {
  test('online: an edit made in the console arrives even with the same lastUpdated', () async {
    final local = FakeLocal([model('a', 'Old title')]);
    final remote = FakeRemote([model('a', 'ದತ್ತ ಜಯಂತಿ')]);
    final repo = EventsRepositoryImpl(remoteDataSource: remote, localDataSource: local, isOnline: () async => true);
    expect(titles(await repo.getAllEvents()), ['ದತ್ತ ಜಯಂತಿ']);
    expect(local.saved.single.title, 'ದತ್ತ ಜಯಂತಿ', reason: 'the fresh copy is saved for offline use');
    expect(remote.calls, 1, reason: 'one download, not a timestamp pass plus a full fetch');
  });

  test('offline: the saved copy, or a clear error when there is none', () async {
    final remote = FakeRemote([model('a', 'Remote')]);
    final saved = EventsRepositoryImpl(remoteDataSource: remote, localDataSource: FakeLocal([model('a', 'Saved')]), isOnline: () async => false);
    expect(titles(await saved.getAllEvents()), ['Saved']);
    expect(remote.calls, 0);
    final empty = EventsRepositoryImpl(remoteDataSource: remote, localDataSource: FakeLocal([]), isOnline: () async => false);
    expect((await empty.getAllEvents()).isLeft(), isTrue);
  });

  test('a failed download falls back to the saved copy', () async {
    final remote = FakeRemote([])..error = Exception('network');
    final repo = EventsRepositoryImpl(remoteDataSource: remote, localDataSource: FakeLocal([model('a', 'Saved')]), isOnline: () async => true);
    expect(titles(await repo.getAllEvents()), ['Saved']);
    final none = EventsRepositoryImpl(remoteDataSource: remote, localDataSource: FakeLocal([]), isOnline: () async => true);
    expect((await none.getAllEvents()).isLeft(), isTrue);
  });

  test('an empty collection clears the saved copy', () async {
    final local = FakeLocal([model('a', 'Deleted')]);
    final repo = EventsRepositoryImpl(remoteDataSource: FakeRemote([]), localDataSource: local, isOnline: () async => true);
    expect(titles(await repo.getAllEvents()), isEmpty);
    expect(local.saved, isEmpty);
  });
}
