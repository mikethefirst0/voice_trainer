import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voice_trainer/ui/record_panel.dart';
import 'package:voice_trainer/ui/recordings_screen.dart';
import 'package:voice_trainer/voice/voice_io.dart';

class FakeVoice implements VoiceIO {
  FakeVoice({this.granted = false, this.grantOnRequest = true});

  bool granted;
  bool grantOnRequest;
  bool failStart = false;
  int requests = 0;
  String? recordingPath;
  final played = <String>[];
  final _levels = StreamController<double>.broadcast();

  @override
  Future<bool> hasPermission({required bool request}) async {
    if (request) {
      requests++;
      granted = grantOnRequest;
    }
    return granted;
  }

  @override
  Future<void> startRecording(String path) async {
    if (failStart) throw Exception('busy');
    recordingPath = path;
  }

  @override
  Future<String?> stopRecording() async {
    final p = recordingPath;
    recordingPath = null;
    return p;
  }

  @override
  Stream<double> levels() => _levels.stream;

  @override
  Future<void> play(String path) async => played.add(path);

  @override
  Future<void> stopPlayback() async {}

  @override
  Future<void> dispose() async => _levels.close();
}

Widget _host(FakeVoice v) => MaterialApp(
  home: Scaffold(
    body: RecordPanel(voice: v, pathFor: (_) => 'x.m4a'),
  ),
);

void main() {
  testWidgets('explains before asking, then records and plays', (tester) async {
    final v = FakeVoice();
    await tester.pumpWidget(_host(v));
    await tester.tap(find.text('Записать (до 2 минут)'));
    await tester.pumpAndSettle();
    expect(find.text('Нужен микрофон'), findsOneWidget);
    expect(v.requests, 0, reason: 'system dialog only after explanation');
    await tester.tap(find.text('Разрешить'));
    await tester.pumpAndSettle();
    expect(v.recordingPath, 'x.m4a');
    await tester.tap(find.text('Остановить запись'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Послушать'));
    expect(v.played, ['x.m4a']);
  });

  testWidgets('denied permission shows fallback text', (tester) async {
    final v = FakeVoice(grantOnRequest: false);
    await tester.pumpWidget(_host(v));
    await tester.tap(find.text('Записать (до 2 минут)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Разрешить'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Без микрофона'), findsOneWidget);
    expect(v.recordingPath, isNull);
  });

  testWidgets('recording stops at 120 s limit', (tester) async {
    final v = FakeVoice(granted: true);
    await tester.pumpWidget(_host(v));
    await tester.tap(find.text('Записать (до 2 минут)'));
    await tester.pumpAndSettle();
    expect(v.recordingPath, isNotNull);
    await tester.pump(maxRecording + const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(v.recordingPath, isNull);
    expect(find.text('Послушать'), findsOneWidget);
  });

  testWidgets('start failure shows message, panel stays usable', (
    tester,
  ) async {
    final v = FakeVoice(granted: true)..failStart = true;
    await tester.pumpWidget(_host(v));
    await tester.tap(find.text('Записать (до 2 минут)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Микрофон может быть занят'), findsOneWidget);
    expect(find.text('Записать (до 2 минут)'), findsOneWidget);
  });

  testWidgets('second take keeps first: both playable', (tester) async {
    final v = FakeVoice(granted: true);
    var n = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [RecordPanel(voice: v, pathFor: (_) => 'take${++n}.m4a')],
          ),
        ),
      ),
    );
    await tester.tap(find.text('Записать (до 2 минут)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Остановить запись'));
    await tester.pumpAndSettle();
    expect(
      find.text('Дубль 1'),
      findsNothing,
      reason: 'single take: plain listen',
    );
    await tester.tap(find.text('Ещё раз'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Остановить запись'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Дубль 1'));
    await tester.tap(find.text('Дубль 2'));
    expect(v.played, ['take1.m4a', 'take2.m4a']);
  });

  test('RecordingStore lists newest first, deletes, wipes', () async {
    final dir = Directory(
      '${(await Directory.systemTemp.createTemp('zv')).path}/recordings',
    );
    final s = RecordingStore(dir);
    await dir.create();
    final a = File(s.newPath(DateTime(2026, 12, 1)))..writeAsStringSync('a');
    final b = File(s.newPath(DateTime(2026, 12, 2)))..writeAsStringSync('b');
    File('${dir.path}/note.txt').writeAsStringSync('ignored');
    expect((await s.list()).map((f) => f.path), [b.path, a.path]);
    await s.delete(b);
    expect((await s.list()).single.path, a.path);
    await s.deleteAll();
    expect(await s.list(), isEmpty);
  });

  test('summary: Russian plural and size', () async {
    final dir = await Directory.systemTemp.createTemp('zv');
    File mk(int i, int size) =>
        File('${dir.path}/rec_$i.m4a')..writeAsBytesSync(List.filled(size, 0));
    expect(recordingsSummary([]), '0 записей · 0,0 МБ');
    expect(recordingsSummary([mk(1, 1024 * 1024)]), '1 запись · 1,0 МБ');
    expect(
      recordingsSummary([mk(1, 10), mk(2, 10), mk(3, 10)]),
      startsWith('3 записи'),
    );
    expect(
      recordingsSummary([for (var i = 0; i < 11; i++) mk(i, 1)]),
      startsWith('11 записей'),
    );
    expect(
      recordingsSummary([for (var i = 0; i < 22; i++) mk(i, 1)]),
      startsWith('22 записи'),
    );
    await dir.delete(recursive: true);
  });
}
