import 'dart:io';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../voice/voice_io.dart';

/// Days between first and last recording needed for comparison (FR-4.3).
const compareAfterDays = 27;

/// Parses the timestamp encoded by RecordingStore.newPath.
DateTime? recordingDate(File f) {
  final m = RegExp(r'rec_(\d{4})-(\d{2})-(\d{2})T(\d{2})-(\d{2})')
      .firstMatch(f.uri.pathSegments.last);
  if (m == null) return null;
  return DateTime(
    int.parse(m[1]!),
    int.parse(m[2]!),
    int.parse(m[3]!),
    int.parse(m[4]!),
    int.parse(m[5]!),
  );
}

/// Earliest and latest recordings if they are far enough apart.
(File before, File after)? comparisonPair(List<File> files) {
  final dated = [
    for (final f in files)
      if (recordingDate(f) case final d?) (f, d),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  if (dated.length < 2) return null;
  final first = dated.first;
  final last = dated.last;
  if (last.$2.difference(first.$2).inDays < compareAfterDays) return null;
  return (first.$1, last.$1);
}

class CompareScreen extends StatefulWidget {
  const CompareScreen({
    super.key,
    required this.before,
    required this.after,
    required this.voice,
    this.random,
  });

  final File before;
  final File after;
  final VoiceIO voice;
  final Random? random;

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  late final bool _beforeIsA = (widget.random ?? Random()).nextBool();
  String? _choice;

  File get _a => _beforeIsA ? widget.before : widget.after;
  File get _b => _beforeIsA ? widget.after : widget.before;

  @override
  void dispose() {
    widget.voice.stopPlayback();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final choice = _choice;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Было / стало')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Послушайте обе записи. Какая звучит увереннее и чётче? '
            'Что из них раньше, вы узнаете после выбора.',
          ),
          const SizedBox(height: 16),
          for (final (label, file) in [('А', _a), ('Б', _b)])
            Card(
              child: ListTile(
                leading: IconButton(
                  tooltip: 'Послушать запись $label',
                  icon: const Icon(Icons.play_arrow),
                  onPressed: () => widget.voice.play(file.path),
                ),
                title: Text('Запись $label', style: t.titleMedium),
                subtitle: choice == null
                    ? null
                    : Text(
                        file == widget.before
                            ? 'Было (первая запись)'
                            : 'Стало (последняя)',
                      ),
                trailing: choice == null
                    ? OutlinedButton(
                        onPressed: () => setState(() => _choice = label),
                        child: const Text('Лучше'),
                      )
                    : (choice == label ? const Icon(Icons.check) : null),
              ),
            ),
          if (choice != null) ...[
            const SizedBox(height: 16),
            Text(
              (choice == 'А' ? _a : _b) == widget.after
                  ? 'Вы выбрали последнюю запись. Тренировки слышны.'
                  : 'Вы выбрали первую запись. Так бывает: сравнивайте по одному признаку — '
                        'громкость, чёткость, паузы — и продолжайте.',
              style: t.bodyLarge,
            ),
          ],
        ],
      ),
    );
  }
}
