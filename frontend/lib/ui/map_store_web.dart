import 'dart:typed_data';

/// A browser keeps and unzips what it downloads by itself.
abstract final class MapStore {
  static Future<(Uint8List, DateTime)?> read(String name) async => null;
  static Future<void> write(String name, Uint8List bytes) async {}
  static Uint8List unzip(Uint8List bytes) => bytes;
}
