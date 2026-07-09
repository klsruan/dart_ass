import 'dart:io';

Future<List<String>> readFileLines(String path) async {
  final file = File(path);
  if (!await file.exists()) {
    throw Exception('File not found: $path');
  }
  return file.readAsLinesSync();
}

Future<String> readFileString(String path) async {
  final file = File(path);
  if (!await file.exists()) {
    throw Exception('File not found: $path');
  }
  return file.readAsString();
}

Future<void> writeFileString(String path, String content) async {
  final file = File(path);
  final sink = file.openWrite();
  sink.write(content);
  await sink.flush();
  await sink.close();
}
