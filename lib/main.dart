import 'package:material_ui/material_ui.dart';

import 'app_deps.dart';
import 'content/models.dart';
import 'session/history_store.dart';
import 'ui/catalog_screen.dart';
import 'ui/knowledge_screen.dart';
import 'ui/tests_screen.dart';
import 'ui/theme.dart';
import 'ui/haptics.dart';
import 'ui/today_hero.dart';
import 'ui/data_screen.dart';
import 'ui/exercise_extras.dart';
import 'ui/extras_screen.dart';
import 'ui/history_screen.dart';
import 'ui/info_screens.dart';
import 'ui/lesson_list_screen.dart';
import 'ui/reminder_screen.dart';
import 'ui/record_panel.dart';
import 'ui/recordings_screen.dart';
import 'ui/session_flow.dart';
import 'ui/sounds_screens.dart';

export 'app_deps.dart';

void main() => runApp(const ZvuchiApp());

class ZvuchiApp extends StatelessWidget {
  const ZvuchiApp({super.key, this.deps, this.clock = DateTime.now});

  /// Injected in tests; loaded from assets and disk otherwise.
  final AppDeps? deps;
  final DateTime Function() clock;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Звучи',
    theme: buildTheme(Brightness.light),
    darkTheme: buildTheme(Brightness.dark),
    themeMode: ThemeMode.system,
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
  late final Future<AppDeps> _deps = widget.deps != null
      ? Future.value(widget.deps)
      : AppDeps.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<AppDeps>(
    future: _deps,
    builder: (context, snap) {
      if (snap.hasError) {
        return Scaffold(
          body: Center(child: Text('Не удалось загрузить: ${snap.error}')),
        );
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
  static const _titles = ['Сегодня', 'Тесты', 'Каталог', 'Знания', 'Прогресс'];
  late int _track = _initialTrack();

  int _initialTrack() {
    final i = widget.deps.course.tracks.indexWhere(
      (t) => t.id == widget.deps.profile.trackId,
    );
    return i < 0 ? 0 : i;
  }

  DateTime? _hoarseWarnedAt;

  Future<void> _start(Lesson lesson, Variant v) async {
    final d = widget.deps;
    final r = await runSession(
      context,
      d.course,
      lesson,
      v,
      clock: widget.clock,
      extraFor: (e) => exerciseExtra(d, e, widget.clock),
    );
    if (r == null) return;
    await widget.deps.history.add(r);
    await _skipTodayReminder(r);
    if (!mounted) return;
    setState(() {});
    _maybeWarnHoarse();
  }

  /// Already practiced today: move the reminder to tomorrow.
  Future<void> _skipTodayReminder(SessionRecord r) async {
    final rem = widget.deps.reminders;
    final m = widget.deps.profile.reminderMinutes;
    if (rem == null || m == null || r.status == SessionStatus.abandoned) return;
    try {
      await rem.schedule(m ~/ 60, m % 60, skipToday: true);
    } catch (_) {
      // Reminder is best-effort; never break the session flow.
    }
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
        content: const Text(
          'Вы отмечали хриплый голос почти каждый день последние 4 недели. '
          'Это повод показаться врачу — ЛОРу или фониатру.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Понятно'),
          ),
        ],
      ),
    );
  }

  Widget _progress(AppDeps deps) {
    final voice = deps.voice;
    final recs = deps.recordings;
    return Column(
      children: [
        if (voice != null && recs != null)
          ListTile(
            leading: const Icon(Icons.mic),
            title: const Text('Мои записи'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => RecordingsScreen(store: recs, voice: voice),
              ),
            ),
          ),
        StreakCard(store: deps.history, now: widget.clock()),
        TestsProgressCard(store: deps.tests),
        Expanded(
          child: HistoryView(store: deps.history, course: deps.course),
        ),
      ],
    );
  }

  Widget _more(AppDeps deps) {
    void go(Widget w) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => w),
    ).then((_) => setState(() {}));
    final mine = deps.profile.mySounds;
    return ListView(
      children: [
        ListTile(
          leading: const Icon(Icons.record_voice_over),
          title: const Text('Мои звуки'),
          subtitle: Text(
            mine.isEmpty ? 'Не выбраны' : mine.map((g) => g.label).join('; '),
          ),
          onTap: () => go(MySoundsScreen(profile: deps.profile)),
        ),
        ListTile(
          leading: const Icon(Icons.fact_check_outlined),
          title: const Text('Тест Яндекса'),
          onTap: () =>
              go(YandexTestScreen(profile: deps.profile, clock: widget.clock)),
        ),
        if (deps.reminders != null)
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Напоминание'),
            onTap: () => go(
              ReminderScreen(profile: deps.profile, reminders: deps.reminders!),
            ),
          ),
        ListTile(
          leading: const Icon(Icons.fitness_center),
          title: const Text('Дополнительно'),
          subtitle: const Text('Планка с речью, минута без подготовки'),
          onTap: () => go(
            ExtrasScreen(
              course: deps.course,
              recordPanel: deps.voice == null || deps.recordings == null
                  ? null
                  : () => RecordPanel(
                      voice: deps.voice!,
                      pathFor: (now) =>
                          deps.recordings!.newPath(now, prefix: 'imp'),
                      clock: widget.clock,
                    ),
            ),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: const Text('О приложении'),
          onTap: () => go(const AboutScreen()),
        ),
        ListTile(
          leading: const Icon(Icons.folder_outlined),
          title: const Text('Данные'),
          subtitle: const Text('Резервная копия, удаление'),
          onTap: () => go(
            DataScreen(
              base: deps.base,
              history: deps.history,
              profile: deps.profile,
              recordings: deps.recordings,
              reminders: deps.reminders,
              tests: deps.tests,
              favorites: deps.favorites,
              clock: widget.clock,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    if (!deps.profile.onboardingDone) {
      return OnboardingScreen(
        onDone: () async {
          await deps.profile.setOnboardingDone();
          if (mounted) setState(() {});
        },
      );
    }
    final tracks = deps.course.tracks;
    final track = tracks[_track.clamp(0, tracks.length - 1)];
    final lessons = deps.course.lessonsOf(track);
    final nextIndex = deps.history.nextIndexIn(track.lessonIds);
    final lesson = lessons[nextIndex];
    final done = deps.history.doneLessons;
    final doneHere = track.lessonIds.where(done.contains).length;
    final week = deps.history.sessionsThisWeek(widget.clock());
    final favs = [
      for (final id in deps.favorites.ids.toList()..sort())
        ?deps.course.exercises[id],
    ]..sort((a, b) => a.title.compareTo(b.title));
    final today = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (tracks.length > 1) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < tracks.length; i++)
                ChoiceChip(
                  label: Text(tracks[i].title),
                  selected: _track == i,
                  onSelected: (_) {
                    Haptics.selection();
                    setState(() => _track = i);
                    deps.profile.setTrack(tracks[i].id);
                  },
                ),
            ],
          ),
          if (_track > 0 &&
              deps.history.nextIndexIn(tracks.first.lessonIds) == 0)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Советуем начать с курса «Голос и дикция»: '
                'импровизации нужен свободный голос.',
              ),
            ),
          const SizedBox(height: 16),
        ],
        TodayHero(
          lessonTitle: lesson.title,
          done: doneHere,
          total: lessons.length,
          streak: deps.history.streak(widget.clock()),
          hint: streakHint(
            deps.history.streak(widget.clock()),
            deps.history.practicedOn(widget.clock()),
          ),
          onFull: () => _start(lesson, Variant.full),
          onShort: () => _start(lesson, Variant.short),
          onQuick: () => _start(lesson, Variant.short),
        ),
        TextButton(
          onPressed: () async {
            final pick = await Navigator.push<(Lesson, Variant)>(
              context,
              MaterialPageRoute(
                builder: (_) => LessonListScreen(
                  track: track,
                  lessons: lessons,
                  done: done,
                  nextIndex: nextIndex,
                ),
              ),
            );
            if (pick != null) await _start(pick.$1, pick.$2);
          },
          child: const Text('Все занятия'),
        ),
        const SizedBox(height: 24),
        if (favs.isNotEmpty) ...[
          Text('Избранное', style: Theme.of(context).textTheme.titleMedium),
          for (final e in favs)
            PressScale(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.star),
                title: Text(e.title),
                trailing: const Icon(Icons.play_arrow),
                onTap: () async {
                  Haptics.tap();
                  await runSingle(context, deps, e, widget.clock);
                  if (mounted) setState(() {});
                },
              ),
            ),
          const SizedBox(height: 16),
        ],
        if (deps.profile.retestDue(widget.clock()))
          Card(
            child: ListTile(
              leading: const Icon(Icons.fact_check_outlined),
              title: const Text('Прошло 3 недели с теста Яндекса'),
              subtitle: const Text('Пройдите его снова и сравните результат'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => YandexTestScreen(
                    profile: deps.profile,
                    clock: widget.clock,
                  ),
                ),
              ).then((_) => setState(() {})),
            ),
          ),
        Text('На этой неделе: $week из 4'),
        const SizedBox(height: 8),
        const Text('Не медицинское изделие. При боли — остановитесь.'),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_tab]),
        actions: [
          IconButton(
            tooltip: 'Настройки',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('Настройки')),
                  body: _more(deps),
                ),
              ),
            ).then((_) => setState(() {})),
          ),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.02),
              end: Offset.zero,
            ).animate(a),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey(_tab),
          child: switch (_tab) {
            0 => today,
            1 => TestsView(store: deps.tests, clock: widget.clock),
            2 => CatalogView(deps: deps, clock: widget.clock),
            3 => KnowledgeView(deps: deps, clock: widget.clock),
            _ => _progress(deps),
          },
        ),
      ),
      // Tab labels are single words: cap their scale so they never break
      // mid-word (system navigation does the same); body text still scales.
      bottomNavigationBar: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.0,
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) {
            if (i != _tab) Haptics.selection();
            setState(() => _tab = i);
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.today), label: 'Сегодня'),
            NavigationDestination(
              icon: Icon(Icons.assignment_outlined),
              label: 'Тесты',
            ),
            NavigationDestination(
              icon: Icon(Icons.fitness_center),
              label: 'Каталог',
            ),
            NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              label: 'Знания',
            ),
            NavigationDestination(
              icon: Icon(Icons.insights),
              label: 'Прогресс',
            ),
          ],
        ),
      ),
    );
  }
}

/// Text above the quick-start button on «Сегодня».
String streakHint(int streak, bool doneToday) {
  if (doneToday) return 'Серия: $streak дн. Сегодня уже занимались.';
  if (streak == 0) return 'Начните серию: короткое занятие на 3 минуты.';
  return 'Серия: $streak дн. Позанимайтесь сегодня, чтобы не прервать её.';
}
