import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_champ/data/models/google_drive_models.dart';
import 'package:yoga_champ/presentation/screens/competitions/widgets/google_drive_connect_dialog.dart';
import 'package:yoga_champ/presentation/screens/competitions/widgets/google_drive_connect_flow.dart';

import 'google_drive_fakes.dart';

void main() {
  Future<(FakeDriveRepository, FakeCodeClients)> pumpDialog(
    WidgetTester tester,
    GoogleDriveStatus status, {
    Size size = const Size(1280, 900),
    int? competitionId = 12,
    GoogleDriveDialogEntry entry = GoogleDriveDialogEntry.connect,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repo = FakeDriveRepository(status);
    final google = FakeCodeClients();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: GoogleDriveConnectDialog(
          entry: entry,
          flow: GoogleDriveConnectFlow(repository: repo, codeClients: google, competitionId: competitionId),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return (repo, google);
  }

  testWidgets('new simplified modal asks for nothing but Google authorization', (tester) async {
    await pumpDialog(tester, driveStatus(scenario: GoogleDriveScenario.noConnections));

    expect(find.text('Connect Google Drive'), findsOneWidget);
    expect(find.text("Securely connect your Google account to store and manage this competition's videos."),
        findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    for (final removed in ['Folder name', 'OAuth client ID', 'OAuth client secret', 'Redirect URI', 'Refresh token']) {
      expect(find.textContaining(removed), findsNothing, reason: '$removed must not be asked');
    }
  });

  testWidgets('Continue with Google opens the popup and shows real progress', (tester) async {
    final (repo, google) = await pumpDialog(tester, driveStatus(scenario: GoogleDriveScenario.noConnections));

    await tester.tap(find.byKey(const ValueKey('continue-with-google')));
    await tester.pump();
    expect(google.requests, 1);

    google.approve();
    await tester.pumpAndSettle();

    for (final step in [
      'Connecting Google Account',
      'Verifying Google Drive',
      'Creating Competition Folder',
      'Completing Connection',
    ]) {
      expect(find.text(step), findsOneWidget);
    }
    expect(find.text('Google Drive connected'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(repo.calls, contains('assign:12:7'));
  });

  testWidgets('existing organizer Drive: reuse or connect another (scenario B)', (tester) async {
    final (repo, _) = await pumpDialog(
      tester,
      driveStatus(
        scenario: GoogleDriveScenario.organizerHasConnections,
        connections: [account(3, 'first@gmail.com'), account(4, 'second@gmail.com')],
      ),
    );

    expect(find.text('Google Drive Already Connected'), findsOneWidget);
    expect(find.textContaining('Would you like to use the same Google Drive for this competition?'), findsOneWidget);
    expect(find.text('first@gmail.com'), findsOneWidget);
    expect(find.text('second@gmail.com'), findsOneWidget);
    expect(find.text('Use Existing Google Drive'), findsOneWidget);
    expect(find.text('Connect Another Google Drive'), findsOneWidget);

    await tester.tap(find.text('second@gmail.com'));
    await tester.pump();
    await tester.tap(find.text('Use Existing Google Drive'));
    await tester.pumpAndSettle();

    expect(repo.calls, containsAllInOrder(['verify:4', 'folder:12:4', 'assign:12:4']));
    expect(find.text('Google Drive connected'), findsOneWidget);
  });

  testWidgets('competition already connected (scenario A)', (tester) async {
    await pumpDialog(
      tester,
      driveStatus(
        scenario: GoogleDriveScenario.assigned,
        connections: [account(3, 'first@gmail.com')],
        assignment: const GoogleDriveAssignmentInfo(
          connectionId: 3,
          accountEmail: 'first@gmail.com',
          folderName: 'UTURES+ - COMP012',
          folderUrl: 'https://drive.google.com/drive/folders/f1',
        ),
      ),
    );

    expect(find.text('Google Drive is already connected for this competition.'), findsOneWidget);
    expect(find.text('first@gmail.com'), findsOneWidget);
    expect(find.text('UTURES+ - COMP012'), findsOneWidget);
    expect(find.text('Manage Connection'), findsOneWidget);
    expect(find.text('Reconnect'), findsOneWidget);

    await tester.tap(find.text('Manage Connection'));
    await tester.pumpAndSettle();
    expect(find.text('Manage Google Drive'), findsOneWidget);
  });

  testWidgets('cancelled authorization keeps the dialog open with a retry hint', (tester) async {
    final (_, google) = await pumpDialog(tester, driveStatus(scenario: GoogleDriveScenario.noConnections));
    await tester.tap(find.byKey(const ValueKey('continue-with-google')));
    await tester.pump();
    google.deny();
    await tester.pumpAndSettle();

    expect(find.textContaining('choose Allow'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
  });

  testWidgets('Google sign-in can be changed before any account is connected', (tester) async {
    await pumpDialog(tester, driveStatus(scenario: GoogleDriveScenario.noConnections));
    await tester.tap(find.text('Change Google sign-in'));
    await tester.pumpAndSettle();

    expect(find.text('Set up Google sign-in'), findsOneWidget);
    expect(find.byKey(const ValueKey('oauth-client-id')), findsOneWidget);
  });

  testWidgets('backend errors are shown with a retry action', (tester) async {
    final status = driveStatus(
      scenario: GoogleDriveScenario.organizerHasConnections,
      connections: [account(3, 'first@gmail.com')],
    );
    final repo = FakeDriveRepository(status)
      ..onVerify = (_) => apiError('DRIVE_API_DISABLED', 'The Google Drive API is not enabled.');
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: GoogleDriveConnectDialog(
          flow: GoogleDriveConnectFlow(repository: repo, codeClients: FakeCodeClients(), competitionId: 12),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use Existing Google Drive'));
    await tester.pumpAndSettle();

    expect(find.text('Google Drive was not connected'), findsOneWidget);
    expect(find.text('The Google Drive API is not enabled.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('server problem is explained instead of opening Google', (tester) async {
    await pumpDialog(tester, driveStatus(scenario: GoogleDriveScenario.noConnections, platformReady: false));
    expect(find.textContaining('encryption key'), findsOneWidget);
    expect(find.text('Continue with Google'), findsNothing);
  });

  testWidgets('first time: organizer saves Google sign-in once, then continues with Google', (tester) async {
    final (repo, _) = await pumpDialog(
        tester, driveStatus(scenario: GoogleDriveScenario.noConnections, clientConfigured: false));
    expect(find.text('Set up Google sign-in'), findsOneWidget);
    expect(find.text('Enable Drive API'), findsOneWidget);
    expect(find.text('Create client'), findsOneWidget);

    FilledButton connectButton() =>
        tester.widget<FilledButton>(find.byKey(const ValueKey('save-oauth-client')));
    expect(connectButton().onPressed, isNull, reason: 'Connect stays disabled until details are filled');

    await tester.enterText(find.byKey(const ValueKey('oauth-client-id')), 'not-a-client-id');
    await tester.pump();
    expect(find.textContaining('ends with .apps.googleusercontent.com'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('oauth-client-id')), '123456789012-abcdef.apps.googleusercontent.com');
    await tester.pump();
    expect(connectButton().onPressed, isNull);
    await tester.enterText(find.byKey(const ValueKey('oauth-client-secret')), 'GOCSPX-secret');
    await tester.pump();
    expect(connectButton().onPressed, isNotNull);

    await tester.ensureVisible(find.byKey(const ValueKey('save-oauth-client')));
    await tester.tap(find.byKey(const ValueKey('save-oauth-client')));
    await tester.pumpAndSettle();

    expect(repo.savedClientId, '123456789012-abcdef.apps.googleusercontent.com');
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Connect Google Drive'), findsOneWidget);
  });

  testWidgets('pasting the downloaded client JSON fills client ID and secret', (tester) async {
    await pumpDialog(tester, driveStatus(scenario: GoogleDriveScenario.noConnections, clientConfigured: false));

    await tester.enterText(
      find.byKey(const ValueKey('oauth-client-id')),
      '{"web":{"client_id":"123456789012-abcdef.apps.googleusercontent.com",'
          '"project_id":"p","client_secret":"GOCSPX-fromjson"}}',
    );
    await tester.pump();

    final id = tester.widget<TextFormField>(find.byKey(const ValueKey('oauth-client-id'))).controller!.text;
    final secret = tester.widget<TextFormField>(find.byKey(const ValueKey('oauth-client-secret'))).controller!.text;
    expect(id, '123456789012-abcdef.apps.googleusercontent.com');
    expect(secret, 'GOCSPX-fromjson');
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('save-oauth-client'))).onPressed, isNotNull);
  });

  testWidgets('responsive: fits a small phone screen without overflow', (tester) async {
    await pumpDialog(
      tester,
      driveStatus(
        scenario: GoogleDriveScenario.organizerHasConnections,
        connections: [account(3, 'a-very-long-organizer-address@example-school.org', competitions: 3)],
      ),
      size: const Size(340, 640),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Use Existing Google Drive'), findsOneWidget);
  });
}
