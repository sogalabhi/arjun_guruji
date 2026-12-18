import 'package:flutter/widgets.dart';

import 'tr.dart';

/// Puts the chosen language above the whole app so every screen can read it.
/// Outside a scope (as in most widget tests) text is English.
class LanguageScope extends InheritedWidget {
  const LanguageScope({super.key, required this.tr, required super.child});

  final Tr tr;

  static Tr of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<LanguageScope>()?.tr ?? Tr.en;

  /// Like `of`, but without subscribing: for initState and one-off reads.
  static Tr read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<LanguageScope>()?.tr ?? Tr.en;

  @override
  bool updateShouldNotify(LanguageScope oldWidget) => oldWidget.tr != tr;
}

/// `context.tr('nav.books')`, `context.tr('today.until', {'when': x})`,
/// `context.tr.plural('events.photoCount', n)`, `context.tr.lang`.
extension TrContext on BuildContext {
  Tr get tr => LanguageScope.of(this);
}
