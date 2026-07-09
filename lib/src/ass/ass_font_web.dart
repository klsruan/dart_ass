/// Web/Wasm font measurement support.
///
/// The web implementation uses `dart_freetype`'s high-level wrapper so this
/// file does not import `dart:ffi`. Vector outline conversion is intentionally
/// unsupported on web until `dart_freetype` exposes outline decomposition in
/// its Wasm wrapper.
import 'dart:typed_data';

import 'package:dart_ass/dart_ass.dart';
import 'package:dart_freetype/dart_freetype.dart';

import '../font_collector.dart';

const int _upscale = 64;

typedef GlyphCallback = void Function(GlyphSlot glyph);

class AssFontMetrics {
  double ascent;
  double descent;
  double height;
  double internalLeading;
  double externalLeading;

  AssFontMetrics({
    required this.ascent,
    required this.descent,
    required this.height,
    required this.internalLeading,
    required this.externalLeading,
  });
}

class AssFontTextExtents {
  double width;
  double height;

  AssFontTextExtents({required this.width, required this.height});
}

class AssFont {
  String styleName;
  String fontName;
  double fontSize;
  bool bold;
  bool italic;
  bool underline;
  bool strikeOut;
  double scaleX;
  double scaleY;
  double spacing;

  double? scx;
  double? scy;

  FontCollector? fontCollector;
  double? ascender;
  double? descender;
  double? height;
  int? weight;
  bool done = false;

  Freetype? _freeType;
  final List<_WebFaceEntry> _faces = [];
  final Map<int, int> _codePointToFaceIndex = {};

  AssFont({
    required this.styleName,
    required this.fontName,
    required this.fontSize,
    required this.bold,
    required this.italic,
    required this.underline,
    required this.strikeOut,
    required this.scaleX,
    required this.scaleY,
    required this.spacing,
  });

  Future<void> init({Uint8List? fontBytes}) async {
    _freeType = await Freetype.create();
    fontCollector = FontCollector(fontName: fontName, bold: bold, italic: italic);

    if (fontBytes == null) {
      print(
        'Web does not provide system font file access. '
        'Call AssFont.init(fontBytes: ...) or addFallbackFontBytes(...).',
      );
      dispose();
      return;
    }

    await _addFaceBytes(
      fontBytes,
      resolvedBold: false,
      resolvedItalic: false,
    );

    scx = scaleX;
    scy = scaleY;
    setSize(fontSize, fromInit: true);
    done = _faces.isNotEmpty;
  }

  Future<void> setStyle({
    required String styleName,
    required String fontName,
    required double fontSize,
    required bool bold,
    required bool italic,
    required bool underline,
    required bool strikeOut,
    required double scaleX,
    required double scaleY,
    required double spacing,
    Uint8List? fontBytes,
  }) async {
    if (!done) {
      print('call method init first');
      return;
    }

    this.styleName = styleName;
    this.fontName = fontName;
    this.bold = bold;
    this.italic = italic;
    this.underline = underline;
    this.strikeOut = strikeOut;
    this.spacing = spacing;
    scx = scaleX;
    scy = scaleY;
    this.scaleX = scaleX;
    this.scaleY = scaleY;
    this.fontSize = fontSize;

    if (fontBytes != null) {
      final oldFaces = List<_WebFaceEntry>.of(_faces);
      _faces.clear();
      _codePointToFaceIndex.clear();
      await _addFaceBytes(
        fontBytes,
        resolvedBold: false,
        resolvedItalic: false,
      );
      for (final entry in oldFaces) {
        entry.face.free();
      }
    }

    setSize(fontSize);
  }

  Future<void> addFallbackFont(
    String fallbackFontName, {
    bool bold = false,
    bool italic = false,
  }) async {
    if (!done) {
      print('call method init first');
      return;
    }
    print(
      'Web cannot resolve system font "$fallbackFontName". '
      'Use addFallbackFontBytes(...) with font asset bytes.',
    );
  }

  Future<void> addFallbackFontPath(String fontPath) async {
    if (!done) {
      print('call method init first');
      return;
    }
    throw UnsupportedError(
      'addFallbackFontPath is not available on web. '
      'Use addFallbackFontBytes(...) with font asset bytes.',
    );
  }

  Future<void> addFallbackFontBytes(
    Uint8List fontBytes, {
    bool resolvedBold = false,
    bool resolvedItalic = false,
  }) async {
    if (!done) {
      print('call method init first');
      return;
    }
    await _addFaceBytes(
      fontBytes,
      resolvedBold: resolvedBold,
      resolvedItalic: resolvedItalic,
    );
    setSize(fontSize);
  }

