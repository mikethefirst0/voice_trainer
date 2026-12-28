import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_trainer/content/models.dart';
import 'package:voice_trainer/content/yandex_report.dart';

void main() {
  final real = File('test/fixtures/yandex_report_pdfjs.txt').readAsStringSync();

  test('parses the real report (16.12.2026)', () {
    final r = parseYandexReport(real);
    expect(r.date, DateTime(2026, 12, 16));
    expect(r.percent, 93);
    expect(r.groups.map((g) => (g.name, g.count)), [
      ('Гласные О, У', 2),
      ('Гласные А, Э, Е, И, Ы, Я', 1),
      ('Звуки П, Б, М', 1),
      ('Свистящие и звуки Т, Д, Н', 1),
      ('Звуки Р и Л', 1),
      ('Баланс резонирования', 1),
      ('Добавления в расшифровке', 1),
    ]);
    expect(r.difficult, {
      SoundGroup.bilabial,
      SoundGroup.dental,
      SoundGroup.alveolar,
    });
  });

  test('works when text comes without line breaks (pdfium style)', () {
    final r = parseYandexReport(real.replaceAll(RegExp(r'\s+'), ' '));
    expect(r.groups, hasLength(7));
  });

  test('group mapping by keywords', () {
    expect(mapReportGroup('Шипящие Ш, Ж, Ч, Щ'), SoundGroup.hushing);
    expect(mapReportGroup('Звуки К, Г, Х'), SoundGroup.velar);
    expect(mapReportGroup('Звуки Ф, В'), SoundGroup.labiodental);
    expect(mapReportGroup('Звук Й'), SoundGroup.palatal);
    expect(mapReportGroup('Сочетания согласных'), SoundGroup.clusters);
    expect(mapReportGroup('Гласные О, У'), isNull);
    expect(mapReportGroup('Баланс резонирования'), isNull);
    expect(mapReportGroup('Что-то новое'), isNull);
  });

  test('rejects foreign PDFs', () {
    expect(
      () => parseYandexReport('Счёт на оплату №5'),
      throwsA(isA<ReportParseException>()),
    );
  });

  test('report without mismatches gives empty groups', () {
    final r = parseYandexReport(
      'Результаты проверки речи Сформирован 01.01.2027 100% Расхождения: 0',
    );
    expect(r.groups, isEmpty);
    expect(r.percent, 100);
  });
}
