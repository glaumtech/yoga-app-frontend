import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_champ/core/utils/guide_pdf/guide_pdf_service.dart';
import 'package:yoga_champ/data/guides/google_drive_guide_content.dart';
import 'package:yoga_champ/data/guides/guide_labels.dart';
import 'package:yoga_champ/data/models/setup_guide_models.dart';
import 'package:yoga_champ/presentation/screens/help/google_drive_guide/guide_images.dart';
import 'package:yoga_champ/presentation/screens/help/google_drive_guide/guide_steps_screen.dart';

import 'guide_fakes.dart';

const _guide = googleDriveSetupGuide;
final _user = _guide.userSection;
final _admin = _guide.adminSection;

Finder _open(GuideSection s) => find.byKey(ValueKey('guide-open-${s.id}'));

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('admins see both guides and the complete PDF', (tester) async {
    await pumpGuide(tester);
    expect(_open(_user), findsOneWidget);
    expect(_open(_admin), findsOneWidget);
    expect(find.text(GuideLabels.downloadComplete.en), findsOneWidget);
  });

  testWidgets('other users never get the Google Cloud guide, not even through search', (tester) async {
    await pumpGuide(tester, admin: false);
    expect(_open(_user), findsOneWidget);
    expect(_open(_admin), findsNothing);
    expect(find.text(GuideLabels.downloadComplete.en), findsNothing);
    expect(find.text(GuideLabels.cloudOnly.en), findsNothing);
    expect(find.text(GuideLabels.adminHint.en), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('guide-search')), 'OAuth client');
    await tester.pumpAndSettle();
    expect(find.textContaining(_admin.title.en), findsNothing);
  });

  testWidgets('next, previous, finish and return', (tester) async {
    await pumpGuide(tester);
    await _tap(tester, _open(_user));
    expect(find.text('Step 1 of 7'), findsOneWidget);
    final previous = find.widgetWithText(OutlinedButton, 'Previous');
    expect(tester.widget<OutlinedButton>(previous).onPressed, isNull);
    for (var i = 2; i <= 7; i++) {
      await _tap(tester, find.widgetWithText(FilledButton, 'Next'));
      expect(find.text('Step $i of 7'), findsOneWidget);
    }
    await _tap(tester, previous);
    expect(find.text('Step 6 of 7'), findsOneWidget);
    await _tap(tester, find.widgetWithText(FilledButton, 'Next'));
    await _tap(tester, find.widgetWithText(FilledButton, 'Finish'));
    expect(find.byType(GuideStepsScreen), findsNothing);
    expect(_open(_user), findsOneWidget);
  });

  testWidgets('completed steps are stored, counted and resumed', (tester) async {
    final store = MemoryGuideStore();
    await pumpGuide(tester, store: store);
    await _tap(tester, _open(_user));
    await _tap(tester, find.byKey(const ValueKey('guide-step-done')));
    expect(store.done, [_user.steps.first.id]);
    await _tap(tester, find.text('Back to guide'));
    expect(find.text('1 of 7 done'), findsOneWidget);
    await _tap(tester, _open(_user));
    expect(find.text('Step 2 of 7'), findsOneWidget);
  });

  testWidgets('language switch changes the guide and is remembered', (tester) async {
    final store = MemoryGuideStore();
    await pumpGuide(tester, store: store);
    expect(find.text(_guide.title.en), findsOneWidget);
    await _tap(tester, find.text(GuideLanguage.ta.label));
    expect(find.text(_guide.title.ta), findsOneWidget);
    expect(store.language, 'ta');
  });

  testWidgets('search finds steps and answers, opens the step, and clears', (tester) async {
    await pumpGuide(tester);
    final field = find.byKey(const ValueKey('guide-search'));
    await tester.enterText(field, 'origin_mismatch');
    await tester.pumpAndSettle();
    expect(find.textContaining('origin_mismatch'), findsWidgets);
    await tester.enterText(field, 'zzzz');
    await tester.pumpAndSettle();
    expect(find.text(GuideLabels.noResults.en), findsOneWidget);
    await tester.enterText(field, _admin.steps[1].title.en);
    await tester.pumpAndSettle();
    await _tap(tester, find.widgetWithText(ListTile, _admin.steps[1].title.en).first);
    expect(find.text('Step 2 of 13'), findsOneWidget);
    await _tap(tester, find.text('Back to guide'));
    await _tap(tester, find.byTooltip(GuideLabels.clearSearch.en));
    expect(_open(_user), findsOneWidget);
  });

  testWidgets('answers open one by one and all together', (tester) async {
    await pumpGuide(tester);
    final faq = _guide.faq;
    expect(find.text(faq[0].body.en), findsNothing);
    await _tap(tester, find.text(faq[0].title.en));
    expect(find.text(faq[0].body.en), findsOneWidget);
    await _tap(tester, find.text(GuideLabels.expandAll.en).first);
    expect(find.text(faq.last.body.en), findsOneWidget);
    await _tap(tester, find.text(GuideLabels.collapseAll.en).first);
    expect(find.text(faq.last.body.en), findsNothing);
  });

  testWidgets('values are copied exactly', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final c = await pumpGuide(tester);
    final index = _admin.steps.indexWhere((s) => s.showsOrigins);
    await tester.pumpWidget(MaterialApp(
        home: GuideStepsScreen(section: _admin, controller: c, initialIndex: index)));
    await tester.pumpAndSettle();
    await _tap(tester, find.byTooltip('Copy').first);
    expect(copied, googleDriveOrigins().first);
    expect(find.textContaining('Copied'), findsOneWidget);
  });

  testWidgets('pictures: next, full screen, zoom and close', (tester) async {
    final c = await pumpGuide(tester);
    final index = _user.steps.indexWhere((s) => s.images.length > 1);
    await tester.pumpWidget(MaterialApp(
        home: GuideStepsScreen(section: _user, controller: c, initialIndex: index)));
    await tester.pumpAndSettle();
    final gallery = find.byType(GuideImageGallery);
    await _tap(tester, find.descendant(of: gallery, matching: find.byTooltip('Next')));
    expect(find.text('2 / ${_user.steps[index].images.length}'), findsOneWidget);
    await _tap(tester, find.byKey(const ValueKey('guide-image')));
    final viewer = find.byType(InteractiveViewer);
    expect(viewer, findsOneWidget);
    final zoom = tester.widget<InteractiveViewer>(viewer).transformationController!;
    await tester.tap(viewer);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.tap(viewer);
    await tester.pumpAndSettle();
    expect(zoom.value.getMaxScaleOnAxis(), greaterThan(2));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(zoom.value.isIdentity(), isTrue);
    await _tap(tester, find.byTooltip('Close'));
    expect(viewer, findsNothing);
  });

  testWidgets('PDF button reports success, failure and a closed share sheet', (tester) async {
    final pdf = FakePdfService();
    await pumpGuide(tester, pdf: pdf);
    final button = find.byKey(const ValueKey('guide-download'));
    await _tap(tester, button);
    expect(pdf.kinds, [GuidePdfKind.complete]);
    expect(find.textContaining('Google_Drive_Complete_Setup_Guide.pdf'), findsOneWidget);
    ScaffoldMessenger.of(tester.element(button)).removeCurrentSnackBar();
    pdf.saved = false;
    await _tap(tester, button);
    expect(find.byType(SnackBar), findsNothing);
    pdf.error = StateError('x');
    await _tap(tester, button);
    expect(find.text(GuideLabels.pdfFailed.en), findsOneWidget);
    expect(tester.widget<ButtonStyleButton>(button).onPressed, isNotNull);
  });

  testWidgets('other users download the user guide', (tester) async {
    final pdf = FakePdfService();
    await pumpGuide(tester, admin: false, pdf: pdf);
    await _tap(tester, find.byKey(const ValueKey('guide-download')));
    expect(pdf.kinds, [GuidePdfKind.user]);
  });

  // A layout overflow fails these tests by itself.
  for (final width in [320.0, 360.0, 600.0, 820.0, 1440.0]) {
    for (final language in GuideLanguage.values) {
      testWidgets('all pages fit $width px in ${language.name}', (tester) async {
        final c = await pumpGuide(tester, size: Size(width, 700), language: language);
        await _tap(tester, find.text(GuideLabels.expandAll.of(language)).first);
        for (final section in [_user, _admin]) {
          for (var i = 0; i < section.steps.length; i++) {
            await tester.pumpWidget(MaterialApp(
                home: GuideStepsScreen(key: ValueKey('$i${section.id}'), section: section, controller: c, initialIndex: i)));
            await tester.pumpAndSettle();
            expect(find.text(section.steps[i].title.of(language)), findsWidgets);
          }
        }
      });
    }
  }
}
