import 'dart:convert';
import 'dart:io';

import '../content/models.dart';

enum SessionStatus { done, stoppedPain, abandoned }

class SessionRecord {
  const SessionRecord({
    required this.date,
    required this.lessonId,
    required this.variant,
    required this.status,
    required this.soreThroat,
    required this.hoarse,
  });

  factory SessionRecord.fromJson(Map<String, dynamic> j) => SessionRecord(
    date: DateTime.parse(j['date'] as String),
    lessonId: j['lessonId'] as int,
    variant: Variant.values.byName(j['variant'] as String),
    status: SessionStatus.values.byName(j['status'] as String),
    soreThroat: j['soreThroat'] as bool,
    hoarse: j['hoarse'] as bool,
  );

  final DateTime date;
  final int lessonId;
  final Variant variant;
  final SessionStatus status;
  final bool soreThroat;
  final bool hoarse;

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'lessonId': lessonId,
    'variant': variant.name,
    'status': status.name,
    'soreThroat': soreThroat,
    'hoarse': hoarse,
  };
}

/// Local JSON storage. Decision: JSON file instead of drift for MVP
/// (no codegen, data volume is tiny). Writes go to a temp file then rename.
class HistoryStore {
  /// [dir] null keeps data in memory only (tests).
  HistoryStore(this.dir);

  static const schemaVersion = 1;
  final Directory? dir;
  final List<SessionRecord> _records = [];

  File? get _file => dir == null
      ? null
      : File('${dir!.path}${Platform.pathSeparator}history.json');

  List<SessionRecord> get records => List.unmodifiable(_records);

  Future<void> load() async {
    _records.clear();
    final file = _file;
    if (file == null || !await file.exists()) return;
    try {
      final j = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      _records.addAll(
        (j['sessions'] as List).map(
          (e) => SessionRecord.fromJson(e as Map<String, dynamic>),
        ),
      );
    } catch (_) {
      // Corrupt or from a newer version (bad JSON, wrong types, unknown
      // enum names): set aside for diagnostics, start empty instead of crashing.
      _records.clear();
      await file.rename('${file.path}.corrupt');
    }
  }

  Future<void> add(SessionRecord r) async {
    _records.add(r);
    await _save();
  }

  Future<void> clear() async {
    _records.clear();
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
        'schemaVersion': schemaVersion,
        'sessions': _records.map((r) => r.toJson()).toList(),
      }),
    );
    await tmp.rename(file.path);
  }

  /// Position in [lessonIds] one past the furthest completed lesson,
  /// clamped to the last lesson (course repeats its final lesson).
  int nextIndexIn(List<int> lessonIds) {
    var furthest = -1;
    for (final r in _records) {
      if (r.status != SessionStatus.done) continue;
      final i = lessonIds.indexOf(r.lessonId);
      if (i > furthest) furthest = i;
    }
    final next = furthest + 1;
    return next >= lessonIds.length ? lessonIds.length - 1 : next;
  }

  /// Lessons finished at least once (any variant, status done).
  Set<int> get doneLessons => {
    for (final r in _records)
      if (r.status == SessionStatus.done) r.lessonId,
  };

  /// True if a session (not abandoned) happened on [day]'s calendar date.
  bool practicedOn(DateTime day) => _records.any(
    (r) =>
        r.status != SessionStatus.abandoned &&
        r.date.year == day.year &&
        r.date.month == day.month &&
        r.date.day == day.day,
  );

  /// Completed or partially done sessions in the ISO week containing [now].
  int sessionsThisWeek(DateTime now) {
    final start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    return _records
        .where(
          (r) => r.status != SessionStatus.abandoned && !r.date.isBefore(start),
        )
        .map((r) => DateTime(r.date.year, r.date.month, r.date.day))
        .toSet()
        .length;
  }

  /// Days in a row with practice, ending today (or yesterday if today has
  /// no session yet, so the streak is not "lost" before the day is over).
  int streak(DateTime now) {
    var d = DateTime(now.year, now.month, now.day);
    if (!practicedOn(d)) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (practicedOn(d)) {
      n++;
      d = DateTime(d.year, d.month, d.day - 1);
    }
    return n;
  }

  /// Distinct practice days among the last [days] days including today.
  int activeDays(DateTime now, int days) => [
    for (var i = 0; i < days; i++) DateTime(now.year, now.month, now.day - i),
  ].where(practicedOn).length;

  /// Sessions that were not abandoned.
  int get doneCount =>
      _records.where((r) => r.status != SessionStatus.abandoned).length;

  /// FR-2.2: hoarseness reported on 21+ of the last 28 days.
  bool persistentHoarseness(DateTime now) {
    final from = now.subtract(const Duration(days: 28));
    final days = _records
        .where((r) => r.hoarse && r.date.isAfter(from))
        .map((r) => DateTime(r.date.year, r.date.month, r.date.day))
        .toSet();
    return days.length >= 21;
  }
}
