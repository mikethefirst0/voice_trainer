import 'package:material_ui/material_ui.dart';

import 'haptics.dart';

import '../content/models.dart';
import '../session/history_store.dart';
import 'exercise_screen.dart';

class HealthCheckResult {
  const HealthCheckResult({
    this.variant,
    required this.sore,
    required this.hoarse,
  });

  /// Null means the user chose to rest today.
  final Variant? variant;
  final bool sore;
  final bool hoarse;
}

/// Runs health check, then exercises one by one. Returns the record to store,
/// or null if the user backed out of the health check.
Future<SessionRecord?> runSession(
  BuildContext context,
  Course course,
  Lesson lesson,
  Variant requested, {
  DateTime Function() clock = DateTime.now,
  Widget Function(Exercise)? extraFor,
}) async {
  final nav = Navigator.of(context);
  final check = await nav.push<HealthCheckResult>(
    MaterialPageRoute(builder: (_) => HealthCheckScreen(requested: requested)),
  );
  if (check == null) return null;

  SessionRecord record(Variant v, SessionStatus s) => SessionRecord(
    date: clock(),
    lessonId: lesson.id,
    variant: v,
    status: s,
    soreThroat: check.sore,
    hoarse: check.hoarse,
  );

  final variant = check.variant;
  if (variant == null) return record(Variant.silent, SessionStatus.abandoned);

  final plan = course.plan(lesson, variant);
  for (var i = 0; i < plan.length; i++) {
    final outcome = await nav.push<ExerciseOutcome>(
      MaterialPageRoute(
        builder: (_) => ExerciseScreen(
          exercise: plan[i],
          index: i,
          count: plan.length,
          extra: extraFor?.call(plan[i]),
        ),
      ),
    );
    if (outcome == null) return record(variant, SessionStatus.abandoned);
    if (outcome == ExerciseOutcome.painStop) {
      await nav.push(MaterialPageRoute(builder: (_) => const StopScreen()));
      return record(variant, SessionStatus.stoppedPain);
    }
  }
  await nav.push(MaterialPageRoute(builder: (_) => const DoneScreen()));
  return record(variant, SessionStatus.done);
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
              onPressed: () => Navigator.pop(
                context,
                HealthCheckResult(
                  variant: widget.requested,
                  sore: false,
                  hoarse: false,
                ),
              ),
              child: const Text('Всё хорошо, начать'),
            )
          else ...[
            const Text('Сегодня голос лучше поберечь.'),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => Navigator.pop(
                context,
                HealthCheckResult(
                  variant: Variant.silent,
                  sore: _sore,
                  hoarse: _hoarse,
                ),
              ),
              child: const Text('Занятие без голоса'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(
                context,
                HealthCheckResult(sore: _sore, hoarse: _hoarse),
              ),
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
    text:
        'Отдохните и не напрягайте голос. Если хрипота держится дольше 3 недель, '
        'больно говорить или глотать, трудно дышать — обратитесь к врачу.',
  );
}

class DoneScreen extends StatelessWidget {
  const DoneScreen({super.key});

  @override
  Widget build(BuildContext context) => const _Message(
    title: 'Занятие пройдено',
    text: 'Хорошая работа. До завтра.',
    celebrate: true,
  );
}

class _Message extends StatelessWidget {
  const _Message({
    required this.title,
    required this.text,
    this.celebrate = false,
  });

  final String title;
  final String text;
  final bool celebrate;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title), automaticallyImplyLeading: false),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (celebrate) const _Celebrate(),
        Text(text, style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Готово'),
        ),
      ],
    ),
  );
}

/// Springy check mark with a strong haptic: the "lesson done" moment.
class _Celebrate extends StatefulWidget {
  const _Celebrate();

  @override
  State<_Celebrate> createState() => _CelebrateState();
}

class _CelebrateState extends State<_Celebrate> {
  @override
  void initState() {
    super.initState();
    Haptics.success();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.3, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.elasticOut,
          builder: (_, v, child) => Transform.scale(scale: v, child: child),
          child: Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [s.primary, Color.lerp(s.primary, s.tertiary, 0.55)!],
              ),
            ),
            child: Icon(
              Icons.check_rounded,
              size: 64,
              color: s.onPrimary,
              semanticLabel: 'Готово',
            ),
          ),
        ),
      ),
    );
  }
}
