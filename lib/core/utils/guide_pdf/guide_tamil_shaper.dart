import 'dart:convert';

import 'package:pdf/pdf.dart';
// The package does not export its ToUnicode map; needed so copied text is Tamil.
// ignore: implementation_imports
import 'package:pdf/src/pdf/obj/unicode_cmap.dart';
import 'package:pdf/widgets.dart' as pw;

/// Tamil for the `pdf` package, which draws one glyph per code point and does no
/// OpenType shaping. Each consonant + vowel sign is replaced by one private-use
/// code point whose glyph was shaped by HarfBuzz when the font was built.
/// Keep the tables in sync with `tool/google_drive_guide/build_tamil_font.py`.
class GuideTamilShaper {
  const GuideTamilShaper._();

  static const int _base = 0xE000;
  static const List<String> _consonants = [
    'க', 'ங', 'ச', 'ஜ', 'ஞ', 'ட', 'ண', 'த', 'ந', 'ன', 'ப', 'ம', //
    'ய', 'ர', 'ற', 'ல', 'ள', 'ழ', 'வ', 'ஶ', 'ஷ', 'ஸ', 'ஹ', 'க்ஷ',
  ];
  static const List<String> _signs = [
    '', '\u0BBE', '\u0BBF', '\u0BC0', '\u0BC1', '\u0BC2', '\u0BC6', //
    '\u0BC7', '\u0BC8', '\u0BCA', '\u0BCB', '\u0BCC', '\u0BCD',
  ];
  static const List<String> _sri = ['ஸ்ரீ', 'ஶ்ரீ'];

  static final Map<String, int> _toGlyph = {
    for (var c = 0; c < _consonants.length; c++)
      for (var s = 0; s < _signs.length; s++)
        if (s > 0 || _consonants[c].length > 1) _consonants[c] + _signs[s]: _base + c * 16 + s,
    for (var i = 0; i < _sri.length; i++) _sri[i]: _base + _consonants.length * 16 + i,
  };
  static final Map<int, String> _toText = {for (final e in _toGlyph.entries) e.value: e.key};

  static final RegExp _cluster = RegExp(
    'ஸ்ரீ|ஶ்ரீ|க்ஷ[\u0BBE-\u0BCD]?|[க-ஹ][\u0BBE-\u0BCD]',
  );

  static final RegExp _split = RegExp('\u0BC6\u0BBE|\u0BC7\u0BBE|\u0BC6\u0BD7');

  /// Text to draw with the guide font.
  static String shape(String text) {
    // Compose two-part vowel signs that were typed as separate characters.
    final composed = text.replaceAllMapped(
      _split,
      (m) => switch (m[0]!) { '\u0BC6\u0BBE' => '\u0BCA', '\u0BC7\u0BBE' => '\u0BCB', _ => '\u0BCC' },
    );
    return composed.replaceAllMapped(_cluster, (m) {
      final glyph = _toGlyph[m[0]!];
      return glyph == null ? m[0]! : String.fromCharCode(glyph);
    });
  }

  /// Original text of a drawn code point (used for copy and search in the PDF).
  static String unshape(int rune) => _toText[rune] ?? String.fromCharCode(rune);
}

/// Guide font whose PDF text can still be copied and searched as real Tamil.
class GuideTamilFont extends pw.TtfFont {
  GuideTamilFont(super.data);

  @override
  // ignore: invalid_use_of_protected_member
  PdfFont buildFont(PdfDocument pdfDocument) =>
      PdfTtfFont(pdfDocument, data)..unicodeCMap = _TamilUnicodeCmap(pdfDocument);
}

/// ToUnicode map that expands a pre-shaped syllable to its Tamil characters.
class _TamilUnicodeCmap extends PdfUnicodeCmap {
  _TamilUnicodeCmap(PdfDocument document) : super(document, false);

  static final RegExp _entry = RegExp(r'^(<[0-9A-F]{4}>) <([0-9A-F]{4})>$', multiLine: true);

  @override
  void prepare() {
    super.prepare();
    final written = buf.offset;
    final text = latin1.decode(buf.output()).replaceAllMapped(_entry, (m) {
      final original = GuideTamilShaper.unshape(int.parse(m[2]!, radix: 16));
      final hex = original.codeUnits.map((u) => u.toRadixString(16).toUpperCase().padLeft(4, '0')).join();
      return '${m[1]} <$hex>';
    });
    // The new text is never shorter: overwrite in place, then append the rest.
    final bytes = latin1.encode(text);
    buf.setBytes(0, bytes.sublist(0, written));
    buf.putBytes(bytes.sublist(written));
  }
}
