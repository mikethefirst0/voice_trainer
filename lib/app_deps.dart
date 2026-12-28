import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'content/course_repository.dart';
import 'content/models.dart';
import 'session/favorites_store.dart';
import 'session/history_store.dart';
import 'session/profile_store.dart';
import 'session/reminders.dart';
import 'session/test_store.dart';
import 'voice/voice_io.dart';

class AppDeps {
  AppDeps(
    this.course,
    this.history, {
    this.voice,
    this.recordings,
    ProfileStore? profile,
    this.base,
    this.reminders,
    TestStore? tests,
    FavoritesStore? favorites,
  }) : profile = profile ?? ProfileStore(null),
       tests = tests ?? TestStore(null),
       favorites = favorites ?? FavoritesStore(null);

  final Course course;
  final HistoryStore history;

  /// Null disables recording (tests without a device).
  final VoiceIO? voice;
  final RecordingStore? recordings;
  final ProfileStore profile;

  /// App data directory; null in in-memory tests.
  final Directory? base;
  final Reminders? reminders;
  final TestStore tests;
  final FavoritesStore favorites;

  static Future<AppDeps> load() async {
    final course = await loadCourse();
    final dir = await getApplicationSupportDirectory();
    final history = HistoryStore(Directory(dir.path));
    await history.load();
    final profile = ProfileStore(Directory(dir.path));
    await profile.load();
    final tests = TestStore(Directory(dir.path));
    await tests.load();
    final favorites = FavoritesStore(Directory(dir.path));
    await favorites.load();
    final recordings = RecordingStore(
      Directory('${dir.path}${Platform.pathSeparator}recordings'),
    );
    return AppDeps(
      course,
      history,
      voice: DeviceVoiceIO(),
      recordings: recordings,
      profile: profile,
      base: Directory(dir.path),
      reminders: DeviceReminders(),
      tests: tests,
      favorites: favorites,
    );
  }
}
