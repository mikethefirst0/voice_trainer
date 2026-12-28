import 'package:material_ui/material_ui.dart';

import '../session/profile_store.dart';
import '../session/reminders.dart';

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({
    super.key,
    required this.profile,
    required this.reminders,
  });

  final ProfileStore profile;
  final Reminders reminders;

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  bool _busy = false;

  static String fmt(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

  Future<void> _set(int? minutes) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (minutes == null) {
        await widget.reminders.cancel();
        await widget.profile.setReminder(null);
      } else if (await widget.reminders.schedule(minutes ~/ 60, minutes % 60)) {
        await widget.profile.setReminder(minutes);
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Уведомления запрещены. Разрешите их в настройках телефона.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pick() async {
    final cur = widget.profile.reminderMinutes ?? 19 * 60;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: cur ~/ 60, minute: cur % 60),
    );
    if (t != null) await _set(t.hour * 60 + t.minute);
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.profile.reminderMinutes;
    return Scaffold(
      appBar: AppBar(title: const Text('Напоминание')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Напоминать каждый день'),
            subtitle: Text(m == null ? 'Выключено' : 'В ${fmt(m)}'),
            value: m != null,
            onChanged: _busy ? null : (v) => v ? _pick() : _set(null),
          ),
          if (m != null)
            ListTile(
              title: const Text('Изменить время'),
              trailing: Text(fmt(m)),
              onTap: _busy ? null : _pick,
            ),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Одно уведомление в день. Время может сдвинуться на несколько минут: '
              'так телефон экономит батарею.',
            ),
          ),
        ],
      ),
    );
  }
}
