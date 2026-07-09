Future<List<String>> readFileLines(String path) async {
  throw UnsupportedError(
    'File system access is not available on web. '
    'Use Ass.parseContent(...) for in-memory ASS text.',
  );
}

Future<String> readFileString(String path) async {
  throw UnsupportedError(
    'File system access is not available on web. '
    'Use content-based conversion helpers instead.',
  );
}

Future<void> writeFileString(String path, String content) async {
  throw UnsupportedError(
    'File system access is not available on web. '
    'Use Ass.toString() to obtain the ASS content.',
  );
}
