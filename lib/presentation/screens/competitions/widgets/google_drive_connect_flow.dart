import 'package:flutter/foundation.dart';

import '../../../../core/utils/google_identity/google_code_client.dart';
import '../../../../data/models/api_response.dart';
import '../../../../data/models/google_drive_models.dart';
import '../../../../data/repositories/google_drive_api.dart';

/// What the "Connect Google Drive" dialog is showing.
enum DriveFlowPhase {
  loading,

  /// The platform's Google integration is not ready (admin setup missing).
  unavailable,

  /// Scenario A: the competition already has a Drive.
  alreadyConnected,

  /// Scenario B (and "Manage"): pick one of the organizer's Drives or connect another.
  chooseExisting,

  /// First connection of the organizer: save its Google OAuth client once.
  setupClient,

  /// Scenario C / "Connect another": ready to open Google's popup.
  connectNew,

  /// Backend steps running.
  inProgress,
  success,
  error,
}

enum DriveStep { connectAccount, verifyDrive, createFolder, complete }

enum DriveStepState {
  pending,
  active,
  done,
  failed,

  /// Not needed (e.g. re-using an already authorized account).
  skipped,

  /// Runs when the new competition is saved.
  deferred,
}

/// Outcome handed back to the competition form.
class DriveFlowResult {
  final GoogleDriveConnectionInfo connection;

  /// Set when the competition (edit mode) was assigned.
  final GoogleDriveAssignmentInfo? assignment;

  /// True in create mode: the folder is created and assigned on save.
  bool get pendingUntilSave => assignment == null;

  const DriveFlowResult({required this.connection, this.assignment});
}

/// Drives the one-click flow against the backend. Each step is only marked
/// done when its API call succeeded.
class GoogleDriveConnectFlow extends ChangeNotifier {
  GoogleDriveConnectFlow({
    required GoogleDriveApi repository,
    required GoogleCodeClientFactory codeClients,
    this.competitionId,
  })  : _repository = repository,
        _codeClients = codeClients;

  final GoogleDriveApi _repository;
  final GoogleCodeClientFactory _codeClients;

  /// Null while a new competition is being created.
  final int? competitionId;

  DriveFlowPhase phase = DriveFlowPhase.loading;
  GoogleDriveStatus? status;
  final Map<DriveStep, DriveStepState> steps = {
    for (final s in DriveStep.values) s: DriveStepState.pending,
  };
  final Map<DriveStep, String> stepDetails = {};

  String? errorMessage;
  String? errorCode;

  /// Shown above the Continue button (e.g. "the window was closed").
  String? notice;

  /// Selected connection in [DriveFlowPhase.chooseExisting].
  int? selectedConnectionId;

  /// Connection being re-authorized (login hint + account check on the server).
  int? reconnectConnectionId;

  /// Whether the user arrived at the chooser via "Manage connection".
  bool managing = false;

  bool preparingPopup = false;
  bool savingClient = false;
  GoogleCodePopup? _popup;
  GoogleOAuthSessionInfo? _session;
  DriveFlowResult? result;
  GoogleDriveConnectionInfo? _connection;
  bool _disposed = false;
  bool _awaitingGoogle = false;

  bool get isCreateMode => competitionId == null;
  bool get popupReady => _popup != null && !(_session?.isExpired ?? true);
  bool get googleSupported => _codeClients.isSupported;
  bool get awaitingGoogle => _awaitingGoogle;

  List<GoogleDriveConnectionInfo> get connections => status?.connections ?? const [];

