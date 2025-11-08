import 'dart:io';
import 'package:http/http.dart' as http;

Future<File> downloadFile(String url, String savePath) async {
  final res = await http.get(Uri.parse(url));
  if (res.statusCode < 200 || res.statusCode >= 300) {
    throw Exception('Download failed: ${res.statusCode}');
  }
  final f = File(savePath);
  await f.create(recursive: true);
  await f.writeAsBytes(res.bodyBytes);
  return f;
}
