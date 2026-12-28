import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:voice_trainer/content/models.dart';
import 'package:voice_trainer/main.dart';
import 'package:voice_trainer/session/history_store.dart';
import 'package:voice_trainer/ui/history_screen.dart';

SessionRecord _r(DateTime d, [SessionStatus s = SessionStatus.done]) =>
    SessionRecord(
      date: d,
      lessonId: 1,
      variant: Variant.full,
      status: s,
      soreThroat: false,
      hoarse: false,
    );

void main() {
  final now = DateTime(2026, 12, 28, 20);

  test('streak counts back from today or yesterday', () async {
    final s = HistoryStore(null);
    expect(s.streak(now), 0);
    await s.add(_r(DateTime(2026, 12, 27, 9)));
    await s.add(_r(DateTime(2026, 12, 26, 9)));
    await s.add(_r(DateTime(2026, 12, 24, 9)));
    expect(s.streak(now), 2);
    await s.add(_r(DateTime(2026, 12, 28, 9)));
    expect(s.streak(now), 3);
    await s.add(_r(DateTime(2026, 12, 25, 9), SessionStatus.abandoned));
    expect(s.streak(now), 3);
    expect(s.activeDays(now, 7), 4);
    expect(s.doneCount, 4);
  });

  test('streak crosses month boundary', () async {
    final s = HistoryStore(null);
    await s.add(_r(DateTime(2027, 1, 1, 9)));
    await s.add(_r(DateTime(2026, 12, 31, 9)));
    expect(s.streak(DateTime(2027, 1, 1, 22)), 2);
  });

  testWidgets('StreakCard renders', (t) async {
    final s = HistoryStore(null);
    await s.add(_r(DateTime(2026, 12, 28, 9)));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StreakCard(store: s, now: now),
        ),
      ),
    );
    expect(find.text('Дней подряд: 1'), findsOneWidget);
    expect(find.textContaining('всего занятий: 1'), findsOneWidget);
  });

  test('streakHint texts', () {
    expect(streakHint(0, false), contains('Начните серию'));
    expect(streakHint(3, false), contains('не прервать'));
    expect(streakHint(3, true), contains('уже занимались'));
  });
}
