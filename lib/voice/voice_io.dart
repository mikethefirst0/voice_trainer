import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:record/record.dart';

/// Maximum length of one recording (FR-4.2).
const maxRecording = Duration(seconds: 120);

abstract class VoiceIO {
  Future<bool> hasPermission({required bool request});
  Future<void> startRecording(String path);

  /// Returns the saved file path or null if nothing was recorded.
  Future<String?> stopRecording();

  /// Normalized input level 0..1 while recording.
  Stream<double> levels();
  Future<void> play(String path);
  Future<void> stopPlayback();
  Future<void> dispose();
}

class DeviceVoiceIO implements VoiceIO {
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();

  @override
  Future<bool> hasPermission({required bool request}) =>
      _recorder.hasPermission(request: request);

  @override
  Future<void> startRecording(String path) async {
    await File(path).parent.create(recursive: true);
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        sampleRate: 44100,
        numChannels: 1,
      ),
      path: path,
    );
  }

  @override
  Future<String?> stopRecording() => _recorder.stop();

  @override
  Stream<double> levels() => _recorder
      .onAmplitudeChanged(const Duration(milliseconds: 150))
      // dBFS roughly -60..0 mapped to 0..1.
      .map((a) => ((a.current + 60) / 60).clamp(0.0, 1.0));

  @override
  Future<void> play(String path) async {
    await _player.setFilePath(path);
    unawaited(_player.play());
  }

  @override
  Future<void> stopPlayback() => _player.stop();

  @override
  Future<void> dispose() async {
    await _recorder.dispose();
    await _player.dispose();
  }
}

/// Recordings live in app support dir (excluded from OS backup, FR-8.4).
class RecordingStore {
  RecordingStore(this.dir);

  final Directory dir;

  /// [prefix] 'rec' = course reading (used for before/after), 'imp' = improv.
  String newPath(DateTime now, {String prefix = 'rec'}) {
    final stamp = now.toIso8601String().replaceAll(RegExp(r'[:.]'), '-');
    return '${dir.path}${Platform.pathSeparator}${prefix}_$stamp.m4a';
  }

  Future<List<File>> list() async {
    if (!await dir.exists()) return [];
    final files = await dir
        .list()
        .where((e) => e is File && e.path.endsWith('.m4a'))
        .cast<File>()
        .toList();
    // Newest first by the timestamp after the prefix, not by full name.
    String stamp(File f) => f.uri.pathSegments.last.substring(4);
    files.sort((a, b) => stamp(b).compareTo(stamp(a)));
    return files;
  }

  Future<void> delete(File f) async {
    if (await f.exists()) await f.delete();
  }

  Future<void> deleteAll() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  }
}
