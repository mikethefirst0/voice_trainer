import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../session/test_store.dart';

enum TestKind { stopwatch, timedCount, count, reading, quiz }

class SelfTest {
  const SelfTest({
    required this.id,
    required this.title,
    required this.what,
    required this.steps,
    required this.kind,
    required this.unit,
    this.higherIsBetter = true,
    this.seconds = 0,
    this.prompt = '',
  });

  final String id;
  final String title;
  final String what;
  final List<String> steps;
  final TestKind kind;
  final String unit;
  final bool higherIsBetter;

  /// Duration for [TestKind.timedCount].
  final int seconds;

  /// Question for count input.
  final String prompt;
}

const readingText =
    'Утром на остановке стояли трое: старушка с корзиной яблок, '
    'мальчик с футбольным мячом и мужчина в сером пальто. Автобус опаздывал. '
    'Старушка рассказывала, что яблоки из её сада, и предлагала попробовать. '
    'Мальчик взял одно, поблагодарил и спросил, как называется сорт. '
    'Мужчина улыбнулся и сказал, что такие росли у его бабушки в деревне. '
    'Когда автобус наконец подошёл, все трое уже разговаривали как старые '
    'знакомые, и никто не заметил, что ждать пришлось почти двадцать минут.';

int get readingWords =>
    readingText.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

const selfQuiz = [
  'Голос устаёт к концу дня',
  'Приходится напрягаться, чтобы меня услышали',
  'Меня переспрашивают',
  'Голос садится или хрипит',
  'Неловко слушать свой голос в записи',
];

const quizOptions = ['Никогда', 'Редко', 'Иногда', 'Часто', 'Всегда'];

const selfTests = [
  SelfTest(
    id: 'mpt',
    title: 'Долгий звук',
    what: 'Сколько секунд вы тянете «а» на одном выдохе.',
    steps: [
      'Сядьте прямо, спокойно вдохните.',
      'Нажмите «Старт» и тяните «а» ровно, без напряжения, обычной громкостью.',
      'Нажмите «Стоп», когда звук закончится. Не тяните до боли.',
    ],
    kind: TestKind.stopwatch,
    unit: 'с',
  ),
  SelfTest(
    id: 'count',
    title: 'Счёт на выдохе',
    what: 'До скольких вы досчитываете вслух на одном выдохе.',
    steps: [
      'Вдохните спокойно, без «набора» воздуха.',
      'Считайте вслух в обычном темпе: один, два, три…',
      'Остановитесь, когда воздух кончится, и введите число.',
    ],
    kind: TestKind.count,
    unit: '',
    prompt: 'До какого числа досчитали?',
  ),
  SelfTest(
    id: 'ddk',
    title: 'Па-та-ка',
    what: 'Сколько раз за 10 секунд вы чётко скажете «па-та-ка».',
    steps: [
      'Нажмите «Старт» и повторяйте «па-та-ка» быстро, но чётко.',
      'Загибайте пальцы на каждый десяток или считайте про себя.',
      'После сигнала введите число повторов.',
    ],
    kind: TestKind.timedCount,
    unit: 'раз',
    seconds: 10,
    prompt: 'Сколько раз сказали «па-та-ка»?',
  ),
  SelfTest(
    id: 'reading',
    title: 'Темп чтения',
    what: 'Сколько слов в минуту вы читаете вслух.',
    steps: [
      'Нажмите «Старт» и прочитайте текст вслух, как читали бы слушателям.',
      'Нажмите «Стоп» на последнем слове.',
    ],
    kind: TestKind.reading,
    unit: 'слов/мин',
  ),
  SelfTest(
    id: 'self',
    title: 'Самооценка голоса',
    what: 'Пять вопросов о том, как голос служит вам в жизни. Меньше — лучше.',
    steps: ['Отметьте, как часто это бывает за последнюю неделю.'],
    kind: TestKind.quiz,
    unit: 'из 20',
    higherIsBetter: false,
  ),
];

