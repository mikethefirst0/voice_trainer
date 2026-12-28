import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

const disclaimer =
    'Это тренажёр, а не медицинское изделие. Он не ставит диагнозы и не лечит.';

const doctorWarning =
    'К врачу, если хрипота держится дольше 3 недель, больно говорить или глотать, '
    'кровь при кашле или трудно дышать.';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key, required this.onDone});

  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text('Звучи', style: t.headlineMedium),
            const SizedBox(height: 8),
            Text(
              '10 минут в день для голоса и дикции. Одно упражнение на экране.',
              style: t.bodyLarge,
            ),
            const SizedBox(height: 24),
            const _Point(
              Icons.timer_outlined,
              'Есть короткий вариант на 3 минуты.',
            ),
            const _Point(
              Icons.front_hand_outlined,
              'Больно, першит или хрипит — нажмите «Больно — стоп».',
            ),
            const _Point(
              Icons.lock_outline,
              'Записи голоса хранятся только на телефоне и никуда не отправляются.',
            ),
            const _Point(
              Icons.tune,
              'Трудные звуки, тест Яндекса и напоминание — во вкладке «Ещё».',
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('$disclaimer\n\n$doctorWarning'),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: onDone, child: const Text('Начать')),
          ],
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon),
    title: Text(text),
  );
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const sources = [
    (
      'Обзор дыхательных упражнений при нарушениях голоса',
      'https://europepmc.org/article/MED/30819608',
    ),
    (
      'Упражнения для голосовой функции: обзор 21 статьи',
      'https://pubmed.ncbi.nlm.nih.gov/29108674/',
    ),
    (
      'Трубочка и носовые согласные у студентов',
      'https://pubmed.ncbi.nlm.nih.gov/28837727/',
    ),
    (
      'Преувеличенная артикуляция и разборчивость',
      'https://www.ncbi.nlm.nih.gov/pmc/articles/PMC5564316/',
    ),
    (
      'Смешанный порядок тренировки речи',
      'https://pubmed.ncbi.nlm.nih.gov/26595190/',
    ),
    (
      'Когда хрипота — повод к врачу (NIDCD)',
      'https://www.nidcd.nih.gov/health/hoarseness',
    ),
    ('Тест речи Яндекса', 'https://inclusion.yandex.ru/ai-trenager-rechi'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('О приложении')),
    body: ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text('$disclaimer\n\n$doctorWarning'),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Тексты упражнений написаны для приложения. Скороговорки народные. '
            'Без интернета приложение работает полностью; ссылки открываются в браузере.',
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text('Источники'),
        ),
        for (final (title, url) in sources)
          ListTile(
            title: Text(title),
            trailing: const Icon(Icons.open_in_new),
            onTap: () =>
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
          ),
      ],
    ),
  );
}
