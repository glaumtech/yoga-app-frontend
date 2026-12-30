import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import '../../../data/models/setup_guide_models.dart';
import 'guide_pdf_builder.dart';

enum GuidePdfKind {
  complete('Google_Drive_Complete_Setup_Guide.pdf'),
  user('Google_Drive_User_Guide.pdf'),
  admin('Google_Cloud_Admin_Guide.pdf');

  const GuidePdfKind(this.fileName);

  final String fileName;

  List<GuideSection> sectionsOf(SetupGuide guide) => switch (this) {
        GuidePdfKind.complete => guide.sections(includeAdmin: true),
        GuidePdfKind.user => [guide.userSection],
        GuidePdfKind.admin => [guide.adminSection],
      };
}

/// Hands the finished file to the platform: a browser download on the web, the
/// save / share sheet on phones.
typedef GuidePdfShare = Future<bool> Function(Uint8List bytes, String fileName);

class GuidePdfService {
  GuidePdfService({AssetBundle? bundle, GuidePdfShare? share})
      : _bundle = bundle ?? rootBundle,
        _share = share ?? _platformShare;

  final AssetBundle _bundle;
  final GuidePdfShare _share;

  static const _regular = 'assets/fonts/guide_tamil/YogaGuideTamil-Regular.ttf';
  static const _bold = 'assets/fonts/guide_tamil/YogaGuideTamil-Bold.ttf';

  static Future<bool> _platformShare(Uint8List bytes, String fileName) =>
      Printing.sharePdf(bytes: bytes, filename: fileName);

  Future<Uint8List> build({
    required SetupGuide guide,
    required GuidePdfKind kind,
    required GuideLanguage language,
    required List<String> origins,
    required String appName,
  }) async {
    final sections = kind.sectionsOf(guide);
    final assets = {
      for (final section in sections)
        for (final step in section.steps)
          for (final image in step.images) image.asset,
    };
    final images = <String, Uint8List>{};
    await Future.wait(assets.map((asset) async {
      final data = await _bundle.load(asset);
      images[asset] = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }));
    final fonts = await Future.wait([_bundle.load(_regular), _bundle.load(_bold)]);
    return GuidePdfBuilder(
      guide: guide,
      sections: sections,
      language: language,
      origins: origins,
      regularFont: fonts[0],
      boldFont: fonts[1],
      images: images,
      appName: appName,
    ).build();
  }

  /// Returns false when the person closed the share sheet.
  Future<bool> download({
    required SetupGuide guide,
    required GuidePdfKind kind,
    required GuideLanguage language,
    required List<String> origins,
    required String appName,
  }) async {
    final bytes = await build(guide: guide, kind: kind, language: language, origins: origins, appName: appName);
    return _share(bytes, kind.fileName);
  }
}
