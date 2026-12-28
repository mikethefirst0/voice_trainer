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
