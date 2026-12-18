import 'package:arjun_guruji/features/Gallery/data/gallery_repository.dart';
import 'package:arjun_guruji/features/Gallery/domain/gallery_photo.dart';
import 'package:arjun_guruji/features/Gallery/presentation/pages/full_page_viewer_page.dart';
import 'package:arjun_guruji/features/Gallery/presentation/pages/gallery_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepo extends GalleryRepository {
  final List<Future<GalleryResult> Function()> _answers;
  int calls = 0;
  _FakeRepo(this._answers);

  @override
  Future<GalleryResult> load() =>
      _answers[calls++ < _answers.length ? calls - 1 : _answers.length - 1]();
}

const _bundled = GalleryResult(bundledGalleryPhotos, GallerySource.bundled);

Future<void> _pump(WidgetTester tester, GalleryRepository repo) async {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: GalleryPage(repository: repo)));
}

void main() {
  testWidgets('shows a grid of photos and opens the viewer on tap', (
    tester,
  ) async {
    await _pump(tester, _FakeRepo([() async => _bundled]));
    expect(find.bySemanticsLabel('Loading photos'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.bySemanticsLabel('Open photo 1 of 10'), findsOneWidget);
    expect(
      find.textContaining('offline'),
      findsOneWidget,
    ); // bundled = stale banner

    await tester.tap(find.bySemanticsLabel('Open photo 2 of 10'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final viewer = tester.widget<FullScreenImageViewer>(
      find.byType(FullScreenImageViewer),
    );
    expect(viewer.initialIndex, 1);
    expect(viewer.imageUrls, hasLength(10));
    expect(find.text('Photo 2 of 10'), findsOneWidget);
    expect(
      find.text('Share'),
      findsNothing,
    ); // bundled photos have no web address
    await tester.tap(find.byTooltip('Close photo'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(FullScreenImageViewer), findsNothing);
  });

  testWidgets('a fresh list has no offline note', (tester) async {
    final photos = [
      const GalleryPhoto(
        full: 'assets/img1.jpeg',
        thumb: 'assets/img1.jpeg',
        width: 10,
        height: 10,
        caption: 'Darshan',
      ),
    ];
    await _pump(
      tester,
      _FakeRepo([() async => GalleryResult(photos, GallerySource.network)]),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('offline'), findsNothing);
    expect(find.bySemanticsLabel('Open photo 1 of 1: Darshan'), findsOneWidget);
  });

  testWidgets('saved list while offline shows the note and Try again reloads', (
    tester,
  ) async {
    final repo = _FakeRepo([
      () async =>
          const GalleryResult(bundledGalleryPhotos, GallerySource.saved),
      () async =>
          const GalleryResult(bundledGalleryPhotos, GallerySource.network),
    ]);
    await _pump(tester, repo);
    await tester.pumpAndSettle();
    expect(
      find.text('You are offline. Showing the photos saved earlier.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(find.textContaining('offline'), findsNothing);
  });

  testWidgets('an error shows a message with Try again', (tester) async {
    final repo = _FakeRepo([
      () async => throw Exception('boom'),
      () async => _bundled,
    ]);
    await _pump(tester, repo);
    await tester.pumpAndSettle();
    expect(find.text('Could not load the photos'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load the photos'), findsNothing);
    expect(find.bySemanticsLabel('Open photo 1 of 10'), findsOneWidget);
  });

  testWidgets('an empty list says so', (tester) async {
    await _pump(
      tester,
      _FakeRepo([() async => const GalleryResult([], GallerySource.network)]),
    );
    await tester.pumpAndSettle();
    expect(find.text('No photos yet'), findsOneWidget);
  });
}
