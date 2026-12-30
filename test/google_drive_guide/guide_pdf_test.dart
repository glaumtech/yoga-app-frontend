import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_champ/core/utils/guide_pdf/guide_pdf_service.dart';
import 'package:yoga_champ/core/utils/guide_pdf/guide_tamil_shaper.dart';
import 'package:yoga_champ/data/guides/google_drive_guide_content.dart';
import 'package:yoga_champ/data/models/setup_guide_models.dart';

import 'guide_fakes.dart';

void main() {
  Future<Uint8List> build(GuidePdfKind kind, GuideLanguage language) => GuidePdfService(bundle: ProjectFiles()).build(
        guide: googleDriveSetupGuide,
        kind: kind,
        language: language,
        origins: googleDriveProductionOrigins,
        appName: 'Yoga Competition Application',
      );

  int pages(Uint8List pdf) => RegExp(r'/Type\s*/Page\b').allMatches(latin1.decode(pdf)).length;

  test('Tamil shaping is reversible, so copied and searched text stays Tamil', () {
    const text = 'வழிகாட்டி கொடுக்கவும் ஸ்ரீ Google Drive-ஐ இணைப்பது';
    final shaped = GuideTamilShaper.shape(text);
    expect(shaped, isNot(text));
    expect(shaped.runes.map(GuideTamilShaper.unshape).join(), text);
  });

  for (final language in GuideLanguage.values) {
    test('complete guide in ${language.name} holds both sections', () async {
      final complete = await build(GuidePdfKind.complete, language);
      final user = await build(GuidePdfKind.user, language);
      expect(latin1.decode(complete.sublist(0, 5)), '%PDF-');
      expect(pages(complete), greaterThan(30));
      expect(pages(user), inInclusiveRange(12, 25));
      expect(pages(complete), greaterThan(pages(user)));
    });
  }

  test('download passes the finished file and its name to the platform', () async {
    late String name;
    late Uint8List sent;
    final ok = await GuidePdfService(
      bundle: ProjectFiles(),
      share: (bytes, fileName) async {
        sent = bytes;
        name = fileName;
        return true;
      },
    ).download(
      guide: googleDriveSetupGuide,
      kind: GuidePdfKind.user,
      language: GuideLanguage.ta,
      origins: googleDriveProductionOrigins,
      appName: 'App',
    );
    expect(ok, isTrue);
    expect(name, 'Google_Drive_User_Guide.pdf');
    expect(sent.length, greaterThan(100000));
  });

  test('a missing picture is an error, never a PDF with a gap', () async {
    expect(File('assets/fonts/guide_tamil/OFL.txt').existsSync(), isTrue);
    const broken = SetupGuide(
      title: GuideText.same('T'),
      description: GuideText.same('D'),
      userSection: GuideSection(
        id: 'u',
        title: GuideText.same('U'),
        audience: GuideText.same('A'),
        description: GuideText.same('D'),
        steps: [
          GuideStep(
            id: 's',
            title: GuideText.same('S'),
            summary: GuideText.same('S'),
            actions: [GuideText.same('A')],
            images: [GuideImage('assets/images/google_drive_guide/none.jpg', GuideText.same('C'))],
            expected: GuideText.same('E'),
          ),
        ],
      ),
      adminSection: GuideSection(
          id: 'a', title: GuideText.same('A'), audience: GuideText.same('A'), description: GuideText.same('D'), steps: []),
      faq: [],
      troubleshooting: [],
      checklist: [],
      links: [],
    );
    await expectLater(
      GuidePdfService(bundle: ProjectFiles())
          .build(guide: broken, kind: GuidePdfKind.user, language: GuideLanguage.en, origins: const [], appName: 'App'),
      throwsA(isA<Exception>()),
    );
  });
}
