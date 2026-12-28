import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../content/models.dart';
import '../session/exercise_timer.dart';

enum ExerciseOutcome { done, painStop }

class ExerciseScreen extends StatefulWidget {
  const ExerciseScreen({
    super.key,
    required this.exercise,
    required this.index,
    required this.count,
    this.clock,
    this.extra,
  });

  final Exercise exercise;
  final int index;
  final int count;
  final DateTime Function()? clock;

  /// Optional block-specific widget, e.g. the record panel in the speech block.
  final Widget? extra;

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  late final ExerciseTimer _timer = ExerciseTimer(
    Duration(seconds: widget.exercise.durationSec),
    clock: widget.clock,
  );
  Timer? _ticker;
  bool _signalled = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (!_timer.isRunning || !mounted) return;
      if (_timer.isFinished && !_signalled) {
        // Time is up: buzz so the user need not watch the screen.
        _signalled = true;
        _timer.pause();
        HapticFeedback.heavyImpact();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _toggle() =>
      setState(() => _timer.isRunning ? _timer.pause() : _timer.start());

  String _fmt(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final e = widget.exercise;
    final theme = Theme.of(context);
    final finished = _timer.isFinished;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.index + 1} из ${widget.count}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(e.title, style: theme.textTheme.headlineSmall),
          const SizedBox(height: 12),
          for (var i = 0; i < e.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${i + 1}. ${e.steps[i]}',
                style: theme.textTheme.bodyLarge,
              ),
            ),
          const SizedBox(height: 8),
          if (e.passage != null)
            Card(
              color: theme.colorScheme.secondaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(e.passage!, style: theme.textTheme.titleMedium),
              ),
            ),
          _Note(
            icon: Icons.touch_app_outlined,
            title: 'Что чувствовать',
            text: e.feel,
          ),
          _Note(
            icon: Icons.error_outline,
            title: 'Частая ошибка',
            text: e.commonMistake,
          ),
          _Note(
            icon: Icons.front_hand_outlined,
            title: 'Когда остановиться',
            text: e.stopWhen,
          ),
          const SizedBox(height: 16),
          Center(
            child: Semantics(
              liveRegion: true,
              label: 'Осталось ${_fmt(_timer.remaining)}',
              child: ExcludeSemantics(
                child: Text(
                  _fmt(_timer.remaining),
                  style: theme.textTheme.displayMedium,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          if (!finished)
            OutlinedButton.icon(
              onPressed: _toggle,
              icon: Icon(_timer.isRunning ? Icons.pause : Icons.play_arrow),
              label: Text(_timer.isRunning ? 'Пауза' : 'Старт'),
            ),
          if (widget.extra != null) ...[
            const SizedBox(height: 8),
            widget.extra!,
          ],
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => Navigator.pop(context, ExerciseOutcome.done),
            child: Text(finished ? 'Дальше' : 'Готово, дальше'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.tonal(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              foregroundColor: theme.colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, ExerciseOutcome.painStop),
            child: const Text('Больно — стоп'),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.title, required this.text});

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(text),
    ),
  );
}
