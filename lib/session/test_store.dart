import 'dart:convert';
import 'dart:io';

/// One self-test measurement.
class TestResult {
  const TestResult(this.testId, this.date, this.value);

  final String testId;
  final DateTime date;
  final double value;

  Map<String, Object> toJson() => {
    'test': testId,
    'date': date.toIso8601String(),
    'value': value,
  };

  static TestResult fromJson(Map<String, dynamic> j) => TestResult(
    j['test'] as String,
    DateTime.parse(j['date'] as String),
    (j['value'] as num).toDouble(),
  );
}

/// Self-test results (tests.json); dir == null keeps them in memory.
class TestStore {
  TestStore(this.dir);

  static const fileName = 'tests.json';
  final Directory? dir;
  final List<TestResult> _all = [];

  List<TestResult> of(String testId) =>
      _all.where((r) => r.testId == testId).toList()
        ..sort((a, b) => a.date.compareTo(b.date));

  File? get _file => dir == null
      ? null
      : File('${dir!.path}${Platform.pathSeparator}$fileName');

  Future<void> load() async {
    final file = _file;
    if (file == null || !await file.exists()) return;
    try {
      final j = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      _all
        ..clear()
        ..addAll([
          for (final r in j['results'] as List)
            TestResult.fromJson(r as Map<String, dynamic>),
        ]);
    } catch (_) {
      _all.clear();
      await file.rename('${file.path}.corrupt');
    }
  }

  Future<void> add(TestResult r) async {
    _all.add(r);
    await _save();
  }

  Future<void> clear() async {
    _all.clear();
    final file = _file;
    if (file != null && await file.exists()) await file.delete();
  }

  Future<void> _save() async {
    final file = _file;
    if (file == null) return;
    await dir!.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      jsonEncode({
        'schemaVersion': 1,
        'results': [for (final r in _all) r.toJson()],
      }),
    );
    await tmp.rename(file.path);
  }
}
