// The app imports dart:html: run with `flutter test --platform chrome`.
@TestOn('browser')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:yoga_champ/data/models/participant_video_model.dart';
import 'package:yoga_champ/presentation/controllers/participant_video_controller.dart';
import 'package:yoga_champ/presentation/screens/participants/participant_video_upload_screen.dart';

ParticipantVideoSession _session({required bool asana, bool started = true, String type = 'VIDEO'}) =>
    ParticipantVideoSession.fromJson({
      'registrationId': 1,
      'registrationNo': 'CONCBS006',
      'participantName': 'PRAVEEN',
      'competitionId': 1,
      'configuredType': type,
      'videoUploadMode': 'DAILY',
      'driveUploadEnabled': true,
      'asanaVideoOnly': asana,
      'today': '2026-12-26',
      if (started) 'startedOn': '2026-12-20',
      'winnerCertificateAvailable': true,
      'entries': [
        if (started)
          {
            'entryDate': '2026-12-21',
            'submissionType': 'FILE',
            'drivePath': 'a/b.mp4',
            'originalFileName': 'my_asana.mp4',
          },
      ],
    });

Future<void> _pump(WidgetTester tester, ParticipantVideoSession s) async {
  tester.view.physicalSize = const Size(1900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final controller = Get.put(ParticipantVideoController(), permanent: true);
  controller.session.value = s;
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const ParticipantVideoUploadScreen(),
          ),
        ],
      ),
    ),
  );
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUp(() async {});
  tearDown(() => Get.deleteAll(force: true));

  testWidgets('asanas show the saved video, downloads and replace', (
    tester,
  ) async {
    await _pump(tester, _session(asana: true));
    expect(find.text('Your video'), findsOneWidget);
    expect(find.text('my_asana.mp4'), findsOneWidget);
    expect(find.text('Play video'), findsOneWidget);
    expect(find.text('Download video'), findsOneWidget);
    expect(find.text('Winner certificate'), findsOneWidget);
    expect(find.text('Top participants'), findsNothing);
    expect(find.text('December 2026'), findsNothing);

    // The form opens on request only.
    expect(find.text('Save URL'), findsNothing);
    await tester.tap(find.text('Add today\'s video'));
    await tester.pump();
    expect(find.text('Save URL'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(find.text('Save URL'), findsNothing);
  });

  testWidgets('asanas open on the form with no Start step', (tester) async {
    await _pump(tester, _session(asana: true, started: false));
    expect(find.text('Start today'), findsNothing);
    expect(find.text('Submit your asana video'), findsOneWidget);
    expect(find.text('Save URL'), findsOneWidget);
  });

  testWidgets('challenge offers today\'s entry and past days', (tester) async {
    await _pump(tester, _session(asana: false));
    expect(find.text('Add today\'s video'), findsOneWidget);
    expect(find.text('December 2026'), findsOneWidget);
    expect(find.text('Winner certificate'), findsOneWidget);

    await tester.tap(find.text('21'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Video for 21 Dec 2026'), findsOneWidget);
    expect(find.textContaining('my_asana.mp4'), findsOneWidget);
  });

  testWidgets('challenge not started shows only the start action', (
    tester,
  ) async {
    await _pump(tester, _session(asana: false, started: false));
    expect(find.text('Start today'), findsOneWidget);
    expect(find.text('December 2026'), findsNothing);
  });

  testWidgets('count challenge shows the ranking with period tabs', (
    tester,
  ) async {
    await _pump(tester, _session(asana: false, type: 'COUNT'));
    expect(find.text('Log today\'s count'), findsOneWidget);
    expect(find.text('Top participants'), findsOneWidget);
    await tester.tap(find.text('This week'));
    await tester.pump();
    expect(find.text('No counts logged this week yet.'), findsOneWidget);
  });
}
