import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:voice_trainer/session/profile_store.dart';
import 'package:voice_trainer/session/reminders.dart';
import 'package:voice_trainer/ui/reminder_screen.dart';

class FakeReminders implements Reminders {
  FakeReminders({this.allow = true});

  bool allow;
  (int, int)? scheduled;
  bool? lastSkipToday;
  int cancels = 0;

  @override
  Future<bool> schedule(int hour, int minute, {bool skipToday = false}) async {
    if (!allow) return false;
    lastSkipToday = skipToday;
    scheduled = (hour, minute);
    return true;
  }

  @override
  Future<void> cancel() async {
    cancels++;
    scheduled = null;
  }
}

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('nextDaily: later today, else tomorrow', () {
    final msk = tz.getLocation('Europe/Moscow');
    final now = tz.TZDateTime(msk, 2026, 12, 28, 13, 0);
    expect(nextDaily(now, 19, 0), tz.TZDateTime(msk, 2026, 12, 28, 19, 0));
    expect(nextDaily(now, 13, 0), tz.TZDateTime(msk, 2026, 12, 29, 13, 0));
    expect(nextDaily(now, 8, 30), tz.TZDateTime(msk, 2026, 12, 29, 8, 30));
  });

  test('nextDaily keeps wall-clock time across DST', () {
    final berlin = tz.getLocation('Europe/Berlin');
    final now = tz.TZDateTime(berlin, 2026, 3, 28, 20, 0); // DST starts 29 Mar
    final next = nextDaily(now, 9, 0);
    expect((next.day, next.hour, next.minute), (29, 9, 0));
  });

  test('firstReminder with skipToday never fires today', () {
    final msk = tz.getLocation('Europe/Moscow');
    final morning = tz.TZDateTime(msk, 2026, 12, 28, 8, 0);
    expect(
      firstReminder(morning, 19, 0),
      tz.TZDateTime(msk, 2026, 12, 28, 19, 0),
    );
    expect(
      firstReminder(morning, 19, 0, skipToday: true),
      tz.TZDateTime(msk, 2026, 12, 29, 19, 0),
    );
    final night = tz.TZDateTime(msk, 2026, 12, 28, 23, 30);
    expect(
      firstReminder(night, 7, 0, skipToday: true),
      tz.TZDateTime(msk, 2026, 12, 29, 7, 0),
    );
  });

  test('reminder persists in profile and is cleared', () async {
    final p = ProfileStore(null);
    await p.setReminder(19 * 60 + 30);
    expect(p.reminderMinutes, 1170);
    await p.clear();
    expect(p.reminderMinutes, isNull);
  });

  testWidgets('turning off cancels reminder', (tester) async {
    final p = ProfileStore(null);
    await p.setReminder(19 * 60);
    final r = FakeReminders();
    await tester.pumpWidget(
      MaterialApp(
        home: ReminderScreen(profile: p, reminders: r),
      ),
    );
    expect(find.text('В 19:00'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(r.cancels, 1);
    expect(p.reminderMinutes, isNull);
  });

  testWidgets('denied permission keeps reminder off and explains', (
    tester,
  ) async {
    final p = ProfileStore(null);
    final r = FakeReminders(allow: false);
    await tester.pumpWidget(
      MaterialApp(
        home: ReminderScreen(profile: p, reminders: r),
      ),
    );
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(p.reminderMinutes, isNull);
    expect(find.textContaining('Уведомления запрещены'), findsOneWidget);
  });
}
