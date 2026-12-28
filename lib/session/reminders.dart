import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Next occurrence of [hour]:[minute] strictly after [now], in now's zone.
tz.TZDateTime nextDaily(tz.TZDateTime now, int hour, int minute) {
  var t = tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day,
    hour,
    minute,
  );
  if (!t.isAfter(now)) t = t.add(const Duration(days: 1));
  // Re-create to correct for DST shifts introduced by add().
  return tz.TZDateTime(t.location, t.year, t.month, t.day, hour, minute);
}

/// First reminder time; with [skipToday] it is never today, so a user who
/// already practiced is not nagged. Daily repetition continues from there.
tz.TZDateTime firstReminder(
  tz.TZDateTime now,
  int hour,
  int minute, {
  bool skipToday = false,
}) {
  if (!skipToday) return nextDaily(now, hour, minute);
  final endOfToday = tz.TZDateTime(
    now.location,
    now.year,
    now.month,
    now.day,
    23,
    59,
    59,
  );
  return nextDaily(endOfToday, hour, minute);
}

abstract class Reminders {
  /// Returns false if notification permission was denied.
  Future<bool> schedule(int hour, int minute, {bool skipToday = false});
  Future<void> cancel();
}

class DeviceReminders implements Reminders {
  static const _id = 1;
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  Future<void> _init() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Unknown zone id: keep UTC; reminder may drift by the offset.
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    _ready = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> schedule(int hour, int minute, {bool skipToday = false}) async {
    await _init();
    final granted = await _android?.requestNotificationsPermission() ?? true;
    if (!granted) return false;
    await _plugin.cancel(id: _id);
    await _plugin.zonedSchedule(
      id: _id,
      scheduledDate: firstReminder(
        tz.TZDateTime.now(tz.local),
        hour,
        minute,
        skipToday: skipToday,
      ),
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily',
          'Ежедневное напоминание',
          channelDescription: 'Напоминание о занятии',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      title: 'Звучи',
      body: '10 минут для голоса. Или 3, если некогда.',
      matchDateTimeComponents: DateTimeComponents.time,
    );
    return true;
  }

  @override
  Future<void> cancel() async {
    await _init();
    await _plugin.cancel(id: _id);
  }
}
