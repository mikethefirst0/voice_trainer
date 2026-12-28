import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../voice/voice_io.dart';
import 'compare_screen.dart';

/// rec_2026-12-28T13-05-00-000.m4a -> 28.12.2026 13:05
String recordingTitle(File f) {
  final m = RegExp(r'(rec|imp)_(\d{4})-(\d{2})-(\d{2})T(\d{2})-(\d{2})')
      .firstMatch(f.path);
  if (m == null) return f.uri.pathSegments.last;
  final kind = m[1] == 'imp' ? 'Импровизация' : 'Чтение';
  return '$kind · ${m[4]}.${m[3]}.${m[2]} ${m[5]}:${m[6]}';
}

/// '3 записи · 1,2 МБ'
String recordingsSummary(List<File> files) {
  final bytes = files.fold<int>(
    0,
    (s, f) => s + (f.existsSync() ? f.lengthSync() : 0),
  );
  final mb = (bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',');
  final n = files.length;
  final word = n % 10 == 1 && n % 100 != 11
      ? 'запись'
      : (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 12 || n % 100 > 14))
      ? 'записи'
      : 'записей';
  return '$n $word · $mb МБ';
}

class RecordingsScreen extends StatefulWidget {
  const RecordingsScreen({super.key, required this.store, required this.voice});

  final RecordingStore store;
  final VoiceIO voice;

  @override
  State<RecordingsScreen> createState() => _RecordingsScreenState();
}

class _RecordingsScreenState extends State<RecordingsScreen> {
  late Future<List<File>> _files = widget.store.list();

  @override
  void dispose() {
    widget.voice.stopPlayback();
    super.dispose();
  }

  Future<void> _deleteAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить все записи?'),
        content: const Text('История занятий и настройки останутся.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.voice.stopPlayback();
    await widget.store.deleteAll();
    setState(() => _files = widget.store.list());
  }

  Future<void> _delete(File f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить запись?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.store.delete(f);
    setState(() => _files = widget.store.list());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Мои записи'),
      actions: [
        IconButton(
          tooltip: 'Удалить все записи',
          icon: const Icon(Icons.delete_sweep_outlined),
          onPressed: _deleteAll,
        ),
      ],
    ),
    body: FutureBuilder<List<File>>(
      future: _files,
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final files = snap.data!;
        if (files.isEmpty) return const Center(child: Text('Записей пока нет'));
        final pair = comparisonPair(files);
        return ListView(
          children: [
            ListTile(
              leading: const Icon(Icons.sd_storage_outlined),
              title: Text(recordingsSummary(files)),
              subtitle: const Text('Хранятся только на этом телефоне'),
            ),
            if (pair != null)
              ListTile(
                leading: const Icon(Icons.compare_arrows),
                title: const Text('Было / стало'),
                subtitle: const Text(
                  'Сравнить первую и последнюю запись вслепую',
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => CompareScreen(
                      before: pair.$1,
                      after: pair.$2,
                      voice: widget.voice,
                    ),
                  ),
                ),
              )
            else
              const ListTile(
                leading: Icon(Icons.lock_clock),
                title: Text('Было / стало'),
                subtitle: Text('Откроется через 4 недели после первой записи'),
              ),
            for (final f in files)
              ListTile(
                title: Text(recordingTitle(f)),
                leading: IconButton(
                  tooltip: 'Послушать',
                  icon: const Icon(Icons.play_arrow),
                  onPressed: () => widget.voice.play(f.path),
                ),
                trailing: IconButton(
                  tooltip: 'Удалить',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _delete(f),
                ),
              ),
          ],
        );
      },
    ),
  );
}
