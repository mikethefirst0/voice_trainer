import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../voice/voice_io.dart';

enum _State { idle, recording, recorded, denied }

/// Record -> listen panel used in the speech block (FR-4.1, FR-4.2).
class RecordPanel extends StatefulWidget {
  const RecordPanel({
    super.key,
    required this.voice,
    required this.pathFor,
    this.clock = DateTime.now,
  });

  final VoiceIO voice;
  final String Function(DateTime now) pathFor;
  final DateTime Function() clock;

  @override
  State<RecordPanel> createState() => _RecordPanelState();
}

class _RecordPanelState extends State<RecordPanel> {
  _State _state = _State.idle;
  String? _path;

  /// All takes recorded in this panel, oldest first.
  final List<String> _takes = [];
  double _level = 0;
  StreamSubscription<double>? _levelSub;
  Timer? _limit;
  bool _busy = false;

  @override
  void dispose() {
    _levelSub?.cancel();
    _limit?.cancel();
    if (_state == _State.recording) widget.voice.stopRecording();
    widget.voice.stopPlayback();
    super.dispose();
  }

  Future<bool> _ensurePermission() async {
    if (await widget.voice.hasPermission(request: false)) return true;
    if (!mounted) return false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Нужен микрофон'),
        content: const Text(
          'Запись нужна, чтобы вы услышали себя со стороны. '
          'Она хранится только на этом телефоне и никуда не отправляется.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Не сейчас'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Разрешить'),
          ),
        ],
      ),
    );
    if (ok != true) return false;
    return widget.voice.hasPermission(request: true);
  }

  Future<void> _start() async {
    if (_busy) return;
    _busy = true;
    try {
      if (!await _ensurePermission()) {
        if (mounted) setState(() => _state = _State.denied);
        return;
      }
      final path = widget.pathFor(widget.clock());
      try {
        await widget.voice.startRecording(path);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(
              content: Text(
                'Не удалось начать запись. Микрофон может быть занят.',
              ),
            ),
          );
        }
        return;
      }
      _levelSub = widget.voice.levels().listen((l) {
        if (mounted) setState(() => _level = l);
      });
      _limit = Timer(maxRecording, _stop);
      if (mounted) setState(() => _state = _State.recording);
    } finally {
      _busy = false;
    }
  }

  Future<void> _stop() async {
    if (_state != _State.recording) return;
    _limit?.cancel();
    unawaited(_levelSub?.cancel());
    _levelSub = null;
    final path = await widget.voice.stopRecording();
    if (!mounted) return;
    setState(() {
      _path = path;
      if (path != null) _takes.add(path);
      _level = 0;
      _state = path == null ? _State.idle : _State.recorded;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Запись', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            switch (_state) {
              _State.recording => Column(
                children: [
                  LinearProgressIndicator(
                    value: _level,
                    semanticsLabel: 'Громкость',
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed: _stop,
                    icon: const Icon(Icons.stop),
                    label: const Text('Остановить запись'),
                  ),
                ],
              ),
              _State.recorded => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_takes.length > 1)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < _takes.length; i++)
                          OutlinedButton.icon(
                            onPressed: () => widget.voice.play(_takes[i]),
                            icon: const Icon(Icons.play_arrow),
                            label: Text('Дубль ${i + 1}'),
                          ),
                      ],
                    ),
                  if (_takes.length > 1) const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => widget.voice.play(_path!),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Послушать'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _start,
                          icon: const Icon(Icons.mic),
                          label: const Text('Ещё раз'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              _State.denied => Column(
                children: [
                  const Text(
                    'Без микрофона запись недоступна. Разрешение можно дать '
                    'в настройках телефона. Упражнение можно делать и без записи.',
                  ),
                  TextButton(
                    onPressed: _start,
                    child: const Text('Попробовать снова'),
                  ),
                ],
              ),
              _State.idle => FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.mic),
                label: const Text('Записать (до 2 минут)'),
              ),
            },
          ],
        ),
      ),
    );
  }
}
