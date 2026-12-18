import 'dart:typed_data';

import 'package:arjun_guruji/core/motion/motion.dart';
import 'package:arjun_guruji/core/search/search.dart';
import 'package:arjun_guruji/core/widgets/brand_colors.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/Search/data/search_sources.dart';
import 'package:arjun_guruji/features/Search/domain/search_source.dart';
import 'package:flutter/material.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';
import 'package:arjun_guruji/core/i18n/tr.dart';

/// One box that searches the titles of every book, astottara, audio track and
/// lyric, best matches first (the website's /search).
///
/// Each source loads on its own: results from the ones that have loaded show
/// at once, and one that failed says so with its own Try again.
class SearchPage extends StatefulWidget {
  /// What the box starts with (a `/search?q=` link).
  final String initialQuery;

  /// Where results come from. Defaults to [defaultSearchSources]; tests pass
  /// their own.
  final List<SearchSource> Function()? sources;

  const SearchPage({super.key, this.initialQuery = '', this.sources});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SourceState {
  final SearchSource source;
  List<SearchEntry>? entries;
  bool loading = true;
  bool failed = false;
  _SourceState(this.source);
}

class _SearchPageState extends State<SearchPage> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialQuery);
  late final FocusNode _focus = FocusNode();
  late String _query = widget.initialQuery;
  List<_SourceState> _states = [];
  Object? _setupError;

  @override
  void initState() {
    super.initState();
    try {
      _states = [
        for (final s in (widget.sources ?? defaultSearchSources)())
          _SourceState(s),
      ];
    } catch (e) {
      // A source that cannot even be set up (data layer not ready).
      _setupError = e;
    }
    for (final state in _states) {
      _load(state);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _load(_SourceState state) async {
    state.failed = false;
    List<SearchEntry>? cached;
    try {
      cached = state.source.cached?.call();
    } catch (_) {}
    if (cached != null && cached.isNotEmpty) {
      state.entries = cached;
      if (!state.source.refreshWhenCached) {
        state.loading = false;
        if (mounted) setState(() {});
        return;
      }
    }
    state.loading = state.entries == null;
    if (mounted) setState(() {});
    try {
      final fresh = await state.source.load();
      if (!mounted) return;
      setState(() {
        state.entries = fresh;
        state.loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        // Entries from the phone stay usable when a refresh fails.
        state.failed = state.entries == null;
        state.loading = false;
      });
    }
  }

  void _retry({bool onlyFailed = true}) {
    for (final state in _states) {
      if (!onlyFailed || state.failed) _load(state);
    }
  }

  void _setQuery(String value) => setState(() => _query = value);

  void _clear() {
    _controller.clear();
    _setQuery('');
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GradientAppBar(title: context.tr('nav.search')),
      body: GradientBackground(
        child: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: _SearchField(
                  controller: _controller,
                  focusNode: _focus,
                  onChanged: _setQuery,
                  onClear: _clear,
                ),
              ),
              Expanded(child: _body(context)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final searching = _query.trim().isNotEmpty;
    final loading = _states.any((s) => s.loading);
    final failed = _states.where((s) => s.failed).toList();
    final allFailed =
        _setupError != null || (_states.isNotEmpty && _states.every((s) => s.failed));

    if (allFailed) {
      return _Message(
        icon: Icons.cloud_off_rounded,
        title: context.tr('search.loadFailTitle'),
        message: context.tr('search.loadFailMessage'),
        action: _TryAgain(onPressed: () {
          if (_setupError != null) {
            setState(() {
              _setupError = null;
              _states = [
                for (final s in (widget.sources ?? defaultSearchSources)())
                  _SourceState(s),
              ];
            });
            for (final state in _states) {
              _load(state);
            }
          } else {
            _retry();
          }
        }),
      );
    }

    if (!searching) {
      return _Message(
        icon: Icons.search_rounded,
        title: context.tr('search.emptyTitle'),
        message: context.tr('search.emptyMessage'),
      );
    }

    final all = [
      for (final s in _states) ...?s.entries,
    ];
    final found = searchTitles(all, _query, (e) => e.title);

    if (found.isEmpty) {
      if (loading) {
        return _Message(
          icon: Icons.hourglass_empty_rounded,
          title: context.tr('search.searching'),
          message: context.tr('search.loadingLists'),
          busy: true,
        );
      }
      return ListView(
        children: [
          for (final s in failed) _FailedSource(state: s, onRetry: () => _load(s)),
          _Message(
            icon: Icons.search_off_rounded,
            title: context.tr('search.nothingFound'),
          ),
        ],
      );
    }

    return ListView.builder(
      // Room to scroll the last result above the mini player.
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: found.length + 1 + failed.length,
      itemBuilder: (context, i) {
        if (i < failed.length) {
          return _FailedSource(state: failed[i], onRetry: () => _load(failed[i]));
        }
        i -= failed.length;
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr.plural('search.count', found.length),
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ),
                if (loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white70),
                  ),
              ],
            ),
          );
        }
        return _ResultRow(entry: found[i - 1]);
      },
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      focusNode: focusNode,
      autofocus: true,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      style: const TextStyle(color: Colors.white, fontSize: 18),
      decoration: InputDecoration(
        hintText: context.tr('home.search'),
        hintStyle: const TextStyle(color: Colors.white60, fontSize: 18),
        prefixIcon: const Icon(Icons.search_rounded, color: Colors.white70, size: 26),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: context.tr('common.clear'),
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                  onPressed: onClear,
                ),
        ),
        filled: true,
        fillColor: Colors.white.withAlpha((0.12 * 255).toInt()),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(30),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

