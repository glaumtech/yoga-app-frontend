// Writes the guide PDFs to a folder, with the same code the app uses.
//   flutter test tool/google_drive_guide/export_pdf_test.dart --dart-define=OUT=<folder>
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_champ/core/constants/app_constants.dart';
import 'package:yoga_champ/core/utils/guide_pdf/guide_pdf_service.dart';
import 'package:yoga_champ/data/guides/google_drive_guide_content.dart';
import 'package:yoga_champ/data/models/setup_guide_models.dart';

class _ProjectFiles extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(await File(key).readAsBytes());
}

void main() {
  const out = String.fromEnvironment('OUT', defaultValue: 'build/google_drive_guide');
  for (final language in GuideLanguage.values) {
    for (final kind in GuidePdfKind.values) {
      test('${kind.name} ${language.name}', () async {
        final bytes = await GuidePdfService(bundle: _ProjectFiles()).build(
          guide: googleDriveSetupGuide,
          kind: kind,
          language: language,
          origins: googleDriveProductionOrigins,
          appName: AppConstants.appName,
        );
        final file = File('$out/${language.name}/${kind.fileName}')..parent.createSync(recursive: true);
        file.writeAsBytesSync(bytes);
      });
    }
  }
}
