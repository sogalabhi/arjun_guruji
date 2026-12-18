import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/core/reader/reading_palette.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_bloc.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_event.dart';
import 'package:arjun_guruji/features/AudioPlayer/presentation/bloc/global_audio_player_state.dart';
import 'package:arjun_guruji/features/Audiobooks/data/audiobook_catalog.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook_progress.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/segments.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/sleep_timer.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/widgets/audiobook_scaffold.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/widgets/listen_dock.dart';
import 'package:arjun_guruji/features/Audiobooks/presentation/widgets/listen_sheets.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_bloc.dart';
import 'package:arjun_guruji/features/Settings/presentation/bloc/settings_event.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// The sentence being read sits this far down the screen.
const double readLine = 0.34;

const _themeCycle = ['light', 'sepia', 'dark'];
const _themeNameKeys = {
  'light': 'reader.theme.light',
  'sepia': 'reader.theme.sepia',
  'dark': 'reader.theme.dark',
};

class _Span {
  final int block;
  final int start;
  final int end;
  const _Span(this.block, this.start, this.end);
}

/// The read-along screen (`/audiobooks/<bookId>/<chapter>`): the chapter's text with the
/// sentence being spoken lit, following the global player. [startSeconds] (`?t=`) opens
/// the chapter at that moment.
class ListenPage extends StatefulWidget {
  final String bookId;
  final int chapter;
  final double? startSeconds;
  final AudiobookCatalog? catalog;
  final AudiobookProgressStore? store;

  /// Opens the written book ("Read this chapter without audio"). Set by the app.
  final void Function(BuildContext context, String bookId, int audioChapter)?
      onRead;

  const ListenPage({
    super.key,
    required this.bookId,
    required this.chapter,
    this.startSeconds,
    this.catalog,
    this.store,
    this.onRead,
  });

  @override
  State<ListenPage> createState() => _ListenPageState();
}

