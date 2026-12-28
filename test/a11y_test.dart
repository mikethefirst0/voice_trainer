import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_trainer/content/models.dart';
import 'package:voice_trainer/main.dart';
import 'package:voice_trainer/session/history_store.dart';
import 'package:voice_trainer/session/profile_store.dart';
import 'package:voice_trainer/session/test_store.dart';
import 'package:voice_trainer/ui/tests_screen.dart';
import 'package:voice_trainer/ui/catalog_screen.dart';
import 'package:voice_trainer/ui/compare_screen.dart';
import 'package:voice_trainer/ui/data_screen.dart';
import 'package:voice_trainer/ui/exercise_screen.dart';
import 'package:voice_trainer/ui/extras_screen.dart';
import 'package:voice_trainer/ui/info_screens.dart';
import 'package:voice_trainer/ui/record_panel.dart';
import 'package:voice_trainer/ui/reminder_screen.dart';
import 'package:voice_trainer/ui/sounds_screens.dart';
import 'package:voice_trainer/ui/session_flow.dart';

import 'reminder_test.dart' show FakeReminders;
import 'voice_test.dart' show FakeVoice;

Course _course() => Course.fromJson(
  jsonDecode(File('assets/course/course.json').readAsStringSync())
      as Map<String, dynamic>,
);

Future<void> _pump(WidgetTester tester, Widget home) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(
        size: Size(360, 780),
        textScaler: TextScaler.linear(2),
      ),
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  final course = _course();
  final longest = course.exercises.values.reduce(
    (a, b) =>
        a.steps.join().length + (a.passage?.length ?? 0) >=
            b.steps.join().length + (b.passage?.length ?? 0)
        ? a
        : b,
  );

  testWidgets('onboarding', (t) => _pump(t, OnboardingScreen(onDone: () {})));
  testWidgets('home', (t) async {
    final p = ProfileStore(null);
    await p.setOnboardingDone();
    await _pump(
      t,
      HomeShell(
        deps: AppDeps(course, HistoryStore(null), profile: p),
        clock: DateTime.now,
      ),
    );
  });
  testWidgets(
    'exercise (longest)',
    (t) => _pump(t, ExerciseScreen(exercise: longest, index: 0, count: 4)),
  );
  testWidgets(
    'exercise with drills',
    (t) => _pump(
      t,
      ExerciseScreen(
        exercise: course.exercises['diction.twisters']!,
        index: 2,
        count: 4,
        extra: DrillList(drills: selectDrills(course.drills, {}, 4, Random(1))),
      ),
    ),
  );
  testWidgets('record panel recorded state', (t) async {
    final v = FakeVoice(granted: true);
    await _pump(
      t,
      Scaffold(
        body: ListView(
          children: [RecordPanel(voice: v, pathFor: (_) => 'x.m4a')],
        ),
      ),
    );
    await t.tap(find.textContaining('Записать'));
    await t.pumpAndSettle();
    await t.tap(find.textContaining('Остановить'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'health check',
    (t) => _pump(t, const HealthCheckScreen(requested: Variant.full)),
  );
  testWidgets('stop screen', (t) => _pump(t, const StopScreen()));
  testWidgets(
    'my sounds',
    (t) => _pump(t, MySoundsScreen(profile: ProfileStore(null))),
  );
  testWidgets(
    'yandex',
    (t) => _pump(t, YandexTestScreen(profile: ProfileStore(null))),
  );
  testWidgets(
    'reminder',
    (t) => _pump(
      t,
      ReminderScreen(profile: ProfileStore(null), reminders: FakeReminders()),
    ),
  );
  testWidgets(
    'data',
    (t) => _pump(
      t,
      DataScreen(
        base: null,
        history: HistoryStore(null),
        profile: ProfileStore(null),
      ),
    ),
  );
  for (final st in selfTests) {
    testWidgets(
      'test ${st.id}',
      (t) => _pump(
        t,
        TestRunScreen(test: st, store: TestStore(null), clock: DateTime.now),
      ),
    );
  }
  testWidgets(
    'tests tab',
    (t) => _pump(
      t,
      Scaffold(
        body: TestsView(store: TestStore(null), clock: DateTime.now),
      ),
    ),
  );
  testWidgets('extras', (t) => _pump(t, ExtrasScreen(course: course)));
  testWidgets(
    'improv topic',
    (t) => _pump(
      t,
      Scaffold(
        body: ListView(
          children: [TopicCard(topics: course.topics, random: Random(1))],
        ),
      ),
    ),
  );
  testWidgets(
    'plank exercise',
    (t) => _pump(
      t,
      ExerciseScreen(
        exercise: course.exercises['extra.plank']!,
        index: 0,
        count: 1,
      ),
    ),
  );
  testWidgets(
    'catalog',
    (t) => _pump(
      t,
      Scaffold(
        body: CatalogView(
          deps: AppDeps(course, HistoryStore(null)),
          clock: DateTime.now,
        ),
      ),
    ),
  );
  for (final e in course.exercises.values) {
    testWidgets(
      'exercise ${e.id}',
      (t) => _pump(t, ExerciseScreen(exercise: e, index: 0, count: 1)),
    );
  }
  testWidgets('about', (t) => _pump(t, const AboutScreen()));
  testWidgets(
    'compare',
    (t) => _pump(
      t,
      CompareScreen(
        before: File('a'),
        after: File('b'),
        voice: FakeVoice(),
        random: Random(1),
      ),
    ),
  );
}
