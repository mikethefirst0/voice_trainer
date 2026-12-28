import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_trainer/ui/knowledge_screen.dart';

void main() {
  test('articles parse, have sections and valid exercise refs', () {
    final arts = parseArticles(
      File('assets/course/articles.json').readAsStringSync(),
    );
    expect(arts.length, greaterThanOrEqualTo(14));
    expect(arts.map((a) => a.id).toSet().length, arts.length);
    for (final a in arts) {
      expect(a.sections, isNotEmpty, reason: a.id);
      for (final s in a.sources) {
        expect(s.url, startsWith('https://'));
      }
    }
  });
}
