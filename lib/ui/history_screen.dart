import 'package:material_ui/material_ui.dart';

import '../content/models.dart';
import '../session/history_store.dart';

class HistoryView extends StatelessWidget {
  const HistoryView({super.key, required this.store, this.course});

  final HistoryStore store;

  /// Used to show lesson titles; falls back to the lesson number.
  final Course? course;

  String _title(int lessonId) {
    for (final l in course?.lessons ?? const <Lesson>[]) {
      if (l.id == lessonId) return l.title;
    }
    return 'Занятие $lessonId';
  }

  static String label(SessionRecord r) {
    if (r.status == SessionStatus.stoppedPain) return 'Остановлено';
    if (r.status == SessionStatus.abandoned) {
      return r.soreThroat || r.hoarse ? 'Отдых' : 'Не закончено';
    }
    return switch (r.variant) {
      Variant.full => 'Полное',
      Variant.short => 'Короткое',
      Variant.silent => 'Без голоса',
    };
  }

  @override
  Widget build(BuildContext context) {
    final items = store.records.reversed.toList();
    if (items.isEmpty) {
      return const Center(child: Text('Занятий пока нет'));
    }
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final r = items[i];
        final d = r.date;
        final date =
            '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
        return ListTile(
          title: Text('${_title(r.lessonId)} · ${label(r)}'),
          subtitle: Text(date),
        );
      },
    );
  }
}

/// Practice streak and a 14-day strip for the «Прогресс» tab.
class StreakCard extends StatelessWidget {
  const StreakCard({super.key, required this.store, required this.now});

  final HistoryStore store;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final days = [
      for (var i = 13; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
    ];
    final active = days.where(store.practicedOn).length;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Дней подряд: ${store.streak(now)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'За 7 дней: ${store.activeDays(now, 7)} · '
              'всего занятий: ${store.doneCount}',
            ),
            const SizedBox(height: 8),
            Semantics(
              label: 'За 14 дней занимались $active дней',
              excludeSemantics: true,
              child: Row(
                children: [
                  for (final d in days)
                    Expanded(
                      child: Container(
                        height: 16,
                        margin: const EdgeInsets.symmetric(horizontal: 1.5),
                        decoration: BoxDecoration(
                          color: store.practicedOn(d)
                              ? scheme.primary
                              : scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