  Future<void> _addFaceBytes(
    Uint8List bytes, {
    required bool resolvedBold,
    required bool resolvedItalic,
  }) async {
    final ft = _freeType;
    if (ft == null) return;
    final face = ft.newFaceFromBytes(bytes);
    _faces.add(
      _WebFaceEntry(
        face: face,
        resolvedBold: resolvedBold,
        resolvedItalic: resolvedItalic,
      ),
    );
    _codePointToFaceIndex.clear();
  }

  void setSize(double? newFontSize, {bool fromInit = false}) {
    if (!done && !fromInit) {
      print('call method init first');
      return;
    }
    if (newFontSize == null) return;

    scaleX = scx ?? scaleX;
    scaleY = scy ?? scaleY;
    fontSize = newFontSize;

    if (fontSize > 100) {
      final factor = (fontSize - 100) / 100;
      scaleX += scaleX * factor;
      scaleY += scaleY * factor;
      fontSize = 100;
    }

    scaleX /= 100;
    scaleY /= 100;

    for (final entry in _faces) {
      entry.face.setCharSize(0, (fontSize * _upscale).round(), 0, 0);
      entry.weight = resolvedWeight(entry);
    }

    if (_faces.isNotEmpty) {
      final primary = _faces.first.face;
      ascender = primary.ascender / _upscale;
      descender = -primary.descender / _upscale;
      height = primary.height / _upscale;
      weight = _faces.first.weight;
    }
  }

  int resolvedWeight(_WebFaceEntry entry) {
    if (entry.resolvedBold) return 700;
    return bold ? 700 : 400;
  }

  AssFontMetrics? metrics() {
    if (!done) {
      print('call method init first');
      return null;
    }
    if (_faces.isEmpty) return null;
    final primary = _faces.first.face;
    return AssFontMetrics(
      ascent: (ascender ?? 0) * scaleY,
      descent: (descender ?? 0) * scaleY,
      height: (height ?? 0) * scaleY,
      internalLeading:
          ((ascender ?? 0) - (descender ?? 0) - (primary.emSize / _upscale)) *
              scaleY,
      externalLeading: 0,
    );
  }

  _WebFaceEntry? _faceEntryForCodePoint(int codePoint) {
    if (_faces.isEmpty) return null;
    final cached = _codePointToFaceIndex[codePoint];
    if (cached != null && cached >= 0 && cached < _faces.length) {
      return _faces[cached];
    }

    for (var i = 0; i < _faces.length; i++) {
      final entry = _faces[i];
      try {
        entry.face.getCharIndex(codePoint);
        _codePointToFaceIndex[codePoint] = i;
        return entry;
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  void callBackCharsGlyph(String text, GlyphCallback callback) {
    if (!done) {
      print('call method init first');
      return;
    }
    for (final codePoint in text.runes) {
      final entry = _faceEntryForCodePoint(codePoint);
      if (entry == null) continue;
      if (!entry.face.loadChar(codePoint, LoadFlag.DEFAULT)) continue;
      callback(entry.face.glyph);
    }
  }

  AssFontTextExtents? textExtents(String text) {
    if (!done) {
      print('call method init first');
      return null;
    }
    double width = 0;
    callBackCharsGlyph(text, (glyph) {
      width += glyph.advance.x + (spacing * _upscale);
    });
    return AssFontTextExtents(
      width: (width / _upscale) * scaleX,
      height: (height ?? 0) * scaleY,
    );
  }

  String? getTextToShape(String text) {
    if (!done) {
      print('call method init first');
      return null;
    }
    throw UnsupportedError(
      'Text-to-shape is not available on web because dart_freetype '
      'does not expose Wasm outline decomposition yet.',
    );
  }

  AssPaths? getTextToAssPaths(String text) {
    final shape = getTextToShape(text);
    if (shape != null) return AssPaths.parse(shape);
    return null;
  }

  String? getTextToSvg(String text) {
    if (!done) {
      print('call method init first');
      return null;
    }
    throw UnsupportedError(
      'Text-to-SVG is not available on web because dart_freetype '
      'does not expose Wasm outline decomposition yet.',
    );
  }

  void dispose() {
    done = false;
    for (final entry in _faces) {
      entry.face.free();
    }
    _faces.clear();
    _codePointToFaceIndex.clear();
    _freeType?.free();
    _freeType = null;
    fontCollector = null;
  }
}

class _WebFaceEntry {
  final Face face;
  final bool resolvedBold;
  final bool resolvedItalic;
  int? weight;

  _WebFaceEntry({
    required this.face,
    required this.resolvedBold,
    required this.resolvedItalic,
    this.weight,
  });
}
