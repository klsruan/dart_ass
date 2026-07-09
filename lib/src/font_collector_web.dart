class SystemFont {
  final String name;
  final String filePath;

  SystemFont(this.name, this.filePath);
}

class FontCollector {
  final String fontName;
  final bool bold;
  final bool italic;

  bool resolvedBold = false;
  bool resolvedItalic = false;

  FontCollector({
    required this.fontName,
    this.bold = false,
    this.italic = false,
  });

  static Future<List<SystemFont>> getFontsData() async {
    throw UnsupportedError(
      'System font collection is not available on web. '
      'Load font bytes from an asset and pass them to AssFont.init(fontBytes: ...).',
    );
  }

  Future<SystemFont?> getFontData() async {
    throw UnsupportedError(
      'System font lookup is not available on web. '
      'Load font bytes from an asset and pass them to AssFont.init(fontBytes: ...).',
    );
  }

  Future<String?> getFontPath() async {
    throw UnsupportedError(
      'Font paths are not available on web. '
      'Load font bytes from an asset and pass them to AssFont.init(fontBytes: ...).',
    );
  }
}
