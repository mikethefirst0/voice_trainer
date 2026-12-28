import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_trainer/content/models.dart';
import 'package:voice_trainer/session/backup.dart';
import 'package:voice_trainer/session/history_store.dart';
import 'package:voice_trainer/session/profile_store.dart';
import 'package:voice_trainer/ui/data_screen.dart';

Future<Directory> _seed() async {
  final base = await Directory.systemTemp.createTemp('zv');
  final h = HistoryStore(base);
  await h.add(
    SessionRecord(
      date: DateTime(2026, 12, 28),
      lessonId: 1,
      variant: Variant.full,
      status: SessionStatus.done,
      soreThroat: false,
      hoarse: false,
    ),
  );
  await ProfileStore(base).setMySounds({SoundGroup.alveolar});
  final rec = Directory('${base.path}/recordings')..createSync();
  File('${rec.path}/rec_2026-12-28T10-00-00-000.m4a')
      .writeAsBytesSync([1, 2, 3]);
  return base;
}

Uint8List _zip(Map<String, String> files) {
  final a = Archive();
  files.forEach((k, v) => a.addFile(ArchiveFile.bytes(k, utf8.encode(v))));
  return ZipEncoder().encodeBytes(a);
}

void main() {
  test('round trip with recordings restores everything', () async {
    final src = await _seed();
    final bytes = await Backup.create(
      src,
      includeRecordings: true,
      now: DateTime(2026),
    );
    final dst = await Directory.systemTemp.createTemp('zv');
    await Backup.restore(dst, bytes);
    final h = HistoryStore(dst);
    await h.load();
    final p = ProfileStore(dst);
    await p.load();
    expect(h.records.single.lessonId, 1);
    expect(p.mySounds, {SoundGroup.alveolar});
    expect(
      File('${dst.path}/recordings/rec_2026-12-28T10-00-00-000.m4a')
          .readAsBytesSync(),
      [1, 2, 3],
    );
  });

  test('backup without recordings has no m4a', () async {
    final src = await _seed();
    final bytes = await Backup.create(
      src,
      includeRecordings: false,
      now: DateTime(2026),
    );
    final names = ZipDecoder().decodeBytes(bytes).files.map((f) => f.name);
    expect(names.where((n) => n.endsWith('.m4a')), isEmpty);
    expect(
      names,
      containsAll(['manifest.json', 'history.json', 'profile.json']),
    );
  });

  group('restore rejects', () {
    late Directory dst;
    setUp(() async => dst = await Directory.systemTemp.createTemp('zv'));

    Future<void> expectReject(Uint8List bytes) async {
      await expectLater(
        Backup.restore(dst, bytes),
        throwsA(isA<BackupException>()),
      );
      expect(dst.listSync(), isEmpty, reason: 'nothing written on failure');
    }

    test('non-zip', () => expectReject(Uint8List.fromList([1, 2, 3])));
    test('foreign zip', () => expectReject(_zip({'a.txt': 'x'})));
    test(
      'newer version',
      () => expectReject(
        _zip({'manifest.json': '{"app":"zvuchi","version":99}'}),
      ),
    );
    test(
      'path traversal',
      () => expectReject(
        _zip({
          'manifest.json': '{"app":"zvuchi","version":1}',
          '../evil.json': '{}',
        }),
      ),
    );
    test(
      'corrupt json',
      () => expectReject(
        _zip({
          'manifest.json': '{"app":"zvuchi","version":1}',
          'history.json': '{oops',
        }),
      ),
    );
  });

  testWidgets('delete all needs two confirmations', (tester) async {
    final h = HistoryStore(null);
    await h.add(
      SessionRecord(
        date: DateTime(2026),
        lessonId: 1,
        variant: Variant.full,
        status: SessionStatus.done,
        soreThroat: false,
        hoarse: false,
      ),
    );
    final p = ProfileStore(null);
    await p.setMySounds({SoundGroup.velar});
    await tester.pumpWidget(
      MaterialApp(
        home: DataScreen(base: null, history: h, profile: p),
      ),
    );
    await tester.tap(find.text('Удалить всё'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Удалить'));
    await tester.pumpAndSettle();
    expect(
      h.records,
      isNotEmpty,
      reason: 'first confirmation alone is not enough',
    );
    await tester.tap(find.text('Да, удалить всё'));
    await tester.pumpAndSettle();
    expect(h.records, isEmpty);
    expect(p.mySounds, isEmpty);
  });
}
