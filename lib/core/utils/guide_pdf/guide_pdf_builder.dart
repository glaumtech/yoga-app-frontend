import 'dart:math' as math;
import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../data/guides/guide_labels.dart';
import '../../../data/models/setup_guide_models.dart';
import 'guide_tamil_shaper.dart';

/// Lays out a [SetupGuide] as an A4 document: cover, contents, every step of
/// [sections] with its pictures, FAQ, troubleshooting, checklist and links.
class GuidePdfBuilder {
  GuidePdfBuilder({
    required this.guide,
    required this.sections,
    required this.language,
    required this.origins,
    required ByteData regularFont,
    required ByteData boldFont,
    required this.images,
    required this.appName,
  })  : _regular = GuideTamilFont(regularFont),
        _bold = GuideTamilFont(boldFont);

  final SetupGuide guide;
  final List<GuideSection> sections;
  final GuideLanguage language;
  final List<String> origins;

  /// JPEG bytes by asset path; every image of [sections] must be present.
  final Map<String, Uint8List> images;
  final String appName;
  final GuideTamilFont _regular;
  final GuideTamilFont _bold;

  static const _green = PdfColor.fromInt(0xFF1F6B3A);
  static const _greenSoft = PdfColor.fromInt(0xFFE9F4EC);
  static const _ink = PdfColor.fromInt(0xFF212121);
  static const _muted = PdfColor.fromInt(0xFF5F6B66);
  static const _line = PdfColor.fromInt(0xFFDCE3DF);
  static const _link = PdfColor.fromInt(0xFF0B57A4);

  final Map<String, PdfPage> _pageOf = {};
  final List<({String anchor, String title, bool heading})> _toc = [];
  final Map<String, pw.MemoryImage> _imageCache = {};

  String _t(GuideText text) => GuideTamilShaper.shape(text.of(language));

  bool get _tamil => language == GuideLanguage.ta;

  Future<Uint8List> build() async {
    final doc = pw.Document(
      title: guide.title.of(language),
      author: appName,
      subject: guide.description.of(language),
      pageMode: PdfPageMode.outlines,
      theme: pw.ThemeData.withFont(base: _regular, bold: _bold).copyWith(
        defaultTextStyle: pw.TextStyle(
          font: _regular,
          fontBold: _bold,
          fontSize: _tamil ? 10 : 10.5,
          lineSpacing: _tamil ? 1.5 : 2.5,
          color: _ink,
        ),
      ),
    );
    doc.addPage(_cover());
    // Added before the contents page, which is then inserted as page 2 and can
    // read the real page numbers.
    doc.addPage(pw.MultiPage(
      maxPages: 200,
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(44, 34, 44, 30),
      header: _header,
      footer: _footer,
      build: (_) => _body(),
    ));
    doc.addPage(_contents(), index: 1);
    return doc.save();
  }

  // ------------------------------------------------------------ frame pages

