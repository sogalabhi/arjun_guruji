import 'dart:async';
import 'dart:collection';
import 'dart:isolate';

import 'package:arjun_guruji/core/panchang/panchang_engine.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

/// Calculates one day's Panchang. Replaceable in tests.
typedef PanchangLoader = Future<PanchangDay?> Function(String dateKey, String city, {bool detailed});

/// Widget tests cannot wait for a real isolate; they calculate in place.
@visibleForTesting
bool panchangInlineForTests = false;

final LinkedHashMap<String, Future<PanchangDay?>> _cache = LinkedHashMap();

/// Calculates the Panchang off the UI thread (the astronomy takes a few
/// milliseconds on a fast phone, more on a slow one) and remembers the last
/// few days, so paging back and forth is instant. Fully offline.
Future<PanchangDay?> loadPanchang(String dateKey, String city, {bool detailed = true}) {
  if (panchangInlineForTests) return Future.value(PanchangEngine.getForKey(dateKey, city, detailed: detailed));
  final key = '$dateKey|$city|$detailed';
  final cached = _cache.remove(key);
  if (cached != null) {
    _cache[key] = cached;
    return cached;
  }
  final future = Isolate.run(() => PanchangEngine.getForKey(dateKey, city, detailed: detailed));
  // Do not keep a failed calculation: a retry should run again.
  future.catchError((Object _) {
    _cache.remove(key);
    return null;
  });
  _cache[key] = future;
  while (_cache.length > 24) {
    _cache.remove(_cache.keys.first);
  }
  return future;
}
