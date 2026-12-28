import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voice_trainer/content/models.dart';
import 'package:voice_trainer/session/backup.dart';
import 'package:voice_trainer/ui/compare_screen.dart';
import 'package:voice_trainer/ui/extras_screen.dart';
import 'package:voice_trainer/ui/recordings_screen.dart';
import 'package:voice_trainer/voice/voice_io.dart';

Course _course() => Course.fromJson(
  jsonDecode(File('assets/course/course.json').readAsStringSync())
      as Map<String, dynamic>,
);

void main() {
  test('extras exist and topics are plenty', () {
    final c = _course();
    expect(c.extras, ['extra.plank', 'speech.improv']);
    expect(c.topics.length, greaterThanOrEqualTo(20));
  });

  test(
    'improv recordings: listed, backed up, excluded from before/after',
    () async {
      final base = await Directory.systemTemp.createTemp('zv');
      final store = RecordingStore(Directory('${base.path}/recordings'));
      await store.dir.create();
      final rec = File(store.newPath(DateTime(2026, 12, 1)))
        ..writeAsBytesSync([1]);
      File(store.newPath(DateTime(2026, 12, 30), prefix: 'imp'))
          .writeAsBytesSync([2]);
      final files = await store.list();
      expect(files, hasLength(2));
      expect(
        comparisonPair(files),
        isNull,
        reason: 'only one reading recording',
      );
      expect(recordingTitle(files.first), startsWith('Импровизация'));
      expect(recordingTitle(rec), startsWith('Чтение'));
      final dst = await Directory.systemTemp.createTemp('zv');
      await Backup.restore(
        dst,
        await Backup.create(base, includeRecordings: true, now: DateTime(2026)),
      );
      expect(Directory('${dst.path}/recordings').listSync(), hasLength(2));
    },
  );

  testWidgets('topic shuffle changes topic', (tester) async {
    final topics = ['a', 'b', 'c'];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TopicCard(topics: topics, random: Random(3)),
        ),
      ),
    );
    final before = topics.firstWhere((t) => find.text(t).evaluate().isNotEmpty);
    await tester.tap(find.text('Другая тема'));
    await tester.pump();
    expect(find.text(before), findsNothing);
  });

  testWidgets('hoarse voice blocks extras with a message', (tester) async {
    await tester.pumpWidget(MaterialApp(home: ExtrasScreen(course: _course())));
    await tester.tap(find.text('Планка с речью'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Голос хриплый'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Занятие без голоса'));
    await tester.pumpAndSettle();
    expect(find.textContaining('голос лучше поберечь'), findsWidgets);
    expect(find.text('Дополнительно'), findsOneWidget);
  });

  testWidgets('improv shows topic and pain stop works', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ExtrasScreen(course: _course(), random: Random(1)),
      ),
    );
    await tester.tap(find.text('Минута без подготовки'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Всё хорошо, начать'));
    await tester.pumpAndSettle();
    expect(find.text('Тема', skipOffstage: false), findsOneWidget);
    await tester.tap(find.text('Больно — стоп'));
    await tester.pumpAndSettle();
    expect(find.text('Занятие остановлено'), findsOneWidget);
  });
}
