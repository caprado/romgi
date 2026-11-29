import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:romgi/services/storage_service.dart';

void main() {
  late Directory root;
  final storage = StorageService();

  setUp(() => root = Directory.systemTemp.createTempSync('romgi_storage'));
  tearDown(() => root.deleteSync(recursive: true));

  test('fileExists accepts files and extracted folders', () async {
    final file = File('${root.path}/game.chd')..createSync();
    final folder = Directory('${root.path}/Game')..createSync();

    expect(await storage.fileExists(file.path), isTrue);
    expect(await storage.fileExists(folder.path), isTrue);
    expect(await storage.fileExists('${root.path}/missing'), isFalse);
  });

  test('deleteFile removes an extracted folder', () async {
    final folder = Directory('${root.path}/Game')..createSync();
    File('${folder.path}/game.cue').createSync();
    File('${folder.path}/game.bin').createSync();

    expect(await storage.deleteFile(folder.path), isTrue);
    expect(folder.existsSync(), isFalse);
  });
}
