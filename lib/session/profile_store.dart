import 'dart:convert';
import 'dart:io';

import '../content/models.dart';

class YandexResult {
  const YandexResult(this.date, this.difficult);

  final DateTime date;
  final Set<SoundGroup> difficult;
}

/// User profile: chosen sound groups and last manual Yandex test entry.
/// Same storage approach as HistoryStore; dir == null keeps it in memory.
class ProfileStore {
  ProfileStore(this.dir);

  final Directory? dir;
  Set<SoundGroup> _mine = {};
  YandexResult? _yandex;
  int? _reminderMinutes;
  bool _onboardingDone = false;
  String? _trackId;

  /// Last selected course on the home screen.
  String? get trackId => _trackId;

  bool get onboardingDone => _onboardingDone;

  /// Minutes since midnight of the daily reminder; null when off.
  int? get reminderMinutes => _reminderMinutes;

  Set<SoundGroup> get mySounds => Set.unmodifiable(_mine);
  YandexResult? get yandex => _yandex;

  /// The report itself suggests a re-test 2-3 weeks after starting practice.
  static const retestAfterDays = 21;

  bool retestDue(DateTime now) {
    final y = _yandex;
    return y != null && now.difference(y.date).inDays >= retestAfterDays;
  }

  File? get _file => dir == null
      ? null
      : File('${dir!.path}${Platform.pathSeparator}profile.json');

  static Set<SoundGroup> _groups(Object? raw) => {
    for (final n in (raw as List? ?? const []))
      SoundGroup.values.byName(n as String),
  };

  Future<void> load() async {
    final file = _file;
    if (file == null || !await file.exists()) return;
    try {
      final j = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      _mine = _groups(j['mySounds']);
      _reminderMinutes = j['reminderMinutes'] as int?;
      _onboardingDone = j['onboardingDone'] as bool? ?? false;
      _trackId = j['trackId'] as String?;
      final y = j['yandex'] as Map<String, dynamic>?;
      if (y != null) {
        _yandex = YandexResult(
          DateTime.parse(y['date'] as String),
          _groups(y['difficult']),
        );
      }
    } catch (_) {
      // Corrupt, wrong types or unknown enum names from a newer version:
      // set aside and start with defaults instead of crashing.
      _mine = {};
      _yandex = null;
      _reminderMinutes = null;
      _onboardingDone = false;
      _trackId = null;
      await file.rename('${file.path}.corrupt');
    }
  }

  Future<void> setMySounds(Set<SoundGroup> groups) async {
    _mine = {...groups};
    await _save();
  }

  /// Saves the test result; when [addToMine] the difficult groups are merged
  /// into "my sounds" (FR-6.2, after user confirmation in UI).
  Future<void> saveYandex(YandexResult r, {required bool addToMine}) async {
    _yandex = r;
    if (addToMine) _mine = {..._mine, ...r.difficult};
    await _save();
  }

  Future<void> setTrack(String id) async {
    _trackId = id;
    await _save();
  }

  Future<void> setOnboardingDone() async {
    _onboardingDone = true;
    await _save();
  }

  Future<void> setReminder(int? minutes) async {
    _reminderMinutes = minutes;
    await _save();
  }

  Future<void> clear() async {
    _reminderMinutes = null;
    _mine = {};
    _yandex = null;
    final file = _file;
    if (file != null && await file.exists()) await file.delete();
  }

  Future<void> _save() async {
    final file = _file;
    if (file == null) return;
    await dir!.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    final y = _yandex;
    await tmp.writeAsString(
      jsonEncode({
        'schemaVersion': 1,
        'onboardingDone': _onboardingDone,
        if (_trackId != null) 'trackId': _trackId,
        'mySounds': [for (final g in _mine) g.name],
        if (_reminderMinutes != null) 'reminderMinutes': _reminderMinutes,
        if (y != null)
          'yandex': {
            'date': y.date.toIso8601String(),
            'difficult': [for (final g in y.difficult) g.name],
          },
      }),
    );
    await tmp.rename(file.path);
  }
}
