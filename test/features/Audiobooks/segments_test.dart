import 'dart:convert';
import 'dart:io';

import 'package:arjun_guruji/features/Audiobooks/domain/segments.dart';
import 'package:flutter_test/flutter_test.dart';

Segment seg(double start, double end, [String role = 'N']) =>
    Segment(start: start, end: end, role: role, text: 'x');

void main() {
  test('segmentAt keeps the previous sentence lit in the pause between two',
      () {
    final s = [seg(0, 2), seg(2.35, 4), seg(5, 6)];
    expect(segmentAt(s, -1), -1);
    expect(segmentAt(s, 0), 0);
    expect(segmentAt(s, 2.2), 0);
    expect(segmentAt(s, 2.35), 1);
    expect(segmentAt(s, 4.6), 1);
    expect(segmentAt(s, 99), 2);
    expect(segmentAt(const [], 3), -1);
  });

  test(
      'buildBlocks splits paragraphs on the longer pause and gives headings and verses their own block',
      () {
    final s = [
      seg(0, 1, 'H'),
      seg(2.2, 3),
      seg(3.35, 4, 'G'),
      seg(4.8, 5),
      seg(6.2, 7, 'V'),
      seg(8.2, 9),
    ];
    expect(
      buildBlocks(s).map((b) => [b.kind, b.items]).toList(),
      [
        [
          BlockKind.heading,
          [0]
        ],
        [
          BlockKind.para,
          [1, 2]
        ],
        [
          BlockKind.para,
          [3]
        ],
        [
          BlockKind.verse,
          [4]
        ],
        [
          BlockKind.para,
          [5]
        ],
      ],
    );
  });

  test('verseLines breaks on single bars and keeps the closing double bar', () {
    expect(verseLines('ಅ | ಆ | ಇ | ಈ ||'), ['ಅ', 'ಆ', 'ಇ', 'ಈ ||']);
    expect(verseLines('| ನಮಾಮಿ |'), ['ನಮಾಮಿ']);
  });

  test('paragraphMarks are fractions of the chapter at each new block', () {
    final s = [seg(0, 1, 'H'), seg(2.2, 3), seg(5, 6)];
    final blocks = buildBlocks(s);
    final marks = paragraphMarks(s, blocks, 10);
    expect(marks.length, 2);
    expect(marks[0], closeTo(0.22, 1e-9));
    expect(marks[1], closeTo(0.5, 1e-9));
    expect(paragraphMarks(s, blocks, 0), isEmpty);
  });

  test(
      'Gurudaari chapter 8 groups into the three paragraphs plus heading and closing lines',
      () {
    final json = jsonDecode(
        File('assets/audiobooks/gurudaari/chap8.json').readAsStringSync());
    final segments = [
      for (final s in json['segments'] as List) Segment.fromJson(s)
    ];
    expect(buildBlocks(segments).map((b) => b.kind).toList(), [
      BlockKind.heading,
      BlockKind.para,
      BlockKind.para,
      BlockKind.para,
      BlockKind.para,
      BlockKind.para,
    ]);
  });
}
