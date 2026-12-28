import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../session/backup.dart';
import '../session/history_store.dart';
import '../session/profile_store.dart';
import '../session/reminders.dart';
import '../session/favorites_store.dart';
import '../session/test_store.dart';
import '../voice/voice_io.dart';

typedef SaveBytes = Future<bool> Function(String name, Uint8List bytes);
typedef PickBytes = Future<Uint8List?> Function();

Future<bool> _defaultSave(String name, Uint8List bytes) async =>
    await FilePicker.saveFile(
      fileName: name,
      bytes: bytes,
      mimeType: 'application/zip',
    ) !=
    null;

Future<Uint8List?> _defaultPick() async {
  final f = await FilePicker.pickFile();
  return f?.readAsBytes();
}

class DataScreen extends StatefulWidget {
  const DataScreen({
    super.key,
    required this.base,
    required this.history,
    required this.profile,
    this.recordings,
    this.reminders,
    this.tests,
    this.favorites,
    this.clock = DateTime.now,
    this.save = _defaultSave,
    this.pick = _defaultPick,
  });

  /// App data directory; null disables backup (in-memory tests).
  final Directory? base;
  final HistoryStore history;
  final ProfileStore profile;
  final RecordingStore? recordings;
  final Reminders? reminders;
  final TestStore? tests;
  final FavoritesStore? favorites;
  final DateTime Function() clock;
  final SaveBytes save;
  final PickBytes pick;

  @override
  State<DataScreen> createState() => _DataScreenState();
}

class _DataScreenState extends State<DataScreen> {
  bool _withRecordings = false;
  bool _busy = false;

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<bool> _confirm(String title, String text, String ok) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ok),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _run(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
    } on BackupException catch (e) {
      _say(e.message);
    } on FileSystemException {
      _say('Не удалось записать файл');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backup() => _run(() async {
    final now = widget.clock();
    final bytes = await Backup.create(
      widget.base!,
      includeRecordings: _withRecordings,
      now: now,
    );
    final d =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    if (await widget.save('zvuchi_$d.zip', bytes)) _say('Копия сохранена');
  });

  Future<void> _restore() async {
    if (_busy) return;
    final bytes = await widget.pick();
    if (bytes == null) return;
    if (!await _confirm(
      'Восстановить?',
      'История и «Мои звуки» будут заменены данными из копии.',
      'Восстановить',
    )) {
      return;
    }
    await _run(() async {
      await Backup.restore(widget.base!, bytes);
      await widget.history.load();
      await widget.profile.load();
      await widget.tests?.load();
      await widget.favorites?.load();
      _say('Данные восстановлены');
    });
  }

  Future<void> _deleteAll() async {
    if (_busy) return;
    if (!await _confirm(
      'Удалить всё?',
      'Будут удалены история, «Мои звуки» и все записи голоса.',
      'Удалить',
    )) {
      return;
    }
    if (!mounted) return;
    if (!await _confirm(
      'Точно удалить?',
      'Восстановить можно будет только из резервной копии.',
      'Да, удалить всё',
    )) {
      return;
    }
    await _run(() async {
      await widget.history.clear();
      await widget.profile.clear();
      await widget.tests?.clear();
      await widget.favorites?.clear();
      await widget.recordings?.deleteAll();
      await widget.reminders?.cancel();
      _say('Все данные удалены');
    });
  }

  @override
  Widget build(BuildContext context) {
    final canBackup = widget.base != null && !_busy;
    return Scaffold(
      appBar: AppBar(title: const Text('Данные')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Все данные хранятся только на этом телефоне. '
            'Резервную копию можно сохранить в файл и перенести.',
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Включить записи голоса'),
            subtitle: const Text(
              'Копия станет больше и будет содержать ваш голос',
            ),
            value: _withRecordings,
            onChanged: (v) => setState(() => _withRecordings = v),
          ),
          FilledButton.icon(
            onPressed: canBackup ? _backup : null,
            icon: const Icon(Icons.save_alt),
            label: const Text('Сохранить копию'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: canBackup ? _restore : null,
            icon: const Icon(Icons.restore),
            label: const Text('Восстановить из копии'),
          ),
          const SizedBox(height: 32),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: _busy ? null : _deleteAll,
            icon: const Icon(Icons.delete_forever),
            label: const Text('Удалить всё'),
          ),
          if (_busy) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
          ],
        ],
      ),
    );
  }
}
