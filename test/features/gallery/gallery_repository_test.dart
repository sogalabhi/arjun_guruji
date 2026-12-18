import 'dart:convert';

import 'package:arjun_guruji/features/Gallery/data/gallery_repository.dart';
import 'package:arjun_guruji/features/Gallery/domain/gallery_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

String listJson(List<Map<String, Object?>> photos) =>
    jsonEncode({'photos': photos});

void main() {
  group('parseGalleryJson', () {
    test(
      'resolves site paths against the website and reads sizes and captions',
      () {
        final photos = parseGalleryJson(
          listJson([
            {
              'full': '/gallery/1.webp',
              'thumb': '/gallery/1-thumb.webp',
              'width': 800,
              'height': 600,
              'caption': ' Darshan ',
            },
            {'full': 'https://example.org/a.webp'},
          ]),
        );
        expect(photos[0].full, 'https://arjunguruji.vercel.app/gallery/1.webp');
        expect(
          photos[0].thumb,
          'https://arjunguruji.vercel.app/gallery/1-thumb.webp',
        );
        expect(photos[0].aspectRatio, closeTo(800 / 600, 1e-9));
        expect(photos[0].caption, 'Darshan');
        expect(photos[0].isAsset, isFalse);
        expect(photos[1].full, 'https://example.org/a.webp');
        expect(
          photos[1].thumb,
          'https://example.org/a.webp',
        ); // no thumb: use the photo
        expect(photos[1].aspectRatio, isNull);
      },
    );

    test('skips entries without a usable photo and ignores bad sizes', () {
      final photos = parseGalleryJson(
        jsonEncode({
          'photos': [
            null,
            'x',
            {},
            {'full': ''},
            {'full': 5},
            {'full': 'mailto:a@b.c'},
            {'full': '/ok.webp', 'width': -3, 'height': 'tall'},
          ],
        }),
      );
      expect(photos, hasLength(1));
      expect(photos.single.width, 0);
      expect(photos.single.height, 0);
    });

    test('rejects documents of the wrong shape', () {
      for (final bad in ['not json', '[]', '{}', '{"photos": "no"}', 'null']) {
        expect(() => parseGalleryJson(bad), throwsFormatException, reason: bad);
      }
      expect(parseGalleryJson('{"photos": []}'), isEmpty);
    });

    test('the bundled photos are the app assets in order', () {
      expect(bundledGalleryPhotos, hasLength(10));
      expect(bundledGalleryPhotos.every((p) => p.isAsset), isTrue);
      expect(bundledGalleryPhotos.first.full, 'assets/img1.jpeg');
    });
  });

  group('GalleryRepository', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    final good = listJson([
      {
        'full': '/gallery/1.webp',
        'thumb': '/gallery/1-thumb.webp',
        'width': 10,
        'height': 20,
      },
      {'full': '/gallery/2.webp'},
    ]);

    test('fetches the website list and saves it', () async {
      Uri? asked;
      final repo = GalleryRepository(
        fetch: (url) async {
          asked = url;
          return good;
        },
      );
      final result = await repo.load();
      expect(asked.toString(), 'https://arjunguruji.vercel.app/gallery.json');
      expect(result.source, GallerySource.network);
      expect(result.isStale, isFalse);
      expect(result.photos, hasLength(2));
      expect(
        (await SharedPreferences.getInstance()).getString(
          GalleryRepository.cacheKey,
        ),
        good,
      );
    });

    test('offline: shows the last good list', () async {
      await GalleryRepository(fetch: (_) async => good).load();
      final result = await GalleryRepository(
        fetch: (_) async => throw Exception('offline'),
      ).load();
      expect(result.source, GallerySource.saved);
      expect(result.isStale, isTrue);
      expect(result.photos, hasLength(2));
    });

    test('offline with nothing saved: shows the bundled photos', () async {
      final result = await GalleryRepository(
        fetch: (_) async => throw Exception('offline'),
      ).load();
      expect(result.source, GallerySource.bundled);
      expect(result.photos, bundledGalleryPhotos);
    });

    test('a broken or empty list never replaces the saved one', () async {
      await GalleryRepository(fetch: (_) async => good).load();
      for (final bad in ['<html>404</html>', '{"photos": []}']) {
        final result = await GalleryRepository(fetch: (_) async => bad).load();
        expect(result.source, GallerySource.saved, reason: bad);
        expect(result.photos, hasLength(2));
      }
      expect(
        (await SharedPreferences.getInstance()).getString(
          GalleryRepository.cacheKey,
        ),
        good,
      );
    });

    test('a damaged saved list is ignored', () async {
      SharedPreferences.setMockInitialValues({
        GalleryRepository.cacheKey: 'garbage',
      });
      final result = await GalleryRepository(
        fetch: (_) async => throw Exception('offline'),
      ).load();
      expect(result.source, GallerySource.bundled);
    });
  });
}
