import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

Set<String> _keys(String language) => (jsonDecode(
        File('assets/localization/locale_$language.json').readAsStringSync())
    as Map<String, dynamic>)
    .keys
    .toSet();

/// Contents of all files the app can reach from main.dart.
List<String> _reachableSources() {
  final sources = <String, String>{};
  final queue = [p.join('lib', 'main.dart')];
  while (queue.isNotEmpty) {
    final path = queue.removeLast();
    if (sources.containsKey(path)) continue;
    final source = sources[path] = File(path).readAsStringSync();
    for (final match
        in RegExp(r"^(?:import|export) '([^:']+)'", multiLine: true)
            .allMatches(source)) {
      queue.add(p.normalize(p.join(p.dirname(path), match[1])));
    }
  }
  return sources.values.toList();
}

void main() {
  test('German and English have the same texts', () {
    expect(_keys('de').difference(_keys('en')), isEmpty);
    expect(_keys('en').difference(_keys('de')), isEmpty);
  });

  test('every text used in the app exists', () {
    final used = {
      for (final source in _reachableSources())
        for (final match in RegExp(r"^(?!\s*//).*\btr\(\s*'([a-z0-9_]+)'",
                multiLine: true)
            .allMatches(source))
          match[1]!,
    };
    expect(used.length, greaterThan(300));
    expect(used.difference(_keys('en')), isEmpty);
  });
}
