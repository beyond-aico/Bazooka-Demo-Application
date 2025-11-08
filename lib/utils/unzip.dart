import 'dart:io';
import 'package:archive/archive_io.dart';

Future<void> unzipFile(String zipPath, String outDir) async {
  final bytes = await File(zipPath).readAsBytes();
  final archive = ZipDecoder().decodeBytes(bytes, verify: true);
  for (final f in archive) {
    final filename = '$outDir/${f.name}';
    if (f.isFile) {
      final data = f.content as List<int>;
      final outFile = File(filename);
      await outFile.create(recursive: true);
      await outFile.writeAsBytes(data);
    } else {
      await Directory(filename).create(recursive: true);
    }
  }
}