  pw.Page _cover() {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Container(
            height: 430,
            color: _green,
            padding: const pw.EdgeInsets.fromLTRB(56, 64, 56, 40),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(appName, style: const pw.TextStyle(fontSize: 14, color: PdfColors.white)),
                pw.Spacer(),
                pw.Text(_t(guide.title),
                    style: pw.TextStyle(
                        fontSize: _tamil ? 30 : 36,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.white,
                        lineSpacing: 4)),
                pw.SizedBox(height: 16),
                pw.Text(_t(guide.description),
                    style: const pw.TextStyle(fontSize: 14, color: PdfColors.white, lineSpacing: 4)),
              ],
            ),
          ),
          pw.Padding(
            padding: const pw.EdgeInsets.fromLTRB(56, 40, 56, 0),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                for (final s in sections)
                  pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 20),
                    padding: const pw.EdgeInsets.only(left: 16),
                    decoration: const pw.BoxDecoration(border: pw.Border(left: pw.BorderSide(color: _green, width: 3))),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(_t(s.title), style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold)),
                        pw.SizedBox(height: 5),
                        pw.Text('${_t(s.audience)}  •  ${_t(GuideLabels.steps(s.steps.length))}',
                            style: const pw.TextStyle(fontSize: 11, color: _muted)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Page _contents() {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(44, 34, 44, 30),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          _header(context),
          pw.Text(_t(GuideLabels.contents), style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: _green)),
          pw.SizedBox(height: 12),
          for (final e in _toc)
            pw.Link(
              destination: e.anchor,
              child: pw.Padding(
                padding: pw.EdgeInsets.only(left: e.heading ? 0 : 16, top: e.heading ? 9 : 3.2, bottom: 3.2),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.ConstrainedBox(
                      constraints: const pw.BoxConstraints(maxWidth: 420),
                      child: pw.Text(e.title,
                          style: pw.TextStyle(
                              fontSize: e.heading ? 12 : 10.5, fontWeight: e.heading ? pw.FontWeight.bold : null)),
                    ),
                    pw.Expanded(
                      child: pw.Container(
                        margin: const pw.EdgeInsets.fromLTRB(8, 0, 8, 3),
                        decoration: const pw.BoxDecoration(
                            border: pw.Border(
                                bottom: pw.BorderSide(color: _line, width: 0.8, style: pw.BorderStyle.dotted))),
                      ),
                    ),
                    pw.SizedBox(
                      width: 22,
                      child: pw.Text('${_numberOf(context, e.anchor)}', textAlign: pw.TextAlign.right),
                    ),
                  ],
                ),
              ),
            ),
          pw.Spacer(),
          _footer(context),
        ],
      ),
    );
  }

  /// Body pages were laid out before the contents page was inserted, so their
  /// position in the finished page list is already final here.
  int _numberOf(pw.Context context, String anchor) =>
      context.document.pdfPageList.pages.indexOf(_pageOf[anchor]!) + 1;

  pw.Widget _header(pw.Context context) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 16),
      padding: const pw.EdgeInsets.only(bottom: 7),
      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: _line))),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(_t(guide.title), style: const pw.TextStyle(fontSize: 8.5, color: _muted)),
          pw.Text(appName, style: const pw.TextStyle(fontSize: 8.5, color: _muted)),
        ],
      ),
    );
  }

  pw.Widget _footer(pw.Context context) {
    const style = pw.TextStyle(fontSize: 8.5, color: _muted);
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 10),
      height: 14,
      // Painted late: the page number is only known once every page exists.
      child: pw.DelayedWidget(
        build: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text('${context.pageNumber} / ${context.pagesCount}', style: style),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ body

  List<pw.Widget> _body() {
    final widgets = <pw.Widget>[];
    void newPage() {
      if (widgets.isNotEmpty) widgets.add(pw.NewPage());
    }

    // Continue on the same page unless too little of it is left.
    void next(double needed) => widgets
      ..add(pw.SizedBox(height: 22))
      ..add(pw.NewPage(freeSpace: needed));

    for (final section in sections) {
      newPage();
      widgets.add(_sectionTitle(section));
      for (var i = 0; i < section.steps.length; i++) {
        if (i > 0) next(330);
        widgets.addAll(_step(section, i));
      }
    }
    newPage();
    widgets
      ..add(_chapter('faq', GuideLabels.faq))
      ..addAll(_topics(guide.faq));
    next(200);
    widgets
      ..add(_chapter('troubleshooting', GuideLabels.troubleshooting))
      ..addAll(_topics(guide.troubleshooting));
    next(200);
    widgets.add(_chapter('checklist', GuideLabels.checklist));
    for (final item in guide.checklist) {
      widgets.add(pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 5),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Container(
            width: 12,
            height: 12,
            margin: const pw.EdgeInsets.only(top: 1.5, right: 10),
            decoration: pw.BoxDecoration(
                border: pw.Border.all(color: _green, width: 1.2), borderRadius: pw.BorderRadius.circular(2)),
          ),
          pw.Expanded(child: pw.Text(_t(item))),
        ]),
      ));
    }
    next(200);
    widgets
      ..add(_chapter('links', GuideLabels.official))
      ..addAll(guide.links.map((l) => _whole([_linkRow(l)])));
    return widgets;
  }

  /// Registers a contents entry, a bookmark and a link target.
  pw.Widget _entry(String anchor, GuideText title, String shown, pw.Widget child, {bool heading = false}) {
    _toc.add((anchor: anchor, title: shown, heading: heading));
    return pw.Outline(
      name: anchor,
      title: title.of(language),
      level: heading ? 0 : 1,
      child: pw.Builder(builder: (context) {
        _pageOf[anchor] = context.page;
        return child;
      }),
    );
  }

  pw.Widget _chapter(String anchor, GuideText title) => _entry(
        anchor,
        title,
        _t(title),
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 10),
          child: pw.Text(_t(title), style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: _green)),
        ),
        heading: true,
      );

  pw.Widget _sectionTitle(GuideSection s) => _entry(
        s.id,
        s.title,
        _t(s.title),
        pw.Container(
          width: double.infinity,
          margin: const pw.EdgeInsets.only(bottom: 16),
          padding: const pw.EdgeInsets.fromLTRB(16, 13, 16, 13),
          decoration: pw.BoxDecoration(color: _green, borderRadius: pw.BorderRadius.circular(6)),
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(_t(s.title),
                style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
            pw.SizedBox(height: 5),
            pw.Text(_t(s.description), style: const pw.TextStyle(color: PdfColors.white)),
          ]),
        ),
        heading: true,
      );

  List<pw.Widget> _step(GuideSection section, int index) {
    final step = section.steps[index];
    final values = [
      ...step.copyValues,
      if (step.showsOrigins)
        for (final o in origins) GuideCopyValue(GuideLabels.origin, o),
    ];
    return [
      _entry(
        step.id,
        step.title,
        '${index + 1}. ${_t(step.title)}',
        pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(_t(GuideLabels.step(index + 1, section.steps.length)),
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _green)),
          pw.SizedBox(height: 2),
          pw.Text(_t(step.title), style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
          if (step.path != null)
            pw.Container(
              margin: const pw.EdgeInsets.only(top: 7),
              padding: const pw.EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: pw.BoxDecoration(color: _greenSoft, borderRadius: pw.BorderRadius.circular(4)),
              child: pw.Text(step.path!, style: const pw.TextStyle(fontSize: 9.5, color: _green)),
            ),
          pw.SizedBox(height: 8),
          pw.Text(_t(step.summary)),
          pw.SizedBox(height: 4),
        ]),
      ),
      ..._labelled(GuideLabels.whatToDo, [
        for (var i = 0; i < step.actions.length; i++) _whole([_action(i + 1, step.actions[i])]),
      ]),
      pw.SizedBox(height: 8),
      for (final image in step.images) _image(image),
      if (values.isNotEmpty) ...[
        ..._labelled(GuideLabels.copyThese, [for (final v in values) _whole([_value(v)])]),
        pw.SizedBox(height: 8),
      ],
      if (step.topics.isNotEmpty) ..._labelled(GuideLabels.goodToKnow, _topics(step.topics)),
      for (final note in step.notes) _note(note),
      _box(GuideLabels.expected, step.expected, const PdfColor.fromInt(0xFFE4F5E9), const PdfColor.fromInt(0xFF166534)),
      if (step.mistake != null)
        _box(GuideLabels.mistake, step.mistake!, const PdfColor.fromInt(0xFFFDECEC), const PdfColor.fromInt(0xFF991B1B)),
      if (step.links.isNotEmpty) ..._labelled(GuideLabels.official, [for (final l in step.links) _whole([_linkRow(l)])]),
    ];
  }

  /// Keeps a block whole: it moves to the next page instead of being split.
  pw.Widget _whole(List<pw.Widget> children) => pw.Inseparable(
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: children),
      );

  /// A small heading that never stays behind without its first item.
  List<pw.Widget> _labelled(GuideText text, List<pw.Widget> items) =>
      [_whole([_label(text), items.first]), ...items.skip(1)];

  pw.Widget _label(GuideText text) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 8, bottom: 5),
        child: pw.Text(_t(text), style: pw.TextStyle(fontSize: 11.5, fontWeight: pw.FontWeight.bold, color: _green)),
      );

  pw.Widget _action(int number, GuideText text) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Container(
            width: 17,
            height: 17,
            alignment: pw.Alignment.center,
            decoration: const pw.BoxDecoration(color: _green, shape: pw.BoxShape.circle),
            child: pw.Text('$number',
                style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: PdfColors.white)),
          ),
          pw.SizedBox(width: 9),
          pw.Expanded(child: pw.Padding(padding: const pw.EdgeInsets.only(top: 1.5), child: pw.Text(_t(text)))),
        ]),
      );

  pw.Widget _image(GuideImage image) {
    final picture = _imageCache.putIfAbsent(image.asset, () => pw.MemoryImage(images[image.asset]!));
    final kind = image.kind == GuideImageKind.appScreenshot ? GuideLabels.screenshot : GuideLabels.illustration;
    // Small screenshots are not blown up to the page width.
    final width = math.min(505.0, (picture.width ?? 1200) * .4);
    return pw.Inseparable(
        child: pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 12),
      alignment: pw.Alignment.center,
      child: pw.Column(children: [
        pw.Container(
          constraints: pw.BoxConstraints(maxHeight: 285, maxWidth: width),
          decoration: pw.BoxDecoration(border: pw.Border.all(color: _line)),
          child: pw.Image(picture, fit: pw.BoxFit.contain),
        ),
        pw.SizedBox(height: 5),
        pw.Text('${_t(kind)}: ${_t(image.caption)}',
            textAlign: pw.TextAlign.center, style: const pw.TextStyle(fontSize: 9, color: _muted)),
      ]),
    ));
  }

  pw.Widget _value(GuideCopyValue v) => pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(bottom: 5),
        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: pw.BoxDecoration(border: pw.Border.all(color: _line), borderRadius: pw.BorderRadius.circular(4)),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(_t(v.label), style: const pw.TextStyle(fontSize: 8.5, color: _muted)),
          pw.Text(v.value, style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold)),
        ]),
      );

  List<pw.Widget> _topics(List<GuideTopic> topics) => [
        for (final topic in topics)
          _whole([
            pw.Text(_t(topic.title), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 2),
            pw.Text(_t(topic.body)),
            pw.SizedBox(height: 9),
          ]),
      ];

  static const Map<GuideNoteKind, (GuideText, PdfColor, PdfColor)> _noteStyles = {
    GuideNoteKind.info: (GuideText(en: 'Note', ta: 'குறிப்பு'), PdfColor.fromInt(0xFFE6F2FB), PdfColor.fromInt(0xFF075985)),
    GuideNoteKind.tip: (GuideText(en: 'Tip', ta: 'உதவிக்குறிப்பு'), PdfColor.fromInt(0xFFE6F2FB), PdfColor.fromInt(0xFF075985)),
    GuideNoteKind.warning: (GuideText(en: 'Important', ta: 'முக்கியம்'), PdfColor.fromInt(0xFFFEF3D0), PdfColor.fromInt(0xFF7C3A06)),
    GuideNoteKind.security: (GuideText(en: 'Security', ta: 'பாதுகாப்பு'), PdfColor.fromInt(0xFFFEF3D0), PdfColor.fromInt(0xFF7C3A06)),
  };

  pw.Widget _note(GuideNote note) {
    final (title, background, color) = _noteStyles[note.kind]!;
    return _box(title, note.text, background, color);
  }

  pw.Widget _box(GuideText title, GuideText text, PdfColor background, PdfColor color) => pw.Inseparable(
          child: pw.Container(
        width: double.infinity,
        margin: const pw.EdgeInsets.only(bottom: 8),
        padding: const pw.EdgeInsets.fromLTRB(12, 8, 12, 9),
        decoration: pw.BoxDecoration(color: background, borderRadius: pw.BorderRadius.circular(5)),
        child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
          pw.Text(_t(title), style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold, color: color)),
          pw.SizedBox(height: 2),
          pw.Text(_t(text), style: pw.TextStyle(color: color)),
        ]),
      ));

  pw.Widget _linkRow(GuideLink link) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 6),
        child: pw.UrlLink(
          destination: link.url,
          child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
            pw.Text(_t(link.label), style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            pw.Text(link.url,
                style: const pw.TextStyle(fontSize: 9.5, color: _link, decoration: pw.TextDecoration.underline)),
          ]),
        ),
      );
}