class _ListenPageState extends State<ListenPage>
    with SingleTickerProviderStateMixin {
  late final AudiobookDeps _deps =
      AudiobookDeps(catalog: widget.catalog, store: widget.store);
  late final GlobalAudioPlayerBloc _bloc;

  Audiobook? _book;
  ChapterText? _text;
  Object? _error;
  late int _n = widget.chapter;
  List<Block> _blocks = const [];
  List<double> _marks = const [];
  List<_Span> _spans = const [];
  List<GlobalKey> _blockKeys = const [];
  List<TapGestureRecognizer> _taps = [];

  final ScrollController _scroll = ScrollController();
  final GlobalKey _viewportKey = GlobalKey();
  late final AnimationController _spring;
  static final SpringDescription _desc =
      SpringDescription.withDampingRatio(mass: 1, stiffness: 70, ratio: 1);

  final ValueNotifier<int> _current = ValueNotifier(-1);
  final ValueNotifier<double> _pos = ValueNotifier(0);
  final ValueNotifier<int> _away = ValueNotifier(0);
  bool _follow = true;
  bool _dragging = false;
  double _preview = 0;
  bool _wasAttached = false;
  GlobalAudioPlayerState? _state;
  int _token = 0;

  @override
  void initState() {
    super.initState();
    _bloc = context.read<GlobalAudioPlayerBloc>();
    _state = _bloc.state;
    _spring = AnimationController.unbounded(vsync: this)
      ..addListener(_onSpring);
    // Tells the bloc this screen is showing, which hides the mini player.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _bloc.add(const SetPlayerPageOpen(true));
    });
    _enter(widget.chapter, widget.startSeconds);
  }

  @override
  void dispose() {
    if (!_bloc.isClosed) _bloc.add(const SetPlayerPageOpen(false));
    _spring.dispose();
    _scroll.dispose();
    for (final t in _taps) {
      t.dispose();
    }
    _current.dispose();
    _pos.dispose();
    _away.dispose();
    super.dispose();
  }

  // ---- Opening a chapter ----

  Future<void> _enter(int n, double? at) async {
    final token = ++_token;
    if (_text != null || _error != null) {
      setState(() {
        _text = null;
        _error = null;
      });
    }
    _n = n;
    try {
      final book = _book ?? await _deps.catalog.book(widget.bookId);
      final text = book == null
          ? null
          : await _deps.catalog.chapterText(widget.bookId, n);
      if (!mounted || token != _token) return;
      if (book == null || text == null) {
        setState(() => _error = 'Chapter not found');
        return;
      }
      final start = at ?? resumeAt(text.chapter, _deps.store.of(book.id).of(n));
      _prepare(book, text, start);
      final idx = book.indexOf(n);
      final s = _bloc.state;
      final attached = _isAttached(s, book, idx);
      if (attached) {
        if (at != null && widget.startSeconds == at) {
          _bloc.add(SeekAudio(_dur(at)));
        }
      } else if (!s.isPlaying) {
        // Open it in the player, paused at the saved place, so the lock screen and
        // mini player know about it. Anything else playing is left alone until Play.
        _bloc.add(LoadAudio(category: book.queue, index: idx, at: _dur(start)));
      }
      _wasAttached = attached;
      _onPlayer(_bloc.state, initial: true);
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToCurrent());
    } catch (e) {
      if (mounted && token == _token) setState(() => _error = e);
    }
  }

  void _prepare(Audiobook book, ChapterText text, double start) {
    for (final t in _taps) {
      t.dispose();
    }
    _book = book;
    _text = text;
    _preview = start;
    _blocks = buildBlocks(text.segments);
    _marks = paragraphMarks(text.segments, _blocks, text.chapter.duration);
    _blockKeys = [for (final _ in _blocks) GlobalKey()];
    final spans =
        List<_Span>.filled(text.segments.length, const _Span(0, 0, 0));
    for (var b = 0; b < _blocks.length; b++) {
      var offset = 0;
      for (final i in _blocks[b].items) {
        final len = _display(text.segments[i], _blocks[b].kind).length;
        spans[i] = _Span(b, offset, offset + len);
        offset += len + 1; // the space after the sentence
      }
    }
    _spans = spans;
    _taps = [
      for (var i = 0; i < text.segments.length; i++)
        TapGestureRecognizer()..onTap = () => _jumpTo(i),
    ];
    _follow = true;
    _away.value = 0;
    _current.value = -1;
    _pos.value = start;
    setState(() {});
  }

  static String _display(Segment s, BlockKind kind) =>
      kind == BlockKind.verse ? verseLines(s.text).join('\n') : s.text;

  static Duration _dur(double seconds) =>
      Duration(milliseconds: (seconds * 1000).round());

  bool _isAttached(GlobalAudioPlayerState s, Audiobook book, int idx) =>
      s.currentCategory?.id == book.categoryId && s.currentIndex == idx;

  bool get _attached {
    final b = _book;
    final s = _state;
    return b != null && s != null && _isAttached(s, b, b.indexOf(_n));
  }

  // ---- The player moves, the text follows ----

  void _onPlayer(GlobalAudioPlayerState s, {bool initial = false}) {
    _state = s;
    final book = _book;
    final text = _text;
    if (book == null || text == null) return;
    final idx = book.indexOf(_n);
    final attached = _isAttached(s, book, idx);
    // The player carried on to another chapter (end of chapter, Next): bring the text along.
    if (!initial &&
        _wasAttached &&
        !attached &&
        s.currentCategory?.id == book.categoryId &&
        s.currentIndex >= 0 &&
        s.currentIndex < book.chapters.length) {
      _enter(book.chapters[s.currentIndex].n,
          s.currentPosition.inMilliseconds / 1000);
      return;
    }
    _wasAttached = attached;
    if (_dragging) return;
    _setPos(attached ? s.currentPosition.inMilliseconds / 1000 : _preview);
  }

  void _setPos(double t) {
    _pos.value = t;
    final segs = _text?.segments;
    if (segs == null) return;
    final c = t > 0.05 ? segmentAt(segs, t) : -1;
    final before = _current.value;
    if (c == before) return;
    _current.value = c;
    if (c < 0 || !_scroll.hasClients) return;
    if (!_follow && before >= 0 && _isVisible(before)) {
      // The listener is looking at the sentence that just finished: keep following.
      _follow = true;
      _away.value = 0;
    }
    if (_follow) _glideTo(c);
  }

  // ---- Following the voice ----

  ({double top, double bottom})? _rectOf(int i) {
    if (i < 0 || i >= _spans.length) return null;
    final sp = _spans[i];
    final ro = _blockKeys[sp.block].currentContext?.findRenderObject();
    if (ro is! RenderParagraph || !ro.hasSize) return null;
    final boxes = ro.getBoxesForSelection(
        TextSelection(baseOffset: sp.start, extentOffset: sp.end));
    if (boxes.isEmpty) return null;
    final origin = ro.localToGlobal(Offset.zero).dy;
    var top = boxes.first.top, bottom = boxes.first.bottom;
    for (final b in boxes) {
      if (b.top < top) top = b.top;
      if (b.bottom > bottom) bottom = b.bottom;
    }
    return (top: origin + top, bottom: origin + bottom);
  }

  RenderBox? get _viewport =>
      _viewportKey.currentContext?.findRenderObject() as RenderBox?;

  bool _isVisible(int i) {
    final r = _rectOf(i);
    final v = _viewport;
    if (r == null || v == null) return false;
    final vTop = v.localToGlobal(Offset.zero).dy;
    return r.bottom > vTop && r.top < vTop + v.size.height;
  }

  double? _targetFor(int i) {
    final r = _rectOf(i);
    final v = _viewport;
    if (r == null || v == null || !_scroll.hasClients) return null;
    final vTop = v.localToGlobal(Offset.zero).dy;
    final p = _scroll.position;
    return (_scroll.offset + (r.top - vTop) - v.size.height * readLine)
        .clamp(p.minScrollExtent, p.maxScrollExtent);
  }

  void _glideTo(int i) {
    final target = _targetFor(i);
    if (target == null) return;
    if (Motion.reduced(context)) {
      _spring.stop();
      _scroll.jumpTo(target);
      return;
    }
    // A critically damped spring that keeps its speed when the target moves, so
    // back-to-back sentences flow into one smooth curve.
    final moving = _spring.isAnimating;
    final v = moving ? _spring.velocity : 0.0;
    if (!moving) _spring.value = _scroll.offset;
    _spring.animateWith(SpringSimulation(_desc, _spring.value, target, v));
  }

  void _onSpring() {
    if (!_scroll.hasClients) return;
    final p = _scroll.position;
    _scroll.jumpTo(_spring.value.clamp(p.minScrollExtent, p.maxScrollExtent));
  }

  void _jumpToCurrent() {
    if (!mounted || !_scroll.hasClients) return;
    final c = _current.value;
    final target = _targetFor(c < 0 ? 0 : c);
    if (target != null && c >= 0) _scroll.jumpTo(target);
  }

  bool _onScroll(ScrollNotification n) {
    final byHand = (n is ScrollStartNotification && n.dragDetails != null) ||
        (n is ScrollUpdateNotification && n.dragDetails != null);
    if (byHand) {
      _spring.stop();
      _follow = false;
    }
    if (!_follow) _updateAway();
    return false;
  }

  void _updateAway() {
    final c = _current.value;
    if (c < 0) {
      _away.value = 0;
      return;
    }
    final r = _rectOf(c);
    final v = _viewport;
    if (r == null || v == null) return;
    final vTop = v.localToGlobal(Offset.zero).dy;
    _away.value = _isVisible(c) ? 0 : (r.top < vTop ? -1 : 1);
  }

  void _backToNow() {
    _follow = true;
    _away.value = 0;
    _glideTo(_current.value < 0 ? 0 : _current.value);
  }

  // ---- Controls ----

  void _jumpTo(int i) {
    final book = _book, text = _text;
    if (book == null || text == null) return;
    _follow = true;
    _away.value = 0;
    final at = _dur(text.segments[i].start);
    _bloc.add(PlayAudio(
        category: book.queue,
        index: book.indexOf(_n),
        fresh: !_attached,
        at: at));
    if (!_attached) _preview = text.segments[i].start;
  }

  void _toggle(bool playing) {
    final book = _book;
    if (book == null) return;
    if (_attached) {
      _bloc.add(playing && !_state!.hasError ? PauseAudio() : ResumeAudio());
    } else {
      _bloc.add(PlayAudio(
          category: book.queue,
          index: book.indexOf(_n),
          fresh: true,
          at: _dur(_preview)));
    }
  }

  void _seek(double t) {
    final d = _text?.chapter.duration ?? 0;
    final v = t.clamp(0.0, d > 0.5 ? d - 0.5 : d);
    if (_attached) {
      _bloc.add(SeekAudio(_dur(v)));
    } else {
      _preview = v;
      _setPos(v);
    }
  }

  void _skip(int seconds) => _seek(_pos.value + seconds);

  void _goChapter(int n) {
    final book = _book;
    if (book == null) return;
    final j = book.indexOf(n);
    if (j < 0) return;
    final start =
        _dur(resumeAt(book.chapters[j], _deps.store.of(book.id).of(n)));
    if (_attached) {
      final s = _state!;
      if (s.isPlaying) {
        _bloc.add(
            PlayAudio(category: book.queue, index: j, fresh: true, at: start));
      } else {
        _bloc.add(LoadAudio(category: book.queue, index: j, at: start));
      }
    } else {
      _enter(n, null);
    }
  }

  void _cycleTheme(String current) {
    final next = _themeCycle[(_themeCycle.indexOf(current) + 1) % 3];
    context.read<SettingsBloc>().add(UpdateTheme(next));
  }

  // ---- Building ----

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsBloc>().state.settings;
    final palette = ReadingPalette.of(settings.readingTheme);
    final book = _book;
    final text = _text;
    final bookChapter = book?.bookChapterFor(_n);

    return BlocListener<GlobalAudioPlayerBloc, GlobalAudioPlayerState>(
      listener: (_, s) => _onPlayer(s),
      child: Scaffold(
        backgroundColor: palette.background,
        appBar: AppBar(
          backgroundColor: palette.bar,
          foregroundColor: palette.ink,
          elevation: 0,
          toolbarHeight: 60,
          systemOverlayStyle: palette.brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          titleSpacing: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(book?.title ?? context.tr('ab.label'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontFamily: 'notosanskannada',
                      color: palette.ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w600)),
              Text(context.tr('ab.chapter', {'n': _n}),
                  style: TextStyle(color: palette.muted, fontSize: 14)),
            ],
          ),
          actions: [
            if (bookChapter != null && (widget.onRead != null))
              TextButton.icon(
                onPressed: () => widget.onRead!(context, widget.bookId, _n),
                icon: const Icon(Icons.menu_book_outlined, size: 22),
                label: Text(context.tr('common.read'), style: const TextStyle(fontSize: 16)),
                style: TextButton.styleFrom(
                    foregroundColor: palette.ink,
                    minimumSize: const Size(48, 48)),
              ),
            IconButton(
              tooltip: context.tr(_themeNameKeys[settings.readingTheme] ?? 'settings.background'),
              onPressed: () => _cycleTheme(settings.readingTheme),
              icon: Icon(switch (settings.readingTheme) {
                'dark' => Icons.dark_mode_outlined,
                'sepia' => Icons.menu_book_outlined,
                _ => Icons.light_mode_outlined,
              }),
              iconSize: 26,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
          ],
        ),
        body: text == null || book == null
            ? _placeholder(palette)
            : Column(
                children: [
                  Expanded(child: _reader(palette, settings, book, text)),
                  ListenDock(
                    palette: palette,
                    book: book,
                    chapter: text.chapter,
                    marks: _marks,
                    position: _pos,
                    onToggle: _toggle,
                    onSeekStart: () => _dragging = true,
                    onSeekPreview: (t) => _pos.value = t,
                    onSeekEnd: (t) {
                      _dragging = false;
                      _seek(t);
                    },
                    onSkip: _skip,
                    onChapter: _goChapter,
                    onSpeed: (s) => _bloc.add(SetAudiobookSpeed(nextSpeed(s))),
                    onSleep: () => showSleepSheet(context, palette, _bloc),
                    onChapters: () => showChapterSheet(
                        context, palette, book, _n, _deps.store, _goChapter),
                    onRetry: () => _bloc.add(ResumeAudio()),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _placeholder(ReadingPalette palette) {
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
                _error is String
                    ? context.tr('ab.chapterNotFound')
                    : context.tr('ab.openError'),
                style: TextStyle(color: palette.ink, fontSize: 18)),
            const SizedBox(height: 16),
            if (_error is! String)
              OutlinedButton.icon(
                onPressed: () => _enter(_n, null),
                icon: const Icon(Icons.refresh),
                label: Text(context.tr('common.tryAgain'), style: const TextStyle(fontSize: 16)),
                style: OutlinedButton.styleFrom(
                    foregroundColor: palette.ink,
                    minimumSize: const Size(48, 48)),
              ),
          ],
        ),
      );
    }
    return const Center(child: CircularProgressIndicator());
  }

  Widget _reader(ReadingPalette palette, dynamic settings, Audiobook book,
      ChapterText text) {
    final family =
        settings.fontStyle == 'serif' ? 'notoserifkannada' : 'notosanskannada';
    final size = (settings.fontSize as double).clamp(16.0, 40.0);
    final segs = text.segments;
    final idx = book.indexOf(_n);
    final next = idx + 1 < book.chapters.length ? book.chapters[idx + 1] : null;

    return Stack(
      key: _viewportKey,
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                              context.tr('ab.chapterMinutes', {'n': _n, 'm': (text.chapter.duration / 60).round()}),
                              style: TextStyle(
                                  color: palette.muted,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.2)),
                        ),
                      ),
                      ValueListenableBuilder<int>(
                        valueListenable: _current,
                        builder: (context, current, _) => Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var b = 0; b < _blocks.length; b++)
                              _block(b, segs, current, palette, family, size),
                          ],
                        ),
                      ),
                      if (next != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 32),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              onTap: () => _goChapter(next.n),
                              child: Container(
                                constraints:
                                    const BoxConstraints(minHeight: 64),
                                decoration: BoxDecoration(
                                    border: Border(
                                        top: BorderSide(color: palette.line))),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(context.tr('ab.upNext', {'n': next.n}),
                                              style: TextStyle(
                                                  color: palette.accentLine,
                                                  fontSize: 14)),
                                          Text(next.title,
                                              style: TextStyle(
                                                  fontFamily: 'notosanskannada',
                                                  color: palette.ink,
                                                  fontSize: 18,
                                                  fontWeight: FontWeight.w600)),
                                        ],
                                      ),
                                    ),
                                    Icon(Icons.skip_next_rounded,
                                        color: palette.ink, size: 28),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      // Room for the last sentence to reach the reading line.
                      SizedBox(height: box.maxHeight * (1 - readLine)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 12,
          child: ValueListenableBuilder<int>(
            valueListenable: _away,
            builder: (context, away, _) =>
                _BackToNow(palette: palette, away: away, onPressed: _backToNow),
          ),
        ),
      ],
    );
  }

  Widget _block(int b, List<Segment> segs, int current, ReadingPalette palette,
      String family, double size) {
    final block = _blocks[b];
    final kind = block.kind;
    Color colorFor(int i) {
      if (current < 0 || i == current) {
        return i == current && kind == BlockKind.heading
            ? palette.accentLine
            : palette.ink;
      }
      return Color.lerp(
          palette.background, palette.ink, i < current ? 0.72 : 0.55)!;
    }

    final children = <InlineSpan>[];
    for (final i in block.items) {
      final isCurrent = i == current;
      children.add(TextSpan(
        text: _display(segs[i], kind) + (i == block.items.last ? '' : ' '),
        recognizer: _taps[i],
        style: TextStyle(
          color: colorFor(i),
          backgroundColor: isCurrent ? palette.accentWash : null,
        ),
      ));
    }
    final base = TextStyle(
      fontFamily: kind == BlockKind.verse ? 'notoserifkannada' : family,
      fontSize: kind == BlockKind.heading ? size * 1.12 : size,
      height: kind == BlockKind.verse ? 2.0 : 1.85,
      fontWeight: kind == BlockKind.heading ? FontWeight.w700 : FontWeight.w400,
      color: palette.ink,
    );
    return Padding(
      padding: EdgeInsets.only(
          top: kind == BlockKind.para ? 0 : size * 0.4,
          bottom: kind == BlockKind.para ? size * 1.0 : size * 1.1),
      child: RichText(
        key: _blockKeys[b],
        textAlign: kind == BlockKind.para ? TextAlign.start : TextAlign.center,
        textScaler: MediaQuery.textScalerOf(context),
        text: TextSpan(style: base, children: children),
      ),
    );
  }
}

