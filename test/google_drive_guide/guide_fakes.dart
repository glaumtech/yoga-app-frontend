import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_champ/core/utils/guide_pdf/guide_pdf_service.dart';
import 'package:yoga_champ/data/models/setup_guide_models.dart';
import 'package:yoga_champ/presentation/screens/help/google_drive_guide/google_drive_guide_screen.dart';
import 'package:yoga_champ/presentation/screens/help/google_drive_guide/guide_controller.dart';

class MemoryGuideStore implements GuideStore {
  String? language;
  List<String> done = [];

  @override
  String? readLanguage() => language;
  @override
  void writeLanguage(String value) => language = value;
  @override
  List<String> readDone() => done;
  @override
  void writeDone(List<String> steps) => done = steps;
}

/// Reads assets straight from the project, so PDF tests need no app shell.
class ProjectFiles extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(File(key).readAsBytesSync());
}

/// Records the download instead of building the document.
class FakePdfService extends GuidePdfService {
  final List<GuidePdfKind> kinds = [];
  Object? error;
  bool saved = true;

  @override
  Future<bool> download({
    required SetupGuide guide,
    required GuidePdfKind kind,
    required GuideLanguage language,
    required List<String> origins,
    required String appName,
  }) async {
    kinds.add(kind);
    if (error != null) throw error!;
    return saved;
  }
}

Future<GuideController> pumpGuide(
  WidgetTester tester, {
  bool admin = true,
  GuideLanguage language = GuideLanguage.en,
  Size size = const Size(1280, 900),
  GuideStore? store,
  GuidePdfService? pdf,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = GuideController(store: store ?? MemoryGuideStore(), showAdmin: admin)..language = language;
  addTearDown(controller.dispose);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(body: GoogleDriveGuideHome(controller: controller, pdfService: pdf ?? FakePdfService())),
  ));
  await tester.pumpAndSettle();
  return controller;
}
