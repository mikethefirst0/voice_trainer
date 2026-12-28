import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../content/models.dart';
import '../session/profile_store.dart';

final yandexTestUrl = Uri.parse('https://logotech.social-project.ru');

class MySoundsScreen extends StatefulWidget {
  const MySoundsScreen({super.key, required this.profile});

  final ProfileStore profile;

  @override
  State<MySoundsScreen> createState() => _MySoundsScreenState();
}

class _MySoundsScreenState extends State<MySoundsScreen> {
  late final Set<SoundGroup> _sel = {...widget.profile.mySounds};

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Мои звуки')),
    body: ListView(
      children: [
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Отметьте звуки, которые даются трудно. '
            'Скороговорки будут чаще на них.',
          ),
        ),
        for (final g in SoundGroup.values)
          CheckboxListTile(
            title: Text(g.label),
            value: _sel.contains(g),
            onChanged: (v) =>
                setState(() => v == true ? _sel.add(g) : _sel.remove(g)),
          ),
      ],
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton(
          onPressed: () async {
            await widget.profile.setMySounds(_sel);
            if (context.mounted) Navigator.pop(context);
          },
          child: const Text('Сохранить'),
        ),
      ),
    ),
  );
}

class YandexTestScreen extends StatefulWidget {
  const YandexTestScreen({
    super.key,
    required this.profile,
    this.clock = DateTime.now,
    this.openUrl,
  });

  final ProfileStore profile;
  final DateTime Function() clock;

  /// Injected in tests.
  final Future<bool> Function(Uri)? openUrl;

  @override
  State<YandexTestScreen> createState() => _YandexTestScreenState();
}

class _YandexTestScreenState extends State<YandexTestScreen> {
  late final Set<SoundGroup> _difficult = {
    ...?widget.profile.yandex?.difficult,
  };

  Future<void> _open() async {
    final open =
        widget.openUrl ??
        (u) => launchUrl(u, mode: LaunchMode.externalApplication);
    final ok = await open(yandexTestUrl);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть браузер')),
      );
    }
  }

  Future<void> _save() async {
    final newGroups = _difficult.difference(widget.profile.mySounds);
    var add = false;
    if (newGroups.isNotEmpty) {
      add =
          await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Добавить в «Мои звуки»?'),
              content: Text(newGroups.map((g) => g.label).join('\n')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Нет'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Добавить'),
                ),
              ],
            ),
          ) ??
          false;
    }
    await widget.profile.saveYandex(
      YandexResult(widget.clock(), {..._difficult}),
      addToMine: add,
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final last = widget.profile.yandex;
    return Scaffold(
      appBar: AppBar(title: const Text('Тест Яндекса')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Бесплатный тест речи от Яндекса открывается в браузере. '
              'Пройдите его, затем отметьте здесь группы, где отчёт показал сложности.',
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: OutlinedButton.icon(
              onPressed: _open,
              icon: const Icon(Icons.open_in_new),
              label: const Text('Открыть тест'),
            ),
          ),
          if (last != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Последний ввод: ${last.date.day}.${last.date.month}.${last.date.year}',
              ),
            ),
          for (final g in SoundGroup.values)
            SwitchListTile(
              title: Text(g.label),
              subtitle: Text(
                _difficult.contains(g) ? 'Есть сложности' : 'Норма',
              ),
              value: _difficult.contains(g),
              onChanged: (v) =>
                  setState(() => v ? _difficult.add(g) : _difficult.remove(g)),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _save,
            child: const Text('Сохранить результат'),
          ),
        ),
      ),
    );
  }
}

class DrillList extends StatelessWidget {
  const DrillList({super.key, required this.drills});

  final List<Drill> drills;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Скороговорки', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final d in drills)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(d.text, style: Theme.of(context).textTheme.bodyLarge),
            ),
        ],
      ),
    ),
  );
}
