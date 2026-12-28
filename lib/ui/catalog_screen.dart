import 'package:material_ui/material_ui.dart';

import '../app_deps.dart';
import '../content/models.dart';
import 'exercise_extras.dart';
import 'exercise_screen.dart';
import 'session_flow.dart';

/// Searchable list of all exercises, filtered by section.
class CatalogView extends StatefulWidget {
  const CatalogView({super.key, required this.deps, required this.clock});

  final AppDeps deps;
  final DateTime Function() clock;

  @override
  State<CatalogView> createState() => _CatalogViewState();
}

/// Exercises matching [query] (title, steps, feel) within [category].
List<Exercise> filterExercises(
  Iterable<Exercise> all,
  String query,
  Category? category,
) {
  final q = query.trim().toLowerCase();
  final res = all.where((e) {
    if (category != null && e.category != category) return false;
    if (q.isEmpty) return true;
    return '${e.title} ${e.steps.join(' ')} ${e.feel}'.toLowerCase().contains(
      q,
    );
  }).toList();
  res.sort((a, b) {
    final c = a.category.index.compareTo(b.category.index);
    return c != 0 ? c : a.title.compareTo(b.title);
  });
  return res;
}

class _CatalogViewState extends State<CatalogView> {
  final _search = TextEditingController();
  Category? _cat;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.deps.course.exercises.values;
    final items = filterExercises(all, _search.text, _cat);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _search,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Поиск упражнения',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text('Все · ${all.length}'),
                  selected: _cat == null,
                  onSelected: (_) => setState(() => _cat = null),
                ),
                for (final c in Category.values)
                  if (all.any((e) => e.category == c))
                    ChoiceChip(
                      label: Text(c.label),
                      selected: _cat == c,
                      onSelected: (_) => setState(() => _cat = c),
                    ),
              ],
            ),
          ),
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text('Ничего не нашлось')),
          ),
        for (final e in items)
          ListTile(
            title: Text(e.title),
            subtitle: Text(
              '${e.category.label} · ${_dur(e.durationSec)}'
              '${e.silent ? ' · без голоса' : ''}',
            ),
            trailing: Tooltip(
              message: 'Уровень доказательности ${e.evidence}',
              child: CircleAvatar(radius: 14, child: Text(e.evidence)),
            ),
            onTap: () => runSingle(context, widget.deps, e, widget.clock),
          ),
      ],
    );
  }
}

String _dur(int sec) => sec < 60 ? '$sec с' : '${(sec / 60).round()} мин';

/// Runs one exercise outside a course. Voiced exercises go through the
/// health check first; nothing is written to course history.
Future<void> runSingle(
  BuildContext context,
  AppDeps d,
  Exercise e,
  DateTime Function() clock,
) async {
  final nav = Navigator.of(context);
  var ex = e;
  if (!e.silent) {
    final check = await nav.push<HealthCheckResult>(
      MaterialPageRoute(
        builder: (_) => const HealthCheckScreen(requested: Variant.full),
      ),
    );
    if (check == null || check.variant == null) return;
    if (check.variant == Variant.silent) {
      ex = d.course.exercises[e.silentAlternative]!;
    }
  }
  final outcome = await nav.push<ExerciseOutcome>(
    MaterialPageRoute(
      builder: (_) => ExerciseScreen(
        exercise: ex,
        index: 0,
        count: 1,
        extra: exerciseExtra(d, ex, clock),
      ),
    ),
  );
  if (outcome == ExerciseOutcome.painStop) {
    await nav.push(MaterialPageRoute(builder: (_) => const StopScreen()));
  }
}
