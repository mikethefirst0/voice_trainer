import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voice_trainer/content/models.dart';
import 'package:voice_trainer/main.dart';
import 'package:voice_trainer/session/history_store.dart';
import 'package:voice_trainer/session/profile_store.dart';
import 'package:voice_trainer/ui/catalog_screen.dart';

Course _course() => Course.fromJson(
  jsonDecode(File('assets/course/course.json').readAsStringSync())
      as Map<String, dynamic>,
);

Future<void> _openCatalog(WidgetTester tester) async {
  final p = ProfileStore(null);
  await p.setOnboardingDone();
  await tester.pumpWidget(
    ZvuchiApp(deps: AppDeps(_course(), HistoryStore(null), profile: p)),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Каталог').last);
  await tester.pumpAndSettle();
}

void main() {
  test('catalog has 50+ exercises across all 8 sections', () {
    final c = _course();
    expect(c.exercises.length, greaterThanOrEqualTo(50));
    expect(
      c.exercises.values.map((e) => e.category).toSet(),
      Category.values.toSet(),
    );
  });

  test('filter by section and text', () {
    final all = _course().exercises.values;
    final art = filterExercises(all, '', Category.articulation);
    expect(art.length, greaterThanOrEqualTo(10));
    expect(art.every((e) => e.category == Category.articulation), isTrue);
    expect(
      filterExercises(all, 'лопаточ', null).map((e) => e.id),
      contains('art.spatula'),
    );
    expect(filterExercises(all, 'zzz', null), isEmpty);
  });

  testWidgets('silent catalog exercise opens directly', (tester) async {
    await _openCatalog(tester);
    await tester.enterText(find.byType(TextField), 'Лопаточка');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Лопаточка'));
    await tester.pumpAndSettle();
    expect(find.text('1 из 1'), findsOneWidget);
    expect(find.text('Перед занятием'), findsNothing);
  });

  testWidgets('voiced catalog exercise: hoarse -> silent alternative', (
    tester,
  ) async {
    await _openCatalog(tester);
    await tester.enterText(find.byType(TextField), 'Резонансное');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Резонансное «мм-хмм»'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Голос хриплый'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Занятие без голоса'));
    await tester.pumpAndSettle();
    expect(find.text('Рука на животе'), findsOneWidget);
  });

  testWidgets('settings gear opens former "more" items', (tester) async {
    await _openCatalog(tester);
    await tester.tap(find.byTooltip('Настройки'));
    await tester.pumpAndSettle();
    expect(find.text('Мои звуки'), findsOneWidget);
    expect(find.text('Тест Яндекса'), findsOneWidget);
  });
}
