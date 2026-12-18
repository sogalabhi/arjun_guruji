import 'package:arjun_guruji/core/links/link_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('events', () {
    test('website event link opens that programme', () {
      expect(resolveLink('https://arjunguruji.vercel.app/events/abc123'),
          const EventTarget('abc123'));
    });

    test('a slug is kept as given (the app matches ids only)', () {
      expect(resolveLink('https://arjunguruji.vercel.app/events/navaratri-homa-2026'),
          const EventTarget('navaratri-homa-2026'));
    });

    test('any host with an /events path works', () {
      expect(resolveLink('https://example.org/events/abc'), const EventTarget('abc'));
      expect(resolveLink('http://localhost:3000/events/abc'), const EventTarget('abc'));
    });

    test('bare paths work, with or without the leading slash', () {
      expect(resolveLink('/events/abc'), const EventTarget('abc'));
      expect(resolveLink('events/abc'), const EventTarget('abc'));
    });

    test('query, fragment and trailing slash are ignored', () {
      expect(resolveLink('https://arjunguruji.vercel.app/events/abc/?utm=1#top'),
          const EventTarget('abc'));
    });

    test('/events opens the Events screen', () {
      expect(resolveLink('https://arjunguruji.vercel.app/events'), const EventsTarget());
      expect(resolveLink('/events'), const EventsTarget());
      expect(resolveLink('/events/'), const EventsTarget());
    });

    test('series links carry the decoded name', () {
      expect(resolveLink('https://arjunguruji.vercel.app/events/series/Navaratri%202026'),
          const SeriesTarget('Navaratri 2026'));
      expect(resolveLink('/events/series/Ganesha'), const SeriesTarget('Ganesha'));
    });

    test('series without a name falls back to the Events screen', () {
      expect(resolveLink('/events/series'), const EventsTarget());
    });

    test('path matching ignores case', () {
      expect(resolveLink('https://arjunguruji.vercel.app/Events/abc'), const EventTarget('abc'));
    });
  });

  group('audio', () {
    test('/audio opens the categories', () {
      expect(resolveLink('https://arjunguruji.vercel.app/audio'), const AudioHomeTarget());
    });

    test('/audio/<category>', () {
      expect(resolveLink('https://arjunguruji.vercel.app/audio/cat1'),
          const AudioCategoryTarget('cat1'));
    });

    test('/audio/<category>/<track>', () {
      expect(resolveLink('/audio/cat1/track9'), const AudioTrackTarget('cat1', 'track9'));
    });
  });

  group('gallery', () {
    test('/gallery opens the photo gallery', () {
      expect(resolveLink('https://arjunguruji.vercel.app/gallery'), const GalleryTarget());
      expect(resolveLink('/gallery'), const GalleryTarget());
      expect(resolveLink('/Gallery/'), const GalleryTarget());
    });
  });

  group('search', () {
    test('/search opens Search with an empty box', () {
      expect(resolveLink('https://arjunguruji.vercel.app/search'), const SearchTarget(''));
    });

    test('/search?q= fills the box', () {
      expect(resolveLink('https://arjunguruji.vercel.app/search?q=sreedhara'),
          const SearchTarget('sreedhara'));
      expect(resolveLink('/search?q=guru%20charitre'), const SearchTarget('guru charitre'));
      expect(resolveLink('/search?q=%E0%B2%97%E0%B3%81%E0%B2%B0%E0%B3%81'), const SearchTarget('ಗುರು'));
    });
  });

  group('audiobooks', () {
    test('/audiobooks opens the shelf', () {
      expect(resolveLink('https://arjunguruji.vercel.app/audiobooks'), const AudiobooksTarget());
      expect(resolveLink('/audiobooks/'), const AudiobooksTarget());
    });

    test('/audiobooks/<bookId> opens the book', () {
      expect(resolveLink('https://arjunguruji.vercel.app/audiobooks/gurudaari'),
          const AudiobookTarget('gurudaari'));
    });

    test('/audiobooks/<bookId>/<chapter>, with or without ?t=', () {
      expect(resolveLink('https://arjunguruji.vercel.app/audiobooks/gurudaari/12'),
          const AudiobookChapterTarget('gurudaari', 12));
      expect(resolveLink('/audiobooks/gurudaari/0?t=95'),
          const AudiobookChapterTarget('gurudaari', 0, 95));
      expect(resolveLink('/audiobooks/gurudaari/3?t=abc'),
          const AudiobookChapterTarget('gurudaari', 3));
      expect(resolveLink('/audiobooks/gurudaari/3?t=-5'),
          const AudiobookChapterTarget('gurudaari', 3));
    });

    test('a chapter that is not a number opens the book', () {
      expect(resolveLink('/audiobooks/gurudaari/xyz'), const AudiobookTarget('gurudaari'));
    });

    test('other hosts with the same path still open in the app, but YouTube does not', () {
      expect(resolveLink('https://example.org/audiobooks'), const AudiobooksTarget());
      expect(resolveLink('https://www.youtube.com/audiobooks'), isA<ExternalTarget>());
    });
  });

  group('external', () {
    test('YouTube, Facebook and other sites go to the browser', () {
      for (final url in [
        'https://www.youtube.com/watch?v=abc',
        'https://youtu.be/abc',
        'https://www.facebook.com/somepage',
        'https://example.com/page',
      ]) {
        expect(resolveLink(url), ExternalTarget(Uri.parse(url)), reason: url);
      }
    });

    test('well-known sites are never read as the app, even with /events', () {
      const url = 'https://www.youtube.com/events/abc';
      expect(resolveLink(url), ExternalTarget(Uri.parse(url)));
      const fb = 'https://m.facebook.com/events/12345';
      expect(resolveLink(fb), ExternalTarget(Uri.parse(fb)));
    });

    test('other schemes go to the phone', () {
      expect(resolveLink('tel:+911234567890'), ExternalTarget(Uri.parse('tel:+911234567890')));
      expect(resolveLink('instagram://user?username=x'),
          ExternalTarget(Uri.parse('instagram://user?username=x')));
    });

    test('a web address typed without https gets one', () {
      expect(resolveLink('www.example.com/page'),
          ExternalTarget(Uri.parse('https://www.example.com/page')));
    });

    test('the site root and unknown paths are external', () {
      expect(resolveLink('https://arjunguruji.vercel.app'),
          ExternalTarget(Uri.parse('https://arjunguruji.vercel.app')));
      expect(resolveLink('https://arjunguruji.vercel.app/books'),
          ExternalTarget(Uri.parse('https://arjunguruji.vercel.app/books')));
    });
  });

  group('nothing', () {
    test('null, empty, blank and nonsense', () {
      expect(resolveLink(null), const NoTarget());
      expect(resolveLink(''), const NoTarget());
      expect(resolveLink('   '), const NoTarget());
      expect(resolveLink('hello world'), const NoTarget());
      expect(resolveLink('https://'), const NoTarget());
      expect(resolveLink('/'), const NoTarget());
    });
  });

  group('push taps', () {
    test('a link is resolved', () {
      expect(resolvePushTap({'link': 'https://arjunguruji.vercel.app/events/abc'}),
          const EventTarget('abc'));
    });

    test('no link opens the Notifications page', () {
      expect(resolvePushTap({'notificationId': 'n1', 'link': ''}), const NotificationsTarget());
      expect(resolvePushTap({'notificationId': 'n1'}), const NotificationsTarget());
      expect(resolvePushTap(null), const NotificationsTarget());
      expect(resolvePushTap({}), const NotificationsTarget());
    });

    test('a non-string link is ignored', () {
      expect(resolvePushTap({'link': 5}), const NotificationsTarget());
    });
  });

  group('panchang', () {
    test('the Panchang page, today or a given date', () {
      expect(resolveLink('https://arjunguruji.vercel.app/panchang'), const PanchangTarget());
      expect(resolveLink('/panchang?date=2026-10-10'), const PanchangTarget('2026-10-10'));
      expect(resolveLink('https://arjunguruji.vercel.app/panchang/?date=2026-10-10&city=Delhi'),
          const PanchangTarget('2026-10-10'));
    });

    test('an unreadable or out-of-range date means today', () {
      expect(resolveLink('/panchang?date=garbage'), const PanchangTarget());
      expect(resolveLink('/panchang?date=2026-02-30'), const PanchangTarget());
      expect(resolveLink('/panchang?date=1800-01-01'), const PanchangTarget());
    });
  });
}
