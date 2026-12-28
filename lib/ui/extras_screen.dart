import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../content/models.dart';
import 'exercise_screen.dart';
import 'session_flow.dart';

/// Optional exercises outside the course: plank with speech, 60 s improv.
class ExtrasScreen extends StatelessWidget {
  const ExtrasScreen({
    super.key,
    required this.course,
    this.recordPanel,
    this.random,
  });

  final Course course;

  /// Builds the record panel for speech exercises; null hides recording.
  final Widget Function()? recordPanel;
  final Random? random;

  Future<void> _open(BuildContext context, Exercise e) async {
    final nav = Navigator.of(context);
    final check = await nav.push<HealthCheckResult>(
      MaterialPageRoute(
        builder: (_) => HealthCheckScreen(requested: Variant.full),
      ),
    );
    if (check == null) return;
    if (check.variant != Variant.full) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Сегодня голос лучше поберечь. Эти упражнения — в другой день.',
            ),
          ),
        );
      }
      return;
    }
    final Widget? extra = switch (e.id) {
      'speech.improv' => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TopicCard(topics: course.topics, random: random ?? Random()),
          if (recordPanel != null) recordPanel!(),
        ],
      ),
      _ => null,
    };
    final outcome = await nav.push<ExerciseOutcome>(
      MaterialPageRoute(
        builder: (_) =>
            ExerciseScreen(exercise: e, index: 0, count: 1, extra: extra),
      ),
    );
    if (outcome == ExerciseOutcome.painStop) {
      await nav.push(MaterialPageRoute(builder: (_) => const StopScreen()));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Дополнительно')),
    body: ListView(
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Необязательные упражнения. В историю курса не попадают.',
          ),
        ),
        for (final id in course.extras)
          ListTile(
            title: Text(course.exercises[id]!.title),
            subtitle: Text('${course.exercises[id]!.durationSec ~/ 60} мин'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open(context, course.exercises[id]!),
          ),
      ],
    ),
  );
}

/// Random prompt: one topic, or several words joined (e.g. three words).
class TopicCard extends StatefulWidget {
  const TopicCard({
    super.key,
    required this.topics,
    required this.random,
    this.count = 1,
    this.label = 'Тема',
    this.nextLabel = 'Другая тема',
  });

  final List<String> topics;
  final Random random;
  final int count;
  final String label;
  final String nextLabel;

  @override
  State<TopicCard> createState() => _TopicCardState();
}

class _TopicCardState extends State<TopicCard> {
  late List<String> _cur = _pick();

  List<String> _pick() {
    final pool = [...widget.topics]..shuffle(widget.random);
    return pool.take(widget.count).toList();
  }

  void _next() {
    if (widget.topics.length <= widget.count) return;
    var n = _pick();
    while (n.join() == _cur.join()) {
      n = _pick();
    }
    setState(() => _cur = n);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.label, style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(_cur.join(' · '), style: theme.textTheme.titleLarge),
            TextButton.icon(
              onPressed: _next,
              icon: const Icon(Icons.shuffle),
              label: Text(widget.nextLabel),
            ),
          ],
        ),
      ),
    );
  }
}
