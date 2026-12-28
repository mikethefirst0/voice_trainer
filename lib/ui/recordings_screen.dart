import 'dart:io';

import 'package:flutter/material.dart';

import '../voice/voice_io.dart';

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

  /// rec_2026-12-28T13-05-00-000.m4a -> 28.12.2026 13:05
  static String title(File f) {
    final m = RegExp(r'rec_(\d{4})-(\d{2})-(\d{2})T(\d{2})-(\d{2})').firstMatch(f.path);
    if (m == null) return f.uri.pathSegments.last;
    return '${m[3]}.${m[2]}.${m[1]} ${m[4]}:${m[5]}';
  }

  Future<void> _delete(File f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить запись?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Удалить')),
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
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final files = snap.data!;
            if (files.isEmpty) return const Center(child: Text('Записей пока нет'));
            return ListView(
              children: [
                for (final f in files)
                  ListTile(
                    title: Text(title(f)),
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
