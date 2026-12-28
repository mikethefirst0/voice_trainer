import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voice_trainer/content/models.dart';
import 'package:voice_trainer/main.dart';
import 'package:voice_trainer/session/history_store.dart';
import 'package:voice_trainer/ui/knowledge_screen.dart';

void main() {
  final all = parseArticles(
    File('assets/course/articles.json').readAsStringSync(),
  );
  final course = Course.fromJson(
    jsonDecode(File('assets/course/course.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  test('every exercise referenced by an article exists', () {
    for (final a in all) {
      for (final id in a.exercises) {
        expect(course.exercises.containsKey(id), isTrue, reason: a.id);
      }
    }
    expect(articlesFor(all, 'voice.hum').map((a) => a.id), contains('onset'));
  });

  testWidgets('RelatedArticles shows links and opens article', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RelatedArticles(
            exerciseId: 'voice.hum',
            deps: AppDeps(course, HistoryStore(null)),
            clock: DateTime.now,
            articles: Future.value(all),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Почитать: Мягкая атака звука'), findsOneWidget);
    await t.tap(find.text('Почитать: Мягкая атака звука'));
    await t.pumpAndSettle();
    expect(find.byType(ArticleScreen), findsOneWidget);
  });
}
