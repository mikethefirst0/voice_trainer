import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_trainer/content/models.dart';
import 'package:voice_trainer/main.dart';
import 'package:voice_trainer/session/exercise_timer.dart';
import 'package:voice_trainer/session/history_store.dart';
import 'package:voice_trainer/session/profile_store.dart';
import 'package:voice_trainer/ui/exercise_screen.dart';

import 'reminder_test.dart' show FakeReminders;

Course _course() => Course.fromJson(
  jsonDecode(File('assets/course/course.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  group('Course', () {
    test('real content parses and validates', () {
      final c = _course();
      expect(c.lessons, isNotEmpty);
    });

    test('full lesson is about 10 minutes', () {
      final c = _course();
      final total = c
          .plan(c.lessons.first, Variant.full)
          .fold<int>(0, (s, e) => s + e.durationSec);
      expect(total, inInclusiveRange(540, 660));
    });

    test('every lesson: full ~10 min, short 3 min, all exercises used', () {
      final c = _course();
      expect(c.tracks.map((t) => (t.id, t.lessonIds.length)), [
        ('voice', 14),
        ('improv', 10),
        ('perf', 8),
      ]);
      final used = <String>{};
      for (final l in c.lessons) {
        final full = c.plan(l, Variant.full);
        used.addAll(full.map((e) => e.id));
        expect(
          full.fold<int>(0, (s, e) => s + e.durationSec),
          inInclusiveRange(540, 660),
        );
        expect(
          c.plan(l, Variant.short).fold<int>(0, (s, e) => s + e.durationSec),
          180,
        );
        expect(c.plan(l, Variant.silent), isNotEmpty);
      }
      used.addAll(
        c.exercises.values.map((e) => e.silentAlternative).whereType<String>(),
      );
      used.addAll(c.extras);
      // Exercises outside lessons are reachable from the catalog.
      expect(c.exercises.keys.toSet().containsAll(used), isTrue);
    });

    test('speech exercises have a passage to read', () {
      final c = _course();
      final inLessons = {
        for (final l in c.lessonsOf(c.tracks.first)) ...l.full,
      };
      for (final e
          in c.exercises.values
              .where((e) => inLessons.contains(e.id))
              .where((e) => e.block == Block.speech)) {
        expect(e.passage, isNotNull, reason: e.id);
      }
    });

    test('short lesson is 3 minutes', () {
      final c = _course();
      final total = c
          .plan(c.lessons.first, Variant.short)
          .fold<int>(0, (s, e) => s + e.durationSec);
      expect(total, 180);
    });

    test(
      'silent variant has only silent exercises and no adjacent repeats',
      () {
        final c = _course();
        final plan = c.plan(c.lessons.first, Variant.silent);
        expect(plan.every((e) => e.silent), isTrue);
        for (var i = 1; i < plan.length; i++) {
          expect(plan[i].id, isNot(plan[i - 1].id));
        }
      },
    );

    test('rejects voiced exercise without silent alternative', () {
      final bad = {
        'exercises': [
          {
            'id': 'v',
            'block': 'voice',
            'title': 't',
            'durationSec': 1,
            'steps': <String>[],
            'feel': '',
            'commonMistake': '',
            'stopWhen': '',
            'evidence': 'C',
            'silent': false,
          },
        ],
        'lessons': <Object>[],
      };
      expect(() => Course.fromJson(bad), throwsFormatException);
    });
  });

  group('ExerciseTimer', () {
    test('counts wall-clock time, pauses, and clamps at total', () {
      var now = DateTime(2026);
      final t = ExerciseTimer(const Duration(seconds: 60), clock: () => now)
        ..start();
      now = now.add(const Duration(seconds: 20));
      expect(t.remaining, const Duration(seconds: 40));
      t.pause();
      now = now.add(const Duration(minutes: 5));
      expect(t.remaining, const Duration(seconds: 40));
      t.start();
      now = now.add(const Duration(minutes: 5));
      expect(t.isFinished, isTrue);
      expect(t.remaining, Duration.zero);
    });
  });

  testWidgets('pain stop is visible and ends session', (tester) async {
    final c = _course();
    final store = HistoryStore(null);
    await tester.pumpWidget(ZvuchiApp(deps: AppDeps(c, store)));
    await tester.pumpAndSettle();
    expect(find.textContaining('не медицинское изделие'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Начать'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Начать'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Начать, 10 минут'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Всё хорошо, начать'));
    await tester.pumpAndSettle();
    expect(find.byType(ExerciseScreen), findsOneWidget);
    await tester.tap(find.text('Больно — стоп'));
    await tester.pumpAndSettle();
    expect(find.text('Занятие остановлено'), findsOneWidget);
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();
    expect(store.records.single.status, SessionStatus.stoppedPain);
    await tester.tap(find.text('Прогресс'));
    await tester.pumpAndSettle();
    expect(find.text('Занятие 1. Знакомство · Остановлено'), findsOneWidget);
  });

  testWidgets('hoarse voice offers silent session', (tester) async {
    await tester.pumpWidget(
      ZvuchiApp(deps: AppDeps(_course(), HistoryStore(null))),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('не медицинское изделие'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Начать'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Начать'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Коротко, 3 минуты'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Голос хриплый'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Занятие без голоса'));
    await tester.pumpAndSettle();
    expect(find.text('Рука на животе'), findsOneWidget);
    expect(find.byType(Scaffold), findsWidgets);
  });

  group('HistoryStore', () {
    SessionRecord rec(
      DateTime d, {
      SessionStatus s = SessionStatus.done,
      bool hoarse = false,
      int lesson = 1,
    }) => SessionRecord(
      date: d,
      lessonId: lesson,
      variant: Variant.full,
      status: s,
      soreThroat: false,
      hoarse: hoarse,
    );

    test('persists to disk atomically and reloads', () async {
      final dir = await Directory.systemTemp.createTemp('zvuchi');
      final a = HistoryStore(dir);
      await a.add(rec(DateTime(2026, 12, 28)));
      await a.add(rec(DateTime(2026, 12, 29), lesson: 2));
      final b = HistoryStore(dir);
      await b.load();
      expect(b.records.map((r) => r.lessonId), [1, 2]);
      expect(File('${dir.path}/history.json.tmp').existsSync(), isFalse);
      await b.clear();
      expect(File('${dir.path}/history.json').existsSync(), isFalse);
      await dir.delete(recursive: true);
    });

    test('corrupt file is set aside, store starts empty', () async {
      final dir = await Directory.systemTemp.createTemp('zvuchi');
      File('${dir.path}/history.json').writeAsStringSync('{oops');
      final s = HistoryStore(dir);
      await s.load();
      expect(s.records, isEmpty);
      expect(File('${dir.path}/history.json.corrupt').existsSync(), isTrue);
      await dir.delete(recursive: true);
    });

    test('unknown enum / wrong types are set aside, not fatal', () async {
      final dir = await Directory.systemTemp.createTemp('zvuchi');
      File('${dir.path}/history.json').writeAsStringSync(
        '{"sessions":[{"date":"2026-01-01","lessonId":1,"variant":"future","status":"done","soreThroat":false,"hoarse":false}]}',
      );
      final s = HistoryStore(dir);
      await s.load();
      expect(s.records, isEmpty);
      expect(File('${dir.path}/history.json.corrupt').existsSync(), isTrue);
      File('${dir.path}/history.json').writeAsStringSync('{"sessions":5}');
      await s.load();
      expect(s.records, isEmpty);
      await dir.delete(recursive: true);
    });

    test('next lesson advances only on done and clamps', () async {
      final s = HistoryStore(null);
      expect(s.nextIndexIn([1, 2, 3]), 0);
      await s.add(rec(DateTime(2026), s: SessionStatus.stoppedPain));
      expect(s.nextIndexIn([1, 2, 3]), 0);
      await s.add(rec(DateTime(2026)));
      expect(s.nextIndexIn([1, 2, 3]), 1);
      expect(s.nextIndexIn([101, 102]), 0, reason: 'other course unaffected');
      await s.add(rec(DateTime(2026), lesson: 3));
      expect(s.nextIndexIn([1, 2, 3]), 2);
    });

    test('week count uses distinct days since Monday', () async {
      final s = HistoryStore(null);
      await s.add(rec(DateTime(2026, 12, 27))); // Sunday, previous week
      await s.add(rec(DateTime(2026, 12, 28, 9)));
      await s.add(rec(DateTime(2026, 12, 28, 20)));
      await s.add(rec(DateTime(2026, 12, 29), s: SessionStatus.abandoned));
      expect(s.sessionsThisWeek(DateTime(2026, 12, 30)), 1);
    });

    test('persistent hoarseness needs 21 of 28 days', () async {
      final s = HistoryStore(null);
      final now = DateTime(2026, 12, 28, 12);
      for (var i = 0; i < 20; i++) {
        await s.add(rec(now.subtract(Duration(days: i)), hoarse: true));
      }
      expect(s.persistentHoarseness(now), isFalse);
      await s.add(rec(now.subtract(const Duration(days: 20)), hoarse: true));
      expect(s.persistentHoarseness(now), isTrue);
    });
  });

  testWidgets('vibrates once when exercise time is up', (tester) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') calls.add(call.method);
        return null;
      },
    );
    var now = DateTime(2026);
    final e = _course().exercises['breath.hand']!.withDuration(2);
    await tester.pumpWidget(
      MaterialApp(
        home: ExerciseScreen(exercise: e, index: 0, count: 1, clock: () => now),
      ),
    );
    await tester.scrollUntilVisible(find.text('Старт'), 200);
    await tester.tap(find.text('Старт'));
    await tester.pump();
    now = now.add(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(calls, ['HapticFeedback.vibrate']);
    expect(find.text('Дальше'), findsOneWidget);
  });

  test('course validation rejects unknown lesson in a track', () {
    final j = jsonDecode(
      File('assets/course/course.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    (j['courses'] as List).add({
      'id': 'x',
      'title': 'x',
      'lessons': [999],
    });
    expect(() => Course.fromJson(j), throwsFormatException);
  });

  testWidgets('course switch shows improv lesson and hint', (tester) async {
    final p = ProfileStore(null);
    await p.setOnboardingDone();
    await tester.pumpWidget(
      ZvuchiApp(deps: AppDeps(_course(), HistoryStore(null), profile: p)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Занятие 1. Знакомство'), findsOneWidget);
    await tester.tap(find.text('Импровизация'));
    await tester.pumpAndSettle();
    expect(find.text('Занятие 1. Первая минута'), findsOneWidget);
    expect(find.textContaining('Советуем начать'), findsOneWidget);
  });

  testWidgets('lesson list: repeat done lesson, later ones locked', (
    tester,
  ) async {
    final p = ProfileStore(null);
    await p.setOnboardingDone();
    final h = HistoryStore(null);
    for (final id in [1, 2]) {
      await h.add(
        SessionRecord(
          date: DateTime(2026, 12, 1),
          lessonId: id,
          variant: Variant.full,
          status: SessionStatus.done,
          soreThroat: false,
          hoarse: false,
        ),
      );
    }
    await tester.pumpWidget(ZvuchiApp(deps: AppDeps(_course(), h, profile: p)));
    await tester.pumpAndSettle();
    expect(find.text('Пройдено 2 из 14'), findsOneWidget);
    expect(find.text('Занятие 3. Звук в маске'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Все занятия'), 200);
    await tester.tap(find.text('Все занятия'));
    await tester.pumpAndSettle();
    expect(find.text('Пройдено, можно повторить'), findsNWidgets(2));
    expect(find.text('Следующее'), findsOneWidget);
    await tester.tap(find.text('Занятие 5. Трель и шаг'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('Начать, 10 минут'), findsNothing, reason: 'locked');
    await tester.tap(find.text('Занятие 1. Знакомство'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Коротко, 3 минуты').last);
    await tester.pumpAndSettle();
    expect(find.text('Перед занятием'), findsOneWidget);
  });

  test('practicedOn ignores abandoned sessions', () async {
    final h = HistoryStore(null);
    SessionRecord r(SessionStatus s) => SessionRecord(
      date: DateTime(2026, 12, 28, 10),
      lessonId: 1,
      variant: Variant.full,
      status: s,
      soreThroat: false,
      hoarse: false,
    );
    await h.add(r(SessionStatus.abandoned));
    expect(h.practicedOn(DateTime(2026, 12, 28)), isFalse);
    await h.add(r(SessionStatus.stoppedPain));
    expect(h.practicedOn(DateTime(2026, 12, 28, 23)), isTrue);
    expect(h.practicedOn(DateTime(2026, 12, 29)), isFalse);
  });

  testWidgets('finished session moves reminder to tomorrow', (tester) async {
    final p = ProfileStore(null);
    await p.setOnboardingDone();
    await p.setReminder(19 * 60);
    final rem = FakeReminders();
    await tester.pumpWidget(
      ZvuchiApp(
        deps: AppDeps(
          _course(),
          HistoryStore(null),
          profile: p,
          reminders: rem,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Коротко, 3 минуты'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Всё хорошо, начать'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      await tester.scrollUntilVisible(find.text('Готово, дальше'), 300);
      await tester.tap(find.text('Готово, дальше'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Готово'));
    await tester.pumpAndSettle();
    expect(rem.scheduled, (19, 0));
    expect(rem.lastSkipToday, isTrue);
  });
}
