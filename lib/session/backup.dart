import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Zip backup of the app support directory (FR-8.2, FR-8.3).
///
/// Layout: manifest.json, history.json, profile.json, recordings/rec_*.m4a.
/// Recordings are included only on explicit request.
class Backup {
  static const app = 'zvuchi';
  static const version = 1;
  static const _dataFiles = [
    'history.json',
    'profile.json',
    'tests.json',
    'favorites.json',
  ];
  static final _recName = RegExp(r'^recordings/(rec|imp)_[0-9T\-]+\.m4a$');

  static Future<Uint8List> create(
    Directory base, {
    required bool includeRecordings,
    required DateTime now,
  }) async {
    final archive = Archive();
    archive.addFile(
      ArchiveFile.bytes(
        'manifest.json',
        utf8.encode(
          jsonEncode({
            'app': app,
            'version': version,
            'createdAt': now.toIso8601String(),
            'recordings': includeRecordings,
          }),
        ),
      ),
    );
    for (final name in _dataFiles) {
      final f = File('${base.path}${Platform.pathSeparator}$name');
      if (await f.exists()) {
        archive.addFile(ArchiveFile.bytes(name, await f.readAsBytes()));
      }
    }
    if (includeRecordings) {
      final dir = Directory('${base.path}${Platform.pathSeparator}recordings');
      if (await dir.exists()) {
        await for (final e in dir.list()) {
          if (e is! File) continue;
          final name = 'recordings/${e.uri.pathSegments.last}';
          if (_recName.hasMatch(name)) {
            archive.addFile(ArchiveFile.bytes(name, await e.readAsBytes()));
          }
        }
      }
    }
    return ZipEncoder().encodeBytes(archive);
  }

  /// Validates fully before touching disk, then replaces data files.
  /// Existing recordings are kept unless the backup contains recordings.
  static Future<void> restore(Directory base, Uint8List bytes) async {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const BackupException('Это не файл резервной копии');
    }
    final manifest = archive.findFile('manifest.json');
    if (manifest == null) {
      throw const BackupException('Это не резервная копия «Звучи»');
    }
    final Map<String, dynamic> m;
    try {
      m = jsonDecode(utf8.decode(manifest.content)) as Map<String, dynamic>;
    } catch (_) {
      throw const BackupException('Файл копии повреждён');
    }
    if (m['app'] != app) {
      throw const BackupException('Это не резервная копия «Звучи»');
    }
    final v = m['version'];
    if (v is! int || v > version) {
      throw const BackupException(
        'Копия сделана в более новой версии приложения',
      );
    }
    final files = <String, Uint8List>{};
    for (final f in archive.files) {
      if (!f.isFile || f.name == 'manifest.json') continue;
      final ok = _dataFiles.contains(f.name) || _recName.hasMatch(f.name);
      if (!ok) throw BackupException('Лишний файл в копии: ${f.name}');
      files[f.name] = f.content;
    }
    for (final name in _dataFiles) {
      final data = files[name];
      if (data == null) continue;
      try {
        jsonDecode(utf8.decode(data));
      } catch (_) {
        throw BackupException('Файл копии повреждён: $name');
      }
    }

    await base.create(recursive: true);
    for (final name in _dataFiles) {
      final target = File('${base.path}${Platform.pathSeparator}$name');
      final data = files[name];
      if (data == null) {
        if (await target.exists()) await target.delete();
        continue;
      }
      final tmp = File('${target.path}.tmp');
      await tmp.writeAsBytes(data);
      await tmp.rename(target.path);
    }
    final recs = files.keys.where(_recName.hasMatch).toList();
    if (recs.isNotEmpty) {
      final dir = Directory('${base.path}${Platform.pathSeparator}recordings');
      await dir.create(recursive: true);
      for (final name in recs) {
        final file = name.substring('recordings/'.length);
        await File('${dir.path}${Platform.pathSeparator}$file')
            .writeAsBytes(files[name]!);
      }
    }
  }
}
