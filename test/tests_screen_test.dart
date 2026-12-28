import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voice_trainer/session/test_store.dart';
import 'package:voice_trainer/ui/tests_screen.dart';

void main() {
  test('TestStore persists, sorts and survives corruption', () async {
    final dir = await Directory.systemTemp.createTemp('zv_tests');
    final a = TestStore(dir);
    await a.add(TestResult('mpt', DateTime(2026, 2), 12));
    await a.add(TestResult('mpt', DateTime(2026, 1), 10));
    final b = TestStore(dir);
    await b.load();
    expect(b.of('mpt').map((r) => r.value), [10, 12]);
    File('${dir.path}/tests.json').writeAsStringSync('{bad');
    final c = TestStore(dir);
    await c.load();
    expect(c.of('mpt'), isEmpty);
    expect(File('${dir.path}/tests.json.corrupt').existsSync(), isTrue);
  });

  test('reading text has a sane word count', () {
    expect(readingWords, inInclusiveRange(60, 120));
  });

  Future<void> pump(WidgetTester t, TestStore s) => t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: TestsView(store: s, clock: () => DateTime(2026, 3, 1)),
      ),
    ),
  );

  testWidgets('quiz test saves sum and card shows it', (t) async {
    final s = TestStore(null);
    await pump(t, s);
    await t.tap(find.text('Самооценка голоса'));
    await t.pumpAndSettle();
    for (var i = 0; i < selfQuiz.length; i++) {
      final chip = find.widgetWithText(ChoiceChip, 'Редко').at(i);
      await t.ensureVisible(chip);
      await t.tap(chip);
      await t.pump();
    }
    final save = find.text('Сохранить');
    await t.ensureVisible(save);
    await t.tap(save);
    await t.pumpAndSettle();
    expect(s.of('self').single.value, 5);
    expect(find.textContaining('Последний: 5'), findsOneWidget);
  });

  testWidgets('count test validates and saves', (t) async {
    final s = TestStore(null);
    await s.add(TestResult('count', DateTime(2026, 1, 1), 15));
    await pump(t, s);
    await t.tap(find.text('Счёт на выдохе'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'abc');
    await t.pump();
    expect(
      t
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Сохранить'))
          .onPressed,
      isNull,
    );
    await t.enterText(find.byType(TextField), '20');
    await t.pump();
    await t.tap(find.text('Сохранить'));
    await t.pumpAndSettle();
    expect(find.textContaining('+5 (лучше)'), findsOneWidget);
  });

  testWidgets('stopwatch test measures time', (t) async {
    final s = TestStore(null);
    await pump(t, s);
    await t.tap(find.text('Долгий звук'));
    await t.pumpAndSettle();
    await t.tap(find.text('Старт'));
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text('Стоп'));
    await t.pump();
    expect(find.textContaining('Результат:'), findsOneWidget);
  });
}