/// "Audio · Arati": the kind of thing in the app language, then the category
/// as it is in the data.
String _sectionText(String section, Tr tr) {
  final cut = section.indexOf(' · ');
  final kind = cut < 0 ? section : section.substring(0, cut);
  final key = switch (kind) {
    'Book' => 'search.sec.book',
    'Astottara' => 'search.sec.astottara',
    'Audio' => 'search.sec.audio',
    'Lyrics' => 'search.sec.lyrics',
    _ => null,
  };
  if (key == null) return section;
  return cut < 0 ? tr(key) : '${tr(key)}${section.substring(cut)}';
}

String _sourceName(SearchSource source, Tr tr) {
  final key = 'search.src.${source.id}';
  final text = tr(key);
  return text == key ? source.label : text;
}

class _ResultRow extends StatelessWidget {
  final SearchEntry entry;
  const _ResultRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${entry.title}, ${_sectionText(entry.section, context.tr)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () {
          Haptics.tap();
          entry.open(context);
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: 72),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.white24)),
          ),
          child: Row(
            children: [
              _Thumb(url: entry.imageUrl, bytes: entry.imageBytes),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(entry.icon, size: 16, color: Brand.yellow),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            _sectionText(entry.section, context.tr),
                            style: const TextStyle(color: Colors.white70, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  final String url;
  final Uint8List? bytes;
  const _Thumb({required this.url, required this.bytes});

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => Container(
          decoration: const BoxDecoration(gradient: Brand.gradient),
          child: const Icon(Icons.image_outlined, color: Colors.white54),
        );
    Widget image;
    if (bytes != null && bytes!.isNotEmpty) {
      image = Image.memory(bytes!,
          fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder());
    } else if (url.isNotEmpty) {
      image = Image.network(url,
          fit: BoxFit.cover, errorBuilder: (_, __, ___) => placeholder());
    } else {
      image = placeholder();
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(width: 56, height: 56, child: image),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;
  final bool busy;

  const _Message({
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (busy)
              const SizedBox(
                width: 40,
                height: 40,
                child: CircularProgressIndicator(color: Colors.white),
              )
            else
              Icon(icon, size: 48, color: Colors.white70),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.4),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}

class _TryAgain extends StatelessWidget {
  final VoidCallback onPressed;
  const _TryAgain({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.refresh_rounded),
      label: Text(context.tr('common.tryAgain'), style: const TextStyle(fontSize: 18)),
      style: FilledButton.styleFrom(
        backgroundColor: Brand.yellow,
        foregroundColor: Brand.navy,
        minimumSize: const Size(160, 52),
      ),
    );
  }
}

/// One source that could not load, above the results from the others.
class _FailedSource extends StatelessWidget {
  final _SourceState state;
  final VoidCallback onRetry;
  const _FailedSource({required this.state, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.white38),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.tr('search.sectionError', {'section': _sourceName(state.source, context.tr)}),
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, color: Brand.yellow),
            label: Text(context.tr('common.tryAgain'),
                style: const TextStyle(color: Brand.yellow, fontSize: 16)),
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
          ),
        ],
      ),
    );
  }
}
