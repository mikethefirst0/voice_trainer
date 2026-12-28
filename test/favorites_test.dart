import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voice_trainer/content/models.dart';
import 'package:voice_trainer/main.dart';
import 'package:voice_trainer/session/favorites_store.dart';
import 'package:voice_trainer/session/history_store.dart';
import 'package:voice_trainer/session/profile_store.dart';
import 'package:voice_trainer/ui/catalog_screen.dart';

Course _course() => Course.fromJson(
  jsonDecode(File('assets/course/course.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test('FavoritesStore persists, toggles and survives corruption', () async {
    final dir = Directory.systemTemp.createTempSync('fav');
    final a = FavoritesStore(dir);
    await a.toggle('voice.hum');
    await a.toggle('breath.f');
    await a.toggle('breath.f');
    final b = FavoritesStore(dir);
    await b.load();
    expect(b.ids, {'voice.hum'});
    File('${dir.path}/favorites.json').writeAsStringSync('{bad');
    final c = FavoritesStore(dir);
    await c.load();
    expect(c.ids, isEmpty);
    expect(File('${dir.path}/favorites.json.corrupt').existsSync(), isTrue);
    await b.clear();
    expect(File('${dir.path}/favorites.json').existsSync(), isFalse);
  });

  testWidgets('catalog star and favourites filter', (t) async {
    final course = _course();
    final fav = FavoritesStore(null);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CatalogView(
            deps: AppDeps(course, HistoryStore(null), favorites: fav),
            clock: DateTime.now,
          ),
        ),
      ),
    );
    await t.tap(find.byTooltip('В избранное').first);
    await t.pump();
    expect(fav.ids, hasLength(1));
    final title = course.exercises[fav.ids.first]!.title;
    await t.tap(find.textContaining('Избранное'));
    await t.pump();
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text(title), findsOneWidget);
    await t.tap(find.byTooltip('Убрать из избранного'));
    await t.pump();
    expect(find.text('Отмечайте упражнения звёздочкой'), findsOneWidget);
  });
  testWidgets('Today shows favourites block only when not empty', (t) async {
    final course = _course();
    final fav = FavoritesStore(null);
    final p = ProfileStore(null);
    await p.setOnboardingDone();
    await t.pumpWidget(
      ZvuchiApp(
        deps: AppDeps(course, HistoryStore(null), profile: p, favorites: fav),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Избранное'), findsNothing);
    final e = course.exercises.values.first;
    await fav.toggle(e.id);
    await t.pumpWidget(
      ZvuchiApp(
        key: UniqueKey(),
        deps: AppDeps(course, HistoryStore(null), profile: p, favorites: fav),
      ),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(find.text('Избранное'), 200);
    expect(find.text(e.title), findsWidgets);
  });
}
