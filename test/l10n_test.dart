import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kiroween/l10n/content.dart';

void main() {
  test('ARB files have the same message keys', () {
    Set<String> keys(String path) => (jsonDecode(File(path).readAsStringSync())
            as Map<String, dynamic>)
        .keys
        .where((k) => !k.startsWith('@'))
        .toSet();
    expect(keys('lib/l10n/app_zh.arb'), keys('lib/l10n/app_en.arb'));
  });

  test('content tables have the same keys', () {
    expect(contentTable['zh']!.keys.toSet(), contentTable['en']!.keys.toSet());
  });

  // Feature: superintelligence-kiroween-game, Property 16: Translation fallback
  test('Property 16: missing zh key falls back to English', () {
    for (final e in contentTable['en']!.entries) {
      final table = {
        'en': contentTable['en']!,
        'zh': Map.of(contentTable['zh']!)..remove(e.key),
      };
      expect(tr('zh', e.key, table: table), e.value);
    }
    expect(tr('zh', 'no.such.key'), 'no.such.key');
  });
}
