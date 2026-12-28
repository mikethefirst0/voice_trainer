import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_trainer/content/models.dart';
import 'package:voice_trainer/main.dart';
import 'package:voice_trainer/session/exercise_timer.dart';
import 'package:voice_trainer/ui/exercise_screen.dart';

Course _course() => Course.fromJson(
    jsonDecode(File('assets/course/course.json').readAsStringSync()) as Map<String, dynamic>);

void main() {
  group('Course', () {
    test('real content parses and validates', () {
      final c = _course();
      expect(c.lessons, isNotEmpty);
    });

    test('full lesson is about 10 minutes', () {
      final c = _course();
      final total = c.plan(c.lessons.first, Variant.full).fold<int>(0, (s, e) => s + e.durationSec);
      expect(total, inInclusiveRange(540, 660));
    });

    test('short lesson is 3 minutes', () {
      final c = _course();
      final total = c.plan(c.lessons.first, Variant.short).fold<int>(0, (s, e) => s + e.durationSec);
      expect(total, 180);
    });

    test('silent variant has only silent exercises and no adjacent repeats', () {
      final c = _course();
      final plan = c.plan(c.lessons.first, Variant.silent);
      expect(plan.every((e) => e.silent), isTrue);
      for (var i = 1; i < plan.length; i++) {
        expect(plan[i].id, isNot(plan[i - 1].id));
      }
    });

    test('rejects voiced exercise without silent alternative', () {
      final bad = {
        'exercises': [
          {
            'id': 'v', 'block': 'voice', 'title': 't', 'durationSec': 1, 'steps': <String>[],
            'feel': '', 'commonMistake': '', 'stopWhen': '', 'evidence': 'C', 'silent': false,
          }
        ],
        'lessons': <Object>[],
      };
      expect(() => Course.fromJson(bad), throwsFormatException);
    });
  });

  group('ExerciseTimer', () {
    test('counts wall-clock time, pauses, and clamps at total', () {
      var now = DateTime(2026);
      final t = ExerciseTimer(const Duration(seconds: 60), clock: () => now)..start();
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
    await tester.pumpWidget(ZvuchiApp(course: c));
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
    expect(find.text('Сегодня'), findsOneWidget);
  });

  testWidgets('hoarse voice offers silent session', (tester) async {
    await tester.pumpWidget(ZvuchiApp(course: _course()));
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
}
