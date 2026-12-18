import 'dart:io';

import 'package:arjun_guruji/features/Settings/data/datasource/settings_local_ds.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  test('a saved city that is not in the 69-city list falls back to Mysore; aliases are mapped', () async {
    final dir = Directory.systemTemp.createTempSync('panchang_city_test');
    addTearDown(() => dir.deleteSync(recursive: true));
    Hive.init(dir.path);
    final box = await Hive.openBox('settings_test');
    final ds = SettingsLocalDataSourceImpl(box);
    expect(ds.getSettings().panchangCity, 'Mysore');
    for (final (saved, expected) in [('London', 'Mysore'), ('Mysuru', 'Mysore'), ('bengaluru', 'Bangalore'), ('Pune', 'Pune'), ('', 'Mysore')]) {
      await box.put('panchangCity', saved);
      expect(ds.getSettings().panchangCity, expected, reason: saved);
    }
    await box.close();
  });
}
