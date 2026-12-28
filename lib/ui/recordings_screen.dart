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
    appBar: AppBar(title: const Text('Мои записи')),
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
