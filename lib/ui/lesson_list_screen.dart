import 'package:material_ui/material_ui.dart';

import '../content/models.dart';

/// All lessons of one course: finished ones can be repeated (FR-1.4),
/// the next one is open, later ones are locked until the previous is done.
class LessonListScreen extends StatelessWidget {
  const LessonListScreen({
    super.key,
    required this.track,
    required this.lessons,
    required this.done,
    required this.nextIndex,
  });

  final CourseTrack track;
  final List<Lesson> lessons;
  final Set<int> done;
  final int nextIndex;

  Future<void> _choose(BuildContext context, Lesson l) async {
    final v = await showModalBottomSheet<Variant>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.title, style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, Variant.full),
                child: const Text('Начать, 10 минут'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, Variant.short),
                child: const Text('Коротко, 3 минуты'),
              ),
            ],
          ),
        ),
      ),
    );
    if (v != null && context.mounted) Navigator.pop(context, (l, v));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(track.title)),
    body: ListView(
      children: [
        for (var i = 0; i < lessons.length; i++)
          () {
            final l = lessons[i];
            final isDone = done.contains(l.id);
            final open = isDone || i <= nextIndex;
            return ListTile(
              leading: Icon(
                isDone
                    ? Icons.check_circle
                    : open
                    ? Icons.play_circle_outline
                    : Icons.lock_outline,
              ),
              title: Text(l.title),
              subtitle: Text(
                isDone
                    ? 'Пройдено, можно повторить'
                    : open
                    ? 'Следующее'
                    : 'Откроется после предыдущего',
              ),
              enabled: open,
              onTap: open ? () => _choose(context, l) : null,
            );
          }(),
      ],
    ),
  );
}
