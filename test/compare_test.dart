import 'dart:io';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_trainer/ui/compare_screen.dart';
import 'package:voice_trainer/voice/voice_io.dart';

import 'voice_test.dart' show FakeVoice;

File _rec(DateTime d) => File(RecordingStore(Directory('r')).newPath(d));

void main() {
  test('pair needs two recordings 27+ days apart, picks first and last', () {
    final a = _rec(DateTime(2026, 12, 1, 9));
    final b = _rec(DateTime(2026, 12, 10, 9));
    final c = _rec(DateTime(2026, 12, 28, 9));
    expect(comparisonPair([a]), isNull);
    expect(comparisonPair([a, b]), isNull);
    final p = comparisonPair([c, a, b])!;
    expect((p.$1.path, p.$2.path), (a.path, c.path));
  });

  test('foreign file names are ignored', () {
    expect(recordingDate(File('x/notes.m4a')), isNull);
  });

  for (final seed in [1, 2]) {
    testWidgets('blind until chosen, then reveals (seed $seed)', (
      tester,
    ) async {
      final before = _rec(DateTime(2026, 12, 1));
      final after = _rec(DateTime(2026, 12, 29));
      final v = FakeVoice();
      await tester.pumpWidget(
        MaterialApp(
          home: CompareScreen(
            before: before,
            after: after,
            voice: v,
            random: Random(seed),
          ),
        ),
      );
      expect(find.textContaining('Было ('), findsNothing);
      await tester.tap(find.byTooltip('Послушать запись А'));
      expect(v.played, hasLength(1));
      final aIsAfter = v.played.single == after.path;
      await tester.tap(find.text('Лучше').first);
      await tester.pumpAndSettle();
      expect(find.text('Было (первая запись)'), findsOneWidget);
      expect(
        find.textContaining(aIsAfter ? 'последнюю запись' : 'первую запись'),
        findsOneWidget,
      );
    });
  }
}
