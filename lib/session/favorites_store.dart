import 'dart:convert';
import 'dart:io';

/// Favourite exercise ids (favorites.json); dir == null keeps them in memory.
class FavoritesStore {
  FavoritesStore(this.dir);

  static const fileName = 'favorites.json';
  final Directory? dir;
  final Set<String> _ids = {};

  Set<String> get ids => Set.unmodifiable(_ids);
  bool contains(String id) => _ids.contains(id);

  File? get _file => dir == null
      ? null
      : File('${dir!.path}${Platform.pathSeparator}$fileName');

  Future<void> load() async {
    _ids.clear();
    final file = _file;
    if (file == null || !await file.exists()) return;
    try {
      final j = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      _ids.addAll((j['ids'] as List).cast<String>());
    } catch (_) {
      _ids.clear();
      await file.rename('${file.path}.corrupt');
    }
  }

  Future<void> toggle(String id) async {
    if (!_ids.remove(id)) _ids.add(id);
    await _save();
  }

  Future<void> clear() async {
    _ids.clear();
    final file = _file;
    if (file != null && await file.exists()) await file.delete();
  }

  Future<void> _save() async {
    final file = _file;
    if (file == null) return;
    await dir!.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      jsonEncode({'schemaVersion': 1, 'ids': _ids.toList()..sort()}),
    );
    await tmp.rename(file.path);
  }
}