  GoogleDriveConnectionInfo? get reconnectTarget {
    final id = reconnectConnectionId;
    if (id == null) return null;
    for (final c in connections) {
      if (c.id == id) return c;
    }
    return null;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _emit() {
    if (!_disposed) notifyListeners();
  }

  /// Loads the backend-resolved scenario for this organizer and competition.
  Future<void> start() async {
    phase = DriveFlowPhase.loading;
    _emit();
    final response = await _repository.status(competitionId: competitionId);
    if (!response.success || response.data == null) {
      _fail(null, response);
      return;
    }
    status = response.data!;
    if (!status!.platformReady) {
      phase = DriveFlowPhase.unavailable;
      _emit();
      return;
    }
    switch (status!.scenario) {
      case GoogleDriveScenario.assigned:
      case GoogleDriveScenario.legacy:
        phase = DriveFlowPhase.alreadyConnected;
        _emit();
      case GoogleDriveScenario.organizerHasConnections:
        if (status!.usableConnections.isNotEmpty) {
          _openChooser(manage: false);
        } else {
          await showConnectNew();
        }
      case GoogleDriveScenario.noConnections:
        await showConnectNew();
    }
  }

  void _openChooser({required bool manage}) {
    managing = manage;
    final usable = status?.usableConnections ?? const [];
    final assigned = status?.assignment?.connectionId;
    selectedConnectionId = assigned != null && usable.any((c) => c.id == assigned)
        ? assigned
        : (usable.isNotEmpty ? usable.first.id : null);
    phase = DriveFlowPhase.chooseExisting;
    _emit();
  }

  /// "Manage connection" from Scenario A.
  void manage() => _openChooser(manage: true);

  void selectConnection(int id) {
    selectedConnectionId = id;
    _emit();
  }

  /// Opens the one-time Google sign-in setup (also "Change Google sign-in").
  void showSetupClient() {
    phase = DriveFlowPhase.setupClient;
    notice = null;
    errorCode = null;
    _emit();
  }

  /// Saves the organizer's Google OAuth client, then continues to Google.
  Future<void> saveClient(String clientId, String clientSecret) async {
    if (savingClient) return;
    savingClient = true;
    notice = null;
    _emit();
    final response = await _repository.saveOAuthClient(
      clientId: clientId.trim(),
      clientSecret: clientSecret.trim(),
      competitionId: competitionId,
    );
    savingClient = false;
    if (!response.success || response.data == null) {
      notice = friendlyDriveError(response.errorCode, response.message);
      errorCode = response.errorCode;
      _emit();
      return;
    }
    status = response.data;
    await showConnectNew(reconnect: reconnectConnectionId);
  }

  /// Scenario C, "Connect another Google Drive", or "Reconnect".
  Future<void> showConnectNew({int? reconnect}) async {
    reconnectConnectionId = reconnect;
    if (status != null && !status!.oauthClientConfigured) {
      showSetupClient();
      return;
    }
    phase = DriveFlowPhase.connectNew;
    errorMessage = null;
    errorCode = null;
    notice = null;
    _resetSteps();
    _emit();
    await preparePopup();
  }

  /// Loads Google Identity Services and a one-time state *before* the click,
  /// so the click can open Google's popup synchronously (no popup blocker).
  Future<void> preparePopup() async {
    if (!_codeClients.isSupported) {
      notice = 'Connecting a new Google account needs the web app. Open the app '
          'in a browser to continue.';
      _emit();
      return;
    }
    preparingPopup = true;
    _popup = null;
    _emit();
    try {
      await _codeClients.load();
    } catch (_) {
      preparingPopup = false;
      notice = 'Google sign-in could not be loaded. Check your internet '
          'connection or ad blocker, then try again.';
      errorCode = 'GSI_LOAD_FAILED';
      _emit();
      return;
    }
    final response = await _repository.startSession(
      competitionId: competitionId,
      reconnectConnectionId: reconnectConnectionId,
    );
    preparingPopup = false;
    if (!response.success || response.data == null) {
      if (response.errorCode == 'OAUTH_CLIENT_REQUIRED') {
        showSetupClient();
        return;
      }
      _fail(null, response);
      return;
    }
    _session = response.data!;
    _popup = _codeClients.create(
      clientId: _session!.clientId,
      scope: _session!.scope,
      state: _session!.state,
      loginHint: _session!.loginHint,
      onResponse: _onGoogleResponse,
      onError: _onGoogleError,
    );
    _emit();
  }

  /// "Continue with Google". Call straight from the button's onPressed.
  void continueWithGoogle() {
    final popup = _popup;
    if (popup == null || (_session?.isExpired ?? true)) {
      notice = 'Getting Google ready… click Continue with Google again in a moment.';
      _emit();
      preparePopup();
      return;
    }
    notice = null;
    _awaitingGoogle = true;
    popup.requestCode(); // synchronous: keeps the user gesture
    _emit();
  }

  void _onGoogleError(GoogleCodeErrorKind kind) {
    _awaitingGoogle = false;
    switch (kind) {
      case GoogleCodeErrorKind.popupBlocked:
        notice = 'Your browser blocked the Google window. Allow pop-ups for this '
            'site, then click Continue with Google again.';
        errorCode = 'POPUP_BLOCKED';
      case GoogleCodeErrorKind.popupClosed:
        // Google's "Access blocked: ... has not completed the Google verification
        // process" page can only be closed, so it arrives here as popupClosed.
        notice = 'The Google window was closed before you finished. Click '
            'Continue with Google to try again.\n\n'
            'If Google said "Access blocked … has not completed the Google verification '
            'process": open Google Cloud Console > Google Auth Platform > Audience, click '
            '"Publish app" (status must be "In production"), then try again.';
        errorCode = 'POPUP_CLOSED';
      case GoogleCodeErrorKind.accessDenied:
        notice = 'Google access was not allowed. To store videos in Google Drive, '
            'click Continue with Google and choose Allow.';
        errorCode = 'ACCESS_DENIED';
      case GoogleCodeErrorKind.loadFailed:
        notice = 'Google sign-in could not be loaded. Check your internet '
            'connection, then try again.';
        errorCode = 'GSI_LOAD_FAILED';
        _popup = null;
      case GoogleCodeErrorKind.unsupported:
        notice = 'Connecting a new Google account needs the web app.';
        errorCode = 'UNSUPPORTED';
      case GoogleCodeErrorKind.unknown:
        notice = 'Google sign-in did not finish. Try again.';
        errorCode = 'UNKNOWN';
    }
    phase = DriveFlowPhase.connectNew;
    _emit();
  }

  void _onGoogleResponse(GoogleCodeResponse response) {
    _awaitingGoogle = false;
    final error = response.error;
    if (error != null) {
      _onGoogleError(error == 'access_denied'
          ? GoogleCodeErrorKind.accessDenied
          : GoogleCodeErrorKind.unknown);
      return;
    }
    final code = response.code;
    final session = _session;
    if (code == null || session == null || response.state != session.state) {
      notice = 'Google returned an unexpected response. Click Continue with Google again.';
      phase = DriveFlowPhase.connectNew;
      preparePopup();
      return;
    }
    _runSteps(code: code, state: session.state);
  }

  /// Scenario B "Use Existing Google Drive" (no Google authorization again).
  Future<void> useSelected() async {
    final id = selectedConnectionId;
    if (id == null) return;
    GoogleDriveConnectionInfo? chosen;
    for (final c in connections) {
      if (c.id == id) chosen = c;
    }
    if (chosen == null) return;
    await _runSteps(existing: chosen);
  }

  /// Retry from the failed step, or restart Google sign-in when needed.
  Future<void> retry() async {
    if (errorCode == 'REAUTH_REQUIRED' && _connection != null) {
      await showConnectNew(reconnect: _connection!.id);
      return;
    }
    final connection = _connection;
    if (connection == null || steps[DriveStep.connectAccount] == DriveStepState.failed) {
      await showConnectNew(reconnect: reconnectConnectionId);
      return;
    }
    await _runSteps(existing: connection, keepAccountStep: true);
  }

  Future<void> _runSteps({
    String? code,
    String? state,
    GoogleDriveConnectionInfo? existing,
    bool keepAccountStep = false,
  }) async {
    phase = DriveFlowPhase.inProgress;
    errorMessage = null;
    errorCode = null;
    notice = null;
    if (!keepAccountStep) _resetSteps();
    _emit();

    // Step 1: Connecting Google Account
    GoogleDriveConnectionInfo connection;
    if (code != null && state != null) {
      _set(DriveStep.connectAccount, DriveStepState.active);
      final response = await _repository.exchange(state: state, code: code);
      if (!response.success || response.data == null) {
        _popup = null; // the code and state are single-use
        _fail(DriveStep.connectAccount, response);
        return;
      }
      connection = response.data!;
      _set(DriveStep.connectAccount, DriveStepState.done, connection.accountEmail);
    } else {
      connection = existing!;
      if (!keepAccountStep) {
        _set(DriveStep.connectAccount, DriveStepState.skipped,
            'Using ${connection.accountEmail}');
      }
    }
    _connection = connection;

    // Step 2: Verifying Google Drive
    _set(DriveStep.verifyDrive, DriveStepState.active);
    final verified = await _repository.verify(
      connectionId: connection.id,
      competitionId: competitionId,
    );
    if (!verified.success || verified.data == null) {
      _fail(DriveStep.verifyDrive, verified);
      return;
    }
    connection = verified.data!;
    _connection = connection;
    _set(DriveStep.verifyDrive, DriveStepState.done, 'Drive access confirmed');

    final competition = competitionId;
    if (competition == null) {
      final folder = status?.competitionFolderName;
      _set(DriveStep.createFolder, DriveStepState.deferred,
          folder == null ? 'Created when you save the competition' : '"$folder" is created when you save');
      _set(DriveStep.complete, DriveStepState.deferred, 'Save the competition to finish');
      result = DriveFlowResult(connection: connection);
      phase = DriveFlowPhase.success;
      _emit();
      return;
    }

    // Step 3: Creating Competition Folder
    _set(DriveStep.createFolder, DriveStepState.active);
    final folder = await _repository.prepareFolder(
      competitionId: competition,
      connectionId: connection.id,
    );
    if (!folder.success || folder.data == null) {
      _fail(DriveStep.createFolder, folder);
      return;
    }
    _set(DriveStep.createFolder, DriveStepState.done, folder.data!.folderName ?? 'Folder ready');

    // Step 4: Completing Connection
    _set(DriveStep.complete, DriveStepState.active);
    final assigned = await _repository.assign(
      competitionId: competition,
      connectionId: connection.id,
    );
    if (!assigned.success || assigned.data == null) {
      _fail(DriveStep.complete, assigned);
      return;
    }
    _set(DriveStep.complete, DriveStepState.done, 'Connected to this competition');
    result = DriveFlowResult(connection: connection, assignment: assigned.data);
    phase = DriveFlowPhase.success;
    _emit();
  }

  /// Disconnects an organizer account (not used by any competition).
  /// Returns null on success, or the message to show.
  Future<DisconnectOutcome> disconnectAccount(int connectionId, {bool confirm = false}) async {
    final response = await _repository.disconnect(
      connectionId: connectionId,
      confirmVideoAccessLoss: confirm,
    );
    if (response.success) {
      final refreshed = await _repository.status(competitionId: competitionId);
      if (refreshed.success && refreshed.data != null) {
        status = refreshed.data;
        if (selectedConnectionId == connectionId) {
          final usable = status!.usableConnections;
          selectedConnectionId = usable.isNotEmpty ? usable.first.id : null;
        }
      }
      _emit();
      return const DisconnectOutcome.done();
    }
    return DisconnectOutcome.failed(
      friendlyDriveError(response.errorCode, response.message),
      needsConfirmation: response.errorCode == 'CONFIRM_REQUIRED',
    );
  }

  void _resetSteps() {
    for (final s in DriveStep.values) {
      steps[s] = DriveStepState.pending;
    }
    stepDetails.clear();
  }

  void _set(DriveStep step, DriveStepState state, [String? detail]) {
    steps[step] = state;
    if (detail != null) {
      stepDetails[step] = detail;
    } else {
      stepDetails.remove(step);
    }
    _emit();
  }

  void _fail(DriveStep? step, ApiResponse<dynamic> response) {
    if (step != null) _set(step, DriveStepState.failed);
    errorCode = response.errorCode ?? (response.statusCode == 0 ? 'NETWORK' : null);
    errorMessage = friendlyDriveError(errorCode, response.message);
    phase = DriveFlowPhase.error;
    _emit();
  }
}

class DisconnectOutcome {
  final bool success;
  final String? message;
  final bool needsConfirmation;

  const DisconnectOutcome.done()
      : success = true,
        message = null,
        needsConfirmation = false;

  const DisconnectOutcome.failed(this.message, {this.needsConfirmation = false})
      : success = false;
}

/// Organizer-friendly text for an API failure. Server messages are already
/// safe (no secrets, no stack traces); this only fills gaps.
String friendlyDriveError(String? code, String? serverMessage) {
  final message = (serverMessage ?? '').trim();
  switch (code) {
    case 'NETWORK':
      return message.isNotEmpty && !message.startsWith('An error occurred')
          ? message
          : 'Could not reach the server or Google. Check your internet connection and try again.';
    case 'PLATFORM_NOT_CONFIGURED':
      return message.isNotEmpty
          ? message
          : 'Google Drive is not set up for this platform yet. Contact the platform administrator.';
    default:
      if (message.isEmpty || message.startsWith('An error occurred')) {
        return 'Something went wrong while connecting Google Drive. Try again.';
      }
      return message;
  }
}
