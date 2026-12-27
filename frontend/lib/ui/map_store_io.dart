import 'dart:io';
import 'dart:typed_data';

/// Keeps pieces of the map on the phone, so places seen before show at once
/// and without internet.
abstract final class MapStore {
  static File _file(String name) => File('${Directory.systemTemp.path}/ridify_map/$name');

  /// The saved piece, and since when it is there.
  static Future<(Uint8List, DateTime)?> read(String name) async {
    try {
      final file = _file(name), at = await file.stat();
      if (at.type != FileSystemEntityType.file) return null;
      return (await file.readAsBytes(), at.modified);
    } catch (_) {
      return null; // cleaned up by the phone
    }
  }

  static Future<void> write(String name, Uint8List bytes) async {
    try {
      final file = _file(name);
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes);
    } catch (_) {
      // Full or not allowed: the map still works, it just loads again
    }
  }

  static Uint8List unzip(Uint8List bytes) => Uint8List.fromList(gzip.decode(bytes));
}
