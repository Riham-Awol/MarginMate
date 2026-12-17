import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every English string must have an Amharic translation (and no stray keys),
/// and placeholders must match so translations can't crash at runtime.
void main() {
  Map<String, dynamic> load(String name) => jsonDecode(File('lib/core/l10n/$name').readAsStringSync()) as Map<String, dynamic>;
  Iterable<String> keys(Map<String, dynamic> m) => m.keys.where((k) => !k.startsWith('@'));
  final en = load('app_en.arb');
  final am = load('app_am.arb');

  /// Placeholders declared for a key in the English template (`@key.placeholders`).
  Set<String> declared(String key) => ((en['@$key'] as Map<String, dynamic>?)?['placeholders'] as Map<String, dynamic>? ?? {}).keys.toSet();

  test('same keys in English and Amharic', () {
    expect(keys(am).toSet().difference(keys(en).toSet()), isEmpty, reason: 'keys only in Amharic');
    expect(keys(en).toSet().difference(keys(am).toSet()), isEmpty, reason: 'keys missing in Amharic');
  });

  test('no empty translations', () {
    for (final k in keys(am)) {
      expect((am[k] as String).trim(), isNotEmpty, reason: k);
    }
  });

  test('every declared placeholder is used in both languages', () {
    for (final k in keys(en)) {
      for (final p in declared(k)) {
        expect((en[k] as String).contains('{$p'), isTrue, reason: 'en $k uses {$p}');
        expect((am[k] as String).contains('{$p'), isTrue, reason: 'am $k uses {$p}');
      }
    }
  });
}