class _BackToNow extends StatelessWidget {
  final ReadingPalette palette;
  final int away;
  final VoidCallback onPressed;
  const _BackToNow(
      {required this.palette, required this.away, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final shown = away != 0;
    final reduced = Motion.reduced(context);
    return IgnorePointer(
      ignoring: !shown,
      child: AnimatedSlide(
        duration: reduced ? Duration.zero : const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        offset: shown ? Offset.zero : const Offset(0, 0.6),
        child: AnimatedOpacity(
          duration: reduced ? Duration.zero : const Duration(milliseconds: 200),
          opacity: shown ? 1 : 0,
          child: Center(
            child: Semantics(
              button: true,
              excludeSemantics: true,
              label: context.tr('ab.backToNow'),
              child: Material(
                color: palette.bubbleBg,
                borderRadius: BorderRadius.circular(28),
                elevation: 3,
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  onTap: onPressed,
                  child: Container(
                    constraints:
                        const BoxConstraints(minHeight: 48, minWidth: 48),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                            away < 0
                                ? Icons.arrow_upward_rounded
                                : Icons.arrow_downward_rounded,
                            color: palette.bubbleFg,
                            size: 22),
                        const SizedBox(width: 8),
                        Text(context.tr('ab.backToNow'),
                            style: TextStyle(
                                color: palette.bubbleFg,
                                fontSize: 16,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
