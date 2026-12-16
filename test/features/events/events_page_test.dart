import 'dart:async';

import 'package:arjun_guruji/features/EventManagement/domain/entity/events.dart';
import 'package:arjun_guruji/features/EventManagement/domain/repository/events_repository.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/bloc/event_bloc.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/pages/events_page.dart';
import 'package:arjun_guruji/features/EventManagement/presentation/widgets/event_widgets.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'event_fixtures.dart';

class _FakeRepository implements EventsRepository {
  int fetches = 0;
  final List<Completer<Either<String, List<EventEntity>>>> pending = [];

  @override
  Future<Either<String, List<EventEntity>>> getAllEvents() {
    fetches++;
    final completer = Completer<Either<String, List<EventEntity>>>();
    pending.add(completer);
    return completer.future;
  }

  @override
  Future<Either<String, void>> updateInterestedCount(
          {required String eventId, required bool increment}) async =>
      const Right(null);
}

void main() {
  late _FakeRepository repository;

  setUp(() {
    repository = _FakeRepository();
    if (sl.isRegistered<EventBloc>()) sl.unregister<EventBloc>();
    sl.registerFactory<EventBloc>(() => EventBloc(repository: repository));
  });

  tearDown(() => sl.reset());

  Future<void> pumpPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: EventsPage()));
  }

  testWidgets('shows a skeleton while loading, then the events from one fetch', (tester) async {
    await pumpPage(tester);
    await tester.pump();
    expect(find.byType(EventsSkeleton), findsOneWidget);
    expect(find.text('List'), findsNothing);

    repository.pending.single.complete(Right([
      event('Future homa', '2099-01-10T09:00:00', null, 'Future homa', 'Simple', 'Gurunivasa'),
    ]));
    await tester.pump();
    await tester.pump();
    expect(find.byType(EventsSkeleton), findsNothing);
    expect(find.text('Future homa'), findsOneWidget);

    // Switching views reuses the same list: no second fetch.
    await tester.tap(find.text('Calendar'));
    await tester.pump();
    await tester.tap(find.text('List'));
    await tester.pump();
    expect(repository.fetches, 1);
  });

  testWidgets('shows a message and Try again when loading fails', (tester) async {
    await pumpPage(tester);
    await tester.pump();
    repository.pending[0].complete(const Left('No events found (offline)'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Try again'), findsOneWidget);
    expect(find.byType(EventsSkeleton), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.byType(EventsSkeleton), findsOneWidget);
    expect(repository.fetches, 2);

    repository.pending[1].complete(Right([event('Future homa', '2099-01-10T09:00:00')]));
    await tester.pump();
    await tester.pump();
    expect(find.text('Future homa'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('has no refresh button; pull-to-refresh refetches', (tester) async {
    await pumpPage(tester);
    await tester.pump();
    repository.pending[0].complete(Right([event('Future homa', '2099-01-10T09:00:00')]));
    await tester.pump();
    await tester.pump();
    expect(find.byIcon(Icons.refresh), findsNothing);
    expect(find.byIcon(Icons.search), findsNothing);

    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(repository.fetches, 2);
    // The list stays on screen while refreshing.
    expect(find.text('Future homa'), findsOneWidget);
    repository.pending[1].complete(Right([event('Future homa', '2099-01-10T09:00:00')]));
    await tester.pumpAndSettle();
  });
}
