import 'models.dart';

/// One group line from the report, e.g. "Звуки П, Б, М — 1".
class ReportGroup {
  const ReportGroup(this.name, this.count, this.mapped);

  final String name;

  /// Syllables with mismatches in this group.
  final int count;

  /// Matching "my sounds" group, null for vowels, resonance etc.
  final SoundGroup? mapped;
}

class YandexReport {
  const YandexReport({this.date, this.percent, required this.groups});

  final DateTime? date;
  final int? percent;
  final List<ReportGroup> groups;

  Set<SoundGroup> get difficult => {
    for (final g in groups)
      if (g.mapped != null && g.count > 0) g.mapped!,
  };
}

class ReportParseException implements Exception {
  const ReportParseException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Maps a report group name to our sound group by keywords. Report names
/// seen in a real file (16.12.2026): "Звуки П, Б, М", "Свистящие и звуки
/// Т, Д, Н", "Звуки Р и Л", "Гласные О, У", "Баланс резонирования".
SoundGroup? mapReportGroup(String name) {
  final n = name.toLowerCase().replaceAll('ё', 'е');
  bool has(String s) => n.contains(s);
  // Dart's \b is ASCII-only, so match single Cyrillic letters explicitly.
  bool letter(String l) => RegExp('(?<![а-я])[$l](?![а-я])').hasMatch(n);
  // Word-start check: 'согласных' must not count as vowels.
  if (RegExp('(?<![а-я])гласн').hasMatch(n) ||
      has('резонир') ||
      has('добавлен') ||
      has('пропуск')) {
    return null;
  }
  if (has('сочетан') || has('стечен')) return SoundGroup.clusters;
  if (has('шипящ') || letter('шжщч')) {
    return SoundGroup.hushing;
  }
  if (has('свистящ') || letter('тдсзцн')) {
    return SoundGroup.dental;
  }
  if (letter('рл')) return SoundGroup.alveolar;
  if (letter('пбм')) return SoundGroup.bilabial;
  if (letter('фв')) return SoundGroup.labiodental;
  if (letter('кгх')) return SoundGroup.velar;
  if (letter('й')) return SoundGroup.palatal;
  return null;
}

/// Parses text extracted from the Yandex speech test PDF report.
YandexReport parseYandexReport(String raw) {
  final text = raw.replaceAll(RegExp(r'\s+'), ' ');
  if (!text.contains('Результаты проверки речи') &&
      !text.contains('logotech.social-project.ru')) {
    throw const ReportParseException('Это не отчёт теста речи Яндекса');
  }

  DateTime? date;
  final d = RegExp(r'Сформирован (\d{2})\.(\d{2})\.(\d{4})').firstMatch(text);
  if (d != null) {
    date = DateTime(int.parse(d[3]!), int.parse(d[2]!), int.parse(d[1]!));
  }

  int? percent;
  final p =
      RegExp(r'(\d{1,3}) из 100 слогов').firstMatch(text) ??
      RegExp(r'(\d{1,3}) ?%').firstMatch(text);
  if (p != null) percent = int.parse(p[1]!);

  final groups = <ReportGroup>[];
  // Full list lives on the details page: "Все группы: A — 2; B — 1."
  final all = RegExp(r'Все группы: (.+?)\.(?: |$)').firstMatch(text);
  if (all != null) {
    for (final part in all[1]!.split(';')) {
      final m = RegExp(r'^\s*(.+?)\s*[—–-]\s*(\d+)\s*$').firstMatch(part);
      if (m == null) continue;
      final name = m[1]!.trim();
      groups.add(ReportGroup(name, int.parse(m[2]!), mapReportGroup(name)));
    }
  } else if (!text.contains('Расхождения: 0')) {
    throw const ReportParseException(
      'Не нашёл в отчёте список групп. Отметьте группы вручную.',
    );
  }
  return YandexReport(date: date, percent: percent, groups: groups);
}
