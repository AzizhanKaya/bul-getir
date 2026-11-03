import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// İlan fotoğraflarını uygulamanın belge klasöründe saklar.
///
/// SQLite'a mutlak yol değil, `photos/<dosya>.jpg` gibi göreli yol yazılır:
/// iOS'ta uygulama klasörünün yolu her kurulumda değişebildiği için.
class LocalPhotoStore {
  LocalPhotoStore._(this._root);

  final String _root;

  static Future<LocalPhotoStore> create({String? rootOverride}) async {
    final root = rootOverride ?? (await getApplicationDocumentsDirectory()).path;
    await Directory(p.join(root, 'photos')).create(recursive: true);
    await Directory(p.join(root, 'photo_cache')).create(recursive: true);
    return LocalPhotoStore._(root);
  }

  /// [sourcePath] dosyasını kalıcı klasöre kopyalar, göreli yolu döndürür.
  Future<String> save(String sourcePath, String itemId) async {
    final ext = p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath).toLowerCase();
    final rel = p.join('photos', '${itemId}_${DateTime.now().millisecondsSinceEpoch}$ext');
    await File(sourcePath).copy(p.join(_root, rel));
    return rel;
  }

  /// Göreli (veya eski kayıtlarda mutlak) yolu dosyaya çevirir.
  File resolve(String path) => p.isAbsolute(path) ? File(path) : File(p.join(_root, path));

  bool exists(String? path) => path != null && path.isNotEmpty && resolve(path).existsSync();

  Future<void> delete(String? path) async {
    if (path == null || path.isEmpty) return;
    final f = resolve(path);
    if (await f.exists()) await f.delete();
  }

  /// Uzak fotoğrafların (Firestore satır içi) önbellek dosyası.
  File cacheFileFor(String key) =>
      File(p.join(_root, 'photo_cache', '${key.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_')}.jpg'));
}
