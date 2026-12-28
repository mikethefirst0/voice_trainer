import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_trainer/content/models.dart';
import 'package:voice_trainer/session/profile_store.dart';
import 'package:voice_trainer/ui/sounds_screens.dart';

Course _course() => Course.fromJson(
  jsonDecode(File('assets/course/course.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  group('selectDrills', () {
    final drills = _course().drills;

    test('every group has at least 3 drills, plus general material', () {
      for (final g in SoundGroup.values) {
        expect(
          drills.where((d) => d.group == g).length,
          greaterThanOrEqualTo(3),
        );
      }
      expect(drills.where((d) => d.group == null), isNotEmpty);
    });

    test('60% targeted when groups are selected', () {
      for (var seed = 0; seed < 20; seed++) {
        final r = selectDrills(drills, {SoundGroup.alveolar}, 5, Random(seed));
        expect(r.length, 5);
        expect(r.where((d) => d.group == SoundGroup.alveolar).length, 3);
        expect(r.toSet().length, 5, reason: 'no duplicates');
      }
    });

    test('no selection gives general mix', () {
      final r = selectDrills(drills, {}, 4, Random(1));
      expect(r.length, 4);
    });

    test('tops up from targeted when other pool is short', () {
      final few = [
        const Drill('a', SoundGroup.alveolar),
        const Drill('b', SoundGroup.alveolar),
        const Drill('c', SoundGroup.alveolar),
        const Drill('d', null),
      ];
      final r = selectDrills(few, {SoundGroup.alveolar}, 4, Random(1));
      expect(r.length, 4);
    });
  });

  group('ProfileStore', () {
    test('saves and reloads sounds and yandex result', () async {
      final dir = await Directory.systemTemp.createTemp('zv');
      final a = ProfileStore(dir);
      await a.setMySounds({SoundGroup.velar});
      await a.saveYandex(
        YandexResult(DateTime(2026, 12, 28), {SoundGroup.alveolar}),
        addToMine: true,
      );
      final b = ProfileStore(dir);
      await b.load();
      expect(b.mySounds, {SoundGroup.velar, SoundGroup.alveolar});
      expect(b.yandex!.difficult, {SoundGroup.alveolar});
      await b.clear();
      expect(File('${dir.path}/profile.json').existsSync(), isFalse);
      await dir.delete(recursive: true);
    });

    test('unknown group from newer version is ignored', () async {
      final dir = await Directory.systemTemp.createTemp('zv');
      File('${dir.path}/profile.json')
          .writeAsStringSync('{"mySounds":["zzz"]}');
      final s = ProfileStore(dir);
      await s.load();
      expect(s.mySounds, isEmpty);
      await dir.delete(recursive: true);
    });
  });

  testWidgets('yandex entry asks before adding to my sounds', (tester) async {
    final p = ProfileStore(null);
    Uri? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) => TextButton(
            onPressed: () => Navigator.push(
              ctx,
              MaterialPageRoute<void>(
                builder: (_) => YandexTestScreen(
                  profile: p,
                  openUrl: (u) async {
                    opened = u;
                    return true;
                  },
                ),
              ),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Открыть тест'));
    expect(opened, yandexTestUrl);
    await tester.scrollUntilVisible(find.text(SoundGroup.hushing.label), 200);
    await tester.tap(find.text(SoundGroup.hushing.label));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить результат'));
    await tester.pumpAndSettle();
    expect(find.text('Добавить в «Мои звуки»?'), findsOneWidget);
    await tester.tap(find.text('Нет'));
    await tester.pumpAndSettle();
    expect(p.yandex!.difficult, {SoundGroup.hushing});
    expect(p.mySounds, isEmpty);
  });

  testWidgets('PDF import fills groups and shows unmapped ones', (
    tester,
  ) async {
    final p = ProfileStore(null);
    final text = File('test/fixtures/yandex_report_pdfjs.txt')
        .readAsStringSync();
    await tester.pumpWidget(
      MaterialApp(
        home: YandexTestScreen(profile: p, pickReport: () async => text),
      ),
    );
    await tester.tap(find.text('Загрузить PDF-отчёт'));
    await tester.pumpAndSettle();
    expect(find.textContaining('разборчивость 93%'), findsOneWidget);
    expect(
      find.textContaining('Баланс резонирования: 1 (в «Мои звуки» не входит)'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(find.text(SoundGroup.alveolar.label), 200);
    final tile = tester.widget<SwitchListTile>(
      find.widgetWithText(SwitchListTile, SoundGroup.alveolar.label),
    );
    expect(tile.value, isTrue);
  });

  testWidgets('foreign PDF shows message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: YandexTestScreen(
          profile: ProfileStore(null),
          pickReport: () async => 'Счёт',
        ),
      ),
    );
    await tester.tap(find.text('Загрузить PDF-отчёт'));
    await tester.pumpAndSettle();
    expect(find.text('Это не отчёт теста речи Яндекса'), findsOneWidget);
  });

  test('retest due after 21 days from report date', () async {
    final p = ProfileStore(null);
    expect(
      p.retestDue(DateTime(2027)),
      isFalse,
      reason: 'no test yet: no nagging',
    );
    await p.saveYandex(
      YandexResult(DateTime(2026, 12, 16), {}),
      addToMine: false,
    );
    expect(p.retestDue(DateTime(2027, 1, 5)), isFalse);
    expect(p.retestDue(DateTime(2027, 1, 6)), isTrue);
  });

  testWidgets('import stores report date, not save time', (tester) async {
    final p = ProfileStore(null);
    final text = File('test/fixtures/yandex_report_pdfjs.txt')
        .readAsStringSync();
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) => TextButton(
            onPressed: () => Navigator.push(
              ctx,
              MaterialPageRoute<void>(
                builder: (_) => YandexTestScreen(
                  profile: p,
                  clock: () => DateTime(2027, 3, 1),
                  pickReport: () async => text,
                ),
              ),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Загрузить PDF-отчёт'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Сохранить результат'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Нет'));
    await tester.pumpAndSettle();
    expect(p.yandex!.date, DateTime(2026, 12, 16));
  });

  test('selected course persists', () async {
    final dir = await Directory.systemTemp.createTemp('zv');
    await ProfileStore(dir).setTrack('improv');
    final b = ProfileStore(dir);
    await b.load();
    expect(b.trackId, 'improv');
    await dir.delete(recursive: true);
  });
}
