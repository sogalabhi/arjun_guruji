// Ports the website's test/audioData.test.js: empty titles and dropped tracks.
import 'package:flutter_test/flutter_test.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/audio.dart';
import 'package:arjun_guruji/features/AudioPlayer/domain/entity/category.dart';
import 'package:arjun_guruji/features/AudioPlayer/data/model/audio_model.dart';

AudioEntity track(String id,
        {String title = 'T',
        String url = 'https://x/a.mp3',
        String lyrics = ''}) =>
    AudioModel.fromJson(id, {
      'title': title,
      'audioUrl': url,
      'imageUrl': '',
      'lyrics': lyrics,
      'category': 'C'
    });

void main() {
  test('an empty title shows as Untitled track', () {
    expect(track('1', title: '').displayTitle, 'Untitled track');
    expect(track('1', title: '   ').displayTitle, 'Untitled track');
    expect(track('1', title: ' Arati ').displayTitle, 'Arati');
  });

  test('missing fields do not crash', () {
    final t = AudioModel.fromJson('x', {});
    expect(t.displayTitle, 'Untitled track');
    expect(t.isPlayable, isFalse);
    expect(t.hasLyrics, isFalse);
  });

  test('tracks without an audio URL are dropped, keeping the order', () {
    final kept = playableAudios([
      track('a'),
      track('b', url: ''),
      track('c', url: '   '),
      track('d'),
    ]);
    expect(kept.map((t) => t.id), ['a', 'd']);
  });

  test('lyrics tag only when there are lyrics', () {
    expect(track('a', lyrics: 'line').hasLyrics, isTrue);
    expect(track('a', lyrics: '  \n ').hasLyrics, isFalse);
  });

  test('track counts read naturally', () {
    expect(tracksLabel(0), '0 tracks');
    expect(tracksLabel(1), '1 track');
    expect(tracksLabel(5), '5 tracks');
    final c = CategoryEntity(
        id: 'c', name: 'C', imageUrl: '', audios: [track('a'), track('b')]);
    expect(c.trackCountLabel, '2 tracks');
  });
}
