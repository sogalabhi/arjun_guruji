// Pure helpers for the read-along view, ported from the website's
// `src/features/audiobook/segments.js`. No Flutter imports.
//
// A chapter's timestamps are sentence-level segments: start, end, role, text, spoken?.
// Inside a paragraph the narrator pauses about 0.35 s between sentences; between paragraphs
// about 0.8 s; around headings and verses 1.0 to 1.3 s. A gap of [paraGap] or more starts a
// new paragraph.

/// One timed sentence. Times are seconds within the chapter's mp3.
class Segment {
  final double start;
  final double end;

  /// H heading, N narrator, V verse, G gurus, M Arjuna/men, F women.
  final String role;
  final String text;

  /// How it was read when that differs from [text].
  final String? spoken;

  const Segment({
    required this.start,
    required this.end,
    required this.role,
    required this.text,
    this.spoken,
  });

  factory Segment.fromJson(Map<String, dynamic> json) => Segment(
        start: (json['start'] as num).toDouble(),
        end: (json['end'] as num).toDouble(),
        role: json['role'] as String? ?? 'N',
        text: json['text'] as String? ?? '',
        spoken: json['spoken'] as String?,
      );
}

const double paraGap = 0.7;

enum BlockKind { heading, verse, para }

class Block {
  final BlockKind kind;
  final List<int> items;
  Block(this.kind) : items = [];
}

BlockKind _kindOf(String role) => role == 'H'
    ? BlockKind.heading
    : role == 'V'
        ? BlockKind.verse
        : BlockKind.para;

/// Groups sentences into headings, verses and paragraphs.
List<Block> buildBlocks(List<Segment> segments) {
  final blocks = <Block>[];
  Block? current;
  for (var i = 0; i < segments.length; i++) {
    final s = segments[i];
    final kind = _kindOf(s.role);
    final gap = i > 0 ? s.start - segments[i - 1].end : double.infinity;
    if (current == null ||
        kind != BlockKind.para ||
        current.kind != BlockKind.para ||
        gap >= paraGap) {
      current = Block(kind);
      blocks.add(current);
    }
    current.items.add(i);
  }
  return blocks;
}

/// Index of the sentence being read at time [t] (seconds). In the silence between two
/// sentences the previous one stays lit, so the highlight never blinks off.
/// -1 before the first one.
int segmentAt(List<Segment> segments, double t) {
  var lo = 0;
  var hi = segments.length - 1;
  var found = -1;
  while (lo <= hi) {
    final mid = (lo + hi) >> 1;
    if (segments[mid].start <= t + 0.04) {
      found = mid;
      lo = mid + 1;
    } else {
      hi = mid - 1;
    }
  }
  return found;
}

final RegExp _singleBar = RegExp(r'(?<!\|)\|(?!\|)');

/// Verse text uses "|" between lines and "||" at the end: break on the single bars only.
List<String> verseLines(String text) => text
    .split(_singleBar)
    .map((l) => l.trim())
    .where((l) => l.isNotEmpty)
    .toList();

/// Paragraph start times, as fractions of the chapter, for the ticks on the progress bar.
List<double> paragraphMarks(
    List<Segment> segments, List<Block> blocks, double duration) {
  if (!(duration > 0)) return const [];
  return [
    for (final b in blocks.skip(1)) segments[b.items.first].start / duration,
  ];
}