String fmtValue(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// «Тесты» tab: list of self-tests with first/last result and a sparkline.
class TestsView extends StatefulWidget {
  const TestsView({super.key, required this.store, required this.clock});

  final TestStore store;
  final DateTime Function() clock;

  @override
  State<TestsView> createState() => _TestsViewState();
}

class _TestsViewState extends State<TestsView> {
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Проходите тесты раз в 1–2 недели и сравнивайте себя с собой. '
          'Это не диагностика.',
        ),
        const SizedBox(height: 8),
        for (final t in selfTests) _card(context, t),
      ],
    );
  }

  Widget _card(BuildContext context, SelfTest t) {
    final res = widget.store.of(t.id);
    String sub;
    if (res.isEmpty) {
      sub = 'Ещё не проходили';
    } else {
      final last = res.last.value;
      sub = 'Последний: ${fmtValue(last)} ${t.unit}'.trim();
      if (res.length > 1) {
        final d = last - res.first.value;
        final better = t.higherIsBetter ? d > 0 : d < 0;
        sub +=
            '\nС первого раза: ${d >= 0 ? '+' : ''}${fmtValue(d)}'
            '${d == 0
                ? ''
                : better
                ? ' (лучше)'
                : ' (хуже)'}';
      }
    }
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.assignment_outlined),
            title: Text(t.title),
            subtitle: Text('${t.what}\n$sub'),
            isThreeLine: true,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => TestRunScreen(
                    test: t,
                    store: widget.store,
                    clock: widget.clock,
                  ),
                ),
              );
              if (mounted) setState(() {});
            },
          ),
          if (res.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Semantics(
                label: 'График результатов: ${res.length} замеров',
                child: SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _Spark([
                      for (final r in res) r.value,
                    ], Theme.of(context).colorScheme.primary),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Spark extends CustomPainter {
  _Spark(this.v, this.color);
  final List<double> v;
  final Color color;

  @override
  void paint(Canvas c, Size s) {
    final lo = v.reduce((a, b) => a < b ? a : b);
    final hi = v.reduce((a, b) => a > b ? a : b);
    final span = hi - lo == 0 ? 1 : hi - lo;
    final p = Path();
    for (var i = 0; i < v.length; i++) {
      final x = s.width * i / (v.length - 1);
      final y = s.height - 4 - (s.height - 8) * (v[i] - lo) / span;
      i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
      c.drawCircle(Offset(x, y), 3, Paint()..color = color);
    }
    c.drawPath(
      p,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_Spark old) => old.v != v || old.color != color;
}

/// Compact self-test summary for the «Прогресс» tab; hidden when empty.
class TestsProgressCard extends StatelessWidget {
  const TestsProgressCard({super.key, required this.store});

  final TestStore store;

  @override
  Widget build(BuildContext context) {
    final done = [
      for (final t in selfTests)
        if (store.of(t.id).isNotEmpty) t,
    ];
    if (done.isEmpty) return const SizedBox.shrink();
    final color = Theme.of(context).colorScheme.primary;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Тесты', style: Theme.of(context).textTheme.titleMedium),
            for (final t in done) ...[
              const SizedBox(height: 8),
              Text(
                '${t.title}: ${fmtValue(store.of(t.id).last.value)} ${t.unit}'
                    .trim(),
              ),
              if (store.of(t.id).length > 1)
                Semantics(
                  label: 'График: ${store.of(t.id).length} замеров',
                  child: SizedBox(
                    height: 32,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _Spark([
                        for (final r in store.of(t.id)) r.value,
                      ], color),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class TestRunScreen extends StatefulWidget {
  const TestRunScreen({
    super.key,
    required this.test,
    required this.store,
    required this.clock,
  });

  final SelfTest test;
  final TestStore store;
  final DateTime Function() clock;

  @override
  State<TestRunScreen> createState() => _TestRunScreenState();
}

class _TestRunScreenState extends State<TestRunScreen> {
  final _sw = Stopwatch();
  Timer? _tick;
  bool _running = false;
  bool _measured = false;
  double? _value;
  final _answers = List<int?>.filled(selfQuiz.length, null);
  final _count = TextEditingController();

  SelfTest get t => widget.test;

  int? get _parsed {
    final n = int.tryParse(_count.text.trim());
    return n != null && n >= 0 && n < 1000 ? n : null;
  }

  @override
  void dispose() {
    _tick?.cancel();
    _count.dispose();
    super.dispose();
  }

  void _start() {
    _sw
      ..reset()
      ..start();
    _tick = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (t.kind == TestKind.timedCount &&
          _sw.elapsedMilliseconds >= t.seconds * 1000) {
        _stop();
      } else {
        setState(() {});
      }
    });
    setState(() => _running = true);
  }

  void _stop() {
    _sw.stop();
    _tick?.cancel();
    final sec = _sw.elapsedMilliseconds / 1000;
    setState(() {
      _running = false;
      _measured = true;
      if (t.kind == TestKind.stopwatch) {
        _value = (sec * 10).round() / 10;
      } else if (t.kind == TestKind.reading && sec > 0) {
        _value = (readingWords * 60 / sec).roundToDouble();
      }
    });
  }

  Future<void> _save(double v) async {
    await widget.store.add(TestResult(t.id, widget.clock(), v));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Сохранено: ${fmtValue(v)} ${t.unit}'.trim())),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final sec = _sw.elapsedMilliseconds / 1000;
    final needsInput =
        t.kind == TestKind.count ||
        (t.kind == TestKind.timedCount && _measured);
    final quizDone = _answers.every((a) => a != null);
    return Scaffold(
      appBar: AppBar(title: Text(t.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(t.what, style: tt.titleMedium),
          const SizedBox(height: 8),
          for (final (i, s) in t.steps.indexed) Text('${i + 1}. $s'),
          const SizedBox(height: 16),
          if (t.kind == TestKind.reading)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(readingText, style: tt.bodyLarge),
              ),
            ),
          if (t.kind == TestKind.stopwatch ||
              t.kind == TestKind.reading ||
              t.kind == TestKind.timedCount) ...[
            Center(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  t.kind == TestKind.timedCount
                      ? '${(t.seconds - sec).clamp(0, t.seconds).ceil()} с'
                      : '${sec.toStringAsFixed(1)} с',
                  style: tt.displayMedium,
                ),
              ),
            ),
            const SizedBox(height: 8),
            if (!_running && !needsInput)
              FilledButton.icon(
                onPressed: _start,
                icon: const Icon(Icons.play_arrow),
                label: Text(_measured ? 'Заново' : 'Старт'),
              ),
            if (_running && t.kind != TestKind.timedCount)
              FilledButton.icon(
                onPressed: _stop,
                icon: const Icon(Icons.stop),
                label: const Text('Стоп'),
              ),
          ],
          if (needsInput) ...[
            TextField(
              controller: _count,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: t.prompt),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _parsed == null
                  ? null
                  : () => _save(_parsed!.toDouble()),
              child: const Text('Сохранить'),
            ),
          ],
          if (t.kind == TestKind.quiz) ...[
            for (final (i, q) in selfQuiz.indexed) ...[
              const SizedBox(height: 12),
              Text(q, style: tt.titleSmall),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final (k, o) in quizOptions.indexed)
                    ChoiceChip(
                      label: Text(o),
                      selected: _answers[i] == k,
                      onSelected: (_) => setState(() => _answers[i] = k),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: quizDone
                  ? () => _save(
                      _answers.fold<int>(0, (a, b) => a + b!).toDouble(),
                    )
                  : null,
              child: const Text('Сохранить'),
            ),
          ],
          if (_value != null && !_running) ...[
            const SizedBox(height: 16),
            Text(
              'Результат: ${fmtValue(_value!)} ${t.unit}',
              style: tt.headlineSmall,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: () => _save(_value!),
              child: const Text('Сохранить'),
            ),
          ],
        ],
      ),
    );
  }
}
