import 'package:flutter/material.dart';

import '../content/models.dart';
import 'exercise_screen.dart';

enum SessionStatus { done, stoppedPain, abandoned }

/// Runs health check, then exercises one by one. Returns the final status.
Future<SessionStatus> runSession(
  BuildContext context,
  Course course,
  Lesson lesson,
  Variant requested,
) async {
  final nav = Navigator.of(context);
  final check = await nav.push<Variant?>(
    MaterialPageRoute(builder: (_) => HealthCheckScreen(requested: requested)),
  );
  if (check == null) return SessionStatus.abandoned;

  final plan = course.plan(lesson, check);
  for (var i = 0; i < plan.length; i++) {
    final outcome = await nav.push<ExerciseOutcome>(
      MaterialPageRoute(
        builder: (_) => ExerciseScreen(exercise: plan[i], index: i, count: plan.length),
      ),
    );
    if (outcome == null) return SessionStatus.abandoned;
    if (outcome == ExerciseOutcome.painStop) {
      await nav.push(MaterialPageRoute(builder: (_) => const StopScreen()));
      return SessionStatus.stoppedPain;
    }
  }
  await nav.push(MaterialPageRoute(builder: (_) => const DoneScreen()));
  return SessionStatus.done;
}

class HealthCheckScreen extends StatefulWidget {
  const HealthCheckScreen({super.key, required this.requested});

  final Variant requested;

  @override
  State<HealthCheckScreen> createState() => _HealthCheckScreenState();
}

class _HealthCheckScreenState extends State<HealthCheckScreen> {
  bool _sore = false;
  bool _hoarse = false;

  @override
  Widget build(BuildContext context) {
    final problem = _sore || _hoarse;
    return Scaffold(
      appBar: AppBar(title: const Text('Перед занятием')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Горло болит'),
            value: _sore,
            onChanged: (v) => setState(() => _sore = v),
          ),
          SwitchListTile(
            title: const Text('Голос хриплый'),
            value: _hoarse,
            onChanged: (v) => setState(() => _hoarse = v),
          ),
          const SizedBox(height: 16),
          if (!problem)
            FilledButton(
              onPressed: () => Navigator.pop(context, widget.requested),
              child: const Text('Всё хорошо, начать'),
            )
          else ...[
            const Text('Сегодня голос лучше поберечь.'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pop(context, Variant.silent),
              child: const Text('Занятие без голоса'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отдохнуть сегодня'),
            ),
          ],
        ],
      ),
    );
  }
}

class StopScreen extends StatelessWidget {
  const StopScreen({super.key});

  @override
  Widget build(BuildContext context) => _Message(
        title: 'Занятие остановлено',
        text: 'Отдохните и не напрягайте голос. Если хрипота держится дольше 3 недель, '
            'больно говорить или глотать, трудно дышать — обратитесь к врачу.',
      );
}

class DoneScreen extends StatelessWidget {
  const DoneScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const _Message(title: 'Занятие пройдено', text: 'Хорошая работа. До завтра.');
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title), automaticallyImplyLeading: false),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(text, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 24),
              FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Готово')),
            ],
          ),
        ),
      );
}
