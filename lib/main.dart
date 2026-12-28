import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import 'content/course_repository.dart';
import 'content/models.dart';
import 'session/history_store.dart';
import 'ui/history_screen.dart';
import 'ui/session_flow.dart';

void main() => runApp(const ZvuchiApp());

class AppDeps {
  const AppDeps(this.course, this.history);

  final Course course;
  final HistoryStore history;

  static Future<AppDeps> load() async {
    final course = await loadCourse();
    final dir = await getApplicationSupportDirectory();
    final history = HistoryStore(Directory(dir.path));
    await history.load();
    return AppDeps(course, history);
  }
}

class ZvuchiApp extends StatelessWidget {
  const ZvuchiApp({super.key, this.deps, this.clock = DateTime.now});

  /// Injected in tests; loaded from assets and disk otherwise.
  final AppDeps? deps;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Звучи',
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: _Loader(deps: deps, clock: clock),
      );
}

class _Loader extends StatefulWidget {
  const _Loader({this.deps, required this.clock});

  final AppDeps? deps;
  final DateTime Function() clock;

  @override
  State<_Loader> createState() => _LoaderState();
}

class _LoaderState extends State<_Loader> {
  late final Future<AppDeps> _deps =
      widget.deps != null ? Future.value(widget.deps) : AppDeps.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<AppDeps>(
        future: _deps,
        builder: (context, snap) {
          if (snap.hasError) {
            return Scaffold(body: Center(child: Text('Не удалось загрузить: ${snap.error}')));
          }
          if (!snap.hasData) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return HomeShell(deps: snap.data!, clock: widget.clock);
        },
      );
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.deps, required this.clock});

  final AppDeps deps;
  final DateTime Function() clock;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  DateTime? _hoarseWarnedAt;

  Future<void> _start(Lesson lesson, Variant v) async {
    final r = await runSession(context, widget.deps.course, lesson, v, clock: widget.clock);
    if (r == null) return;
    await widget.deps.history.add(r);
    if (!mounted) return;
    setState(() {});
    _maybeWarnHoarse();
  }

  void _maybeWarnHoarse() {
    final now = widget.clock();
    final last = _hoarseWarnedAt;
    if (last != null && now.difference(last).inDays < 7) return;
    if (!widget.deps.history.persistentHoarseness(now)) return;
    _hoarseWarnedAt = now;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Хрипота держится долго'),
        content: const Text('Вы отмечали хриплый голос почти каждый день последние 4 недели. '
            'Это повод показаться врачу — ЛОРу или фониатру.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Понятно'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    final lessons = deps.course.lessons;
    final lesson = lessons[deps.history.nextLessonIndex(lessons.length)];
    final week = deps.history.sessionsThisWeek(widget.clock());
    final today = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(lesson.title, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () => _start(lesson, Variant.full),
          child: const Text('Начать, 10 минут'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: () => _start(lesson, Variant.short),
          child: const Text('Коротко, 3 минуты'),
        ),
        const SizedBox(height: 24),
        Text('На этой неделе: $week из 4'),
        const SizedBox(height: 8),
        const Text('Не медицинское изделие. При боли — остановитесь.'),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: Text(_tab == 0 ? 'Сегодня' : 'Прогресс')),
      body: _tab == 0 ? today : HistoryView(store: deps.history),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.today), label: 'Сегодня'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Прогресс'),
        ],
      ),
    );
  }
}
