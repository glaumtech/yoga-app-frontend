import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yoga_champ/core/utils/google_identity/google_code_client.dart';
import 'package:yoga_champ/data/models/google_drive_models.dart';
import 'package:yoga_champ/presentation/screens/competitions/widgets/google_drive_connect_flow.dart';

import 'google_drive_fakes.dart';

void main() {
  late FakeCodeClients google;

  setUp(() => google = FakeCodeClients());

  GoogleDriveConnectFlow flowFor(FakeDriveRepository repo, {int? competitionId = 12}) =>
      GoogleDriveConnectFlow(repository: repo, codeClients: google, competitionId: competitionId);

  test('no connections: prepares the Google popup before the click (scenario C)', () async {
    final repo = FakeDriveRepository(driveStatus(scenario: GoogleDriveScenario.noConnections));
    final flow = flowFor(repo);

    await flow.start();

    expect(flow.phase, DriveFlowPhase.connectNew);
    expect(flow.popupReady, isTrue);
    expect(repo.calls, ['status:12', 'session:12:null']);
    expect(google.requests, 0);
  });

  test('new account: each step completes only after the backend confirms it', () async {
    final repo = FakeDriveRepository(driveStatus(scenario: GoogleDriveScenario.noConnections));
    final flow = flowFor(repo);
    await flow.start();
    repo.holdVerify = Completer<void>();

    flow.continueWithGoogle();
    expect(google.requests, 1, reason: 'popup opened synchronously from the click');
    google.approve();
    await pumpEventQueue();

    expect(flow.phase, DriveFlowPhase.inProgress);
    expect(flow.steps[DriveStep.connectAccount], DriveStepState.done);
    expect(flow.steps[DriveStep.verifyDrive], DriveStepState.active);
    expect(flow.steps[DriveStep.createFolder], DriveStepState.pending);
    expect(flow.steps[DriveStep.complete], DriveStepState.pending);

    repo.holdVerify!.complete();
    await pumpEventQueue();

    expect(flow.phase, DriveFlowPhase.success);
    expect(flow.steps.values, everyElement(DriveStepState.done));
    expect(repo.calls, containsAllInOrder(['exchange:state-1:auth-code', 'verify:7', 'folder:12:7', 'assign:12:7']));
    expect(flow.result!.assignment!.folderName, 'UTURES+ - COMP012');
    expect(flow.result!.pendingUntilSave, isFalse);
  });

  test('existing organizer Drive is offered and reused without Google authorization (scenario B)', () async {
    final repo = FakeDriveRepository(driveStatus(
      scenario: GoogleDriveScenario.organizerHasConnections,
      connections: [account(3, 'first@gmail.com', competitions: 2), account(4, 'second@gmail.com')],
    ));
    final flow = flowFor(repo);
    await flow.start();

    expect(flow.phase, DriveFlowPhase.chooseExisting);
    expect(flow.selectedConnectionId, 3);
    flow.selectConnection(4);
    await flow.useSelected();

    expect(flow.phase, DriveFlowPhase.success);
    expect(flow.steps[DriveStep.connectAccount], DriveStepState.skipped);
    expect(repo.calls.where((c) => c.startsWith('session') || c.startsWith('exchange')), isEmpty);
    expect(repo.calls, containsAllInOrder(['verify:4', 'folder:12:4', 'assign:12:4']));
    expect(google.requests, 0);
  });

  test('connect another Google Drive opens a fresh popup with account selection', () async {
    final repo = FakeDriveRepository(driveStatus(
      scenario: GoogleDriveScenario.organizerHasConnections,
      connections: [account(3, 'first@gmail.com')],
    ));
    final flow = flowFor(repo);
    await flow.start();

    await flow.showConnectNew();
    expect(flow.phase, DriveFlowPhase.connectNew);
    flow.continueWithGoogle();
    google.approve();
    await pumpEventQueue();

    expect(repo.calls, contains('exchange:state-1:auth-code'));
    expect(flow.result!.connection.id, 7);
    expect(repo.calls.where((c) => c.startsWith('disconnect')), isEmpty,
        reason: 'previously connected accounts are never disconnected');
  });

  test('competition with a Drive shows the existing connection (scenario A)', () async {
    final repo = FakeDriveRepository(driveStatus(
      scenario: GoogleDriveScenario.assigned,
      connections: [account(3, 'first@gmail.com')],
      assignment: const GoogleDriveAssignmentInfo(connectionId: 3, accountEmail: 'first@gmail.com'),
    ));
    final flow = flowFor(repo);
    await flow.start();
    expect(flow.phase, DriveFlowPhase.alreadyConnected);
    expect(repo.calls, ['status:12']);
  });

  test('closing the Google window lets the user retry', () async {
    final repo = FakeDriveRepository(driveStatus(scenario: GoogleDriveScenario.noConnections));
    final flow = flowFor(repo);
    await flow.start();
    flow.continueWithGoogle();
    google.popupError(GoogleCodeErrorKind.popupClosed);

    expect(flow.phase, DriveFlowPhase.connectNew);
    expect(flow.errorCode, 'POPUP_CLOSED');
    expect(flow.notice, contains('closed'));
    expect(flow.popupReady, isTrue);
    expect(repo.calls.where((c) => c.startsWith('exchange')), isEmpty);
  });

  test('blocked popup and denied permission give actionable messages', () async {
    final repo = FakeDriveRepository(driveStatus(scenario: GoogleDriveScenario.noConnections));
    final flow = flowFor(repo);
    await flow.start();

    flow.continueWithGoogle();
    google.popupError(GoogleCodeErrorKind.popupBlocked);
    expect(flow.notice, contains('Allow pop-ups'));

    flow.continueWithGoogle();
    google.deny();
    expect(flow.notice, contains('choose Allow'));
    expect(flow.phase, DriveFlowPhase.connectNew);
  });

  test('a response for another state is ignored', () async {
    final repo = FakeDriveRepository(driveStatus(scenario: GoogleDriveScenario.noConnections));
    final flow = flowFor(repo);
    await flow.start();
    flow.continueWithGoogle();
    google.approve(state: 'forged');
    await pumpEventQueue();
    expect(repo.calls.where((c) => c.startsWith('exchange')), isEmpty);
  });

  test('create mode defers folder creation to the competition save', () async {
    final repo = FakeDriveRepository(driveStatus(scenario: GoogleDriveScenario.noConnections, competitionId: null));
    final flow = flowFor(repo, competitionId: null);
    await flow.start();
    flow.continueWithGoogle();
    google.approve();
    await pumpEventQueue();

    expect(flow.phase, DriveFlowPhase.success);
    expect(flow.steps[DriveStep.verifyDrive], DriveStepState.done);
    expect(flow.steps[DriveStep.createFolder], DriveStepState.deferred);
    expect(flow.steps[DriveStep.complete], DriveStepState.deferred);
    expect(flow.result!.pendingUntilSave, isTrue);
    expect(repo.calls.where((c) => c.startsWith('folder') || c.startsWith('assign')), isEmpty);
  });

  test('revoked token fails verification and offers reconnect', () async {
    final repo = FakeDriveRepository(driveStatus(
      scenario: GoogleDriveScenario.organizerHasConnections,
      connections: [account(3, 'first@gmail.com')],
    ));
    repo.onVerify = (_) => apiError('REAUTH_REQUIRED', 'Google no longer accepts this Drive connection.');
    final flow = flowFor(repo);
    await flow.start();
    await flow.useSelected();

    expect(flow.phase, DriveFlowPhase.error);
    expect(flow.steps[DriveStep.verifyDrive], DriveStepState.failed);
    expect(flow.steps[DriveStep.createFolder], DriveStepState.pending);
    expect(flow.errorMessage, contains('no longer accepts'));

    await flow.retry();
    expect(flow.phase, DriveFlowPhase.connectNew);
    expect(repo.calls.last, 'session:12:3');
  });

  test('folder failure can be retried without signing in again', () async {
    final repo = FakeDriveRepository(driveStatus(scenario: GoogleDriveScenario.noConnections));
    var attempts = 0;
    repo.onFolder = (competition, connection) {
      attempts++;
      return attempts == 1
          ? apiError('FOLDER_FAILED', 'The competition folder could not be created in Google Drive. Try again.')
          : ok(GoogleDriveAssignmentInfo(connectionId: connection, folderName: 'UTURES+ - COMP012'));
    };
    final flow = flowFor(repo);
    await flow.start();
    flow.continueWithGoogle();
    google.approve();
    await pumpEventQueue();
    expect(flow.phase, DriveFlowPhase.error);
    expect(flow.steps[DriveStep.connectAccount], DriveStepState.done);

    await flow.retry();
    expect(flow.phase, DriveFlowPhase.success);
    expect(repo.calls.where((c) => c.startsWith('exchange')).length, 1);
  });

  test('platform not configured shows the admin message', () async {
    final repo = FakeDriveRepository(driveStatus(scenario: GoogleDriveScenario.noConnections, platformReady: false));
    final flow = flowFor(repo);
    await flow.start();
    expect(flow.phase, DriveFlowPhase.unavailable);
    expect(repo.calls, ['status:12']);
  });

  test('disconnecting an account with videos asks for confirmation', () async {
    final repo = FakeDriveRepository(driveStatus(
      scenario: GoogleDriveScenario.organizerHasConnections,
      connections: [account(3, 'first@gmail.com')],
    ));
    repo.onDisconnect = (id, confirm) => confirm
        ? ok(account(id, 'first@gmail.com', status: 'DISCONNECTED'))
        : apiError('CONFIRM_REQUIRED', '4 uploaded videos are stored in the Google Drive of first@gmail.com.');
    final flow = flowFor(repo);
    await flow.start();

    final first = await flow.disconnectAccount(3);
    expect(first.success, isFalse);
    expect(first.needsConfirmation, isTrue);
    final second = await flow.disconnectAccount(3, confirm: true);
    expect(second.success, isTrue);
  });

  test('friendly errors never surface raw exceptions', () {
    expect(friendlyDriveError(null, 'An error occurred: SocketException'), isNot(contains('SocketException')));
    expect(friendlyDriveError('NETWORK', null), contains('internet'));
    expect(friendlyDriveError('ACCESS_DENIED', 'You do not have access.'), 'You do not have access.');
  });

  test('first connection of an organizer asks for its Google client once, then opens Google', () async {
    final repo = FakeDriveRepository(
        driveStatus(scenario: GoogleDriveScenario.noConnections, clientConfigured: false));
    final flow = flowFor(repo);
    await flow.start();
    expect(flow.phase, DriveFlowPhase.setupClient);
    expect(repo.calls.where((c) => c.startsWith('session')), isEmpty);

    await flow.saveClient(' 123456789012-abcdef.apps.googleusercontent.com ', ' GOCSPX-x ');

    expect(repo.savedClientId, '123456789012-abcdef.apps.googleusercontent.com');
    expect(flow.phase, DriveFlowPhase.connectNew);
    expect(flow.popupReady, isTrue);
  });

  test('organizer with a saved client goes straight to Google', () async {
    final repo = FakeDriveRepository(driveStatus(scenario: GoogleDriveScenario.noConnections));
    final flow = flowFor(repo);
    await flow.start();
    expect(flow.phase, DriveFlowPhase.connectNew);
    expect(repo.calls.where((c) => c.startsWith('saveClient')), isEmpty);
  });
}
