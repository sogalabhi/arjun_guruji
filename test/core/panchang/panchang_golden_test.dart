// Compares the Dart Panchang engine with golden output of the website's
// JavaScript engine (tool/panchang_fixtures/generate.mjs). Every field is
// compared: names exactly, times within 60 seconds (the website's own
// tolerance against published almanacs is 30 seconds).
import 'package:flutter_test/flutter_test.dart';

import 'golden_support.dart';

const double toleranceSeconds = 60;

void main() {
  for (final file in ['mysuru_2025_2027.json.gz', 'cities.json.gz', 'edge_cases.json.gz']) {
    test('matches the website engine: $file', () {
      final records = loadFixture(file);
      final drift = Drift();
      final problems = <String>[];
      for (final r in records) {
        problems.addAll(compareRecord(r, drift));
      }
      // ignore: avoid_print
      print('${records.length} records. ${drift.report(file)}');
      expect(problems.take(20).toList(), isEmpty, reason: '${problems.length} name/count mismatches');
      expect(drift.worst, lessThanOrEqualTo(toleranceSeconds), reason: drift.report(file));
    }, timeout: const Timeout(Duration(minutes: 10)));
  }
}
