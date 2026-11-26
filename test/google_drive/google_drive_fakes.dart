import 'dart:async';

import 'package:yoga_champ/core/utils/google_identity/google_code_client.dart';
import 'package:yoga_champ/data/models/api_response.dart';
import 'package:yoga_champ/data/models/google_drive_models.dart';
import 'package:yoga_champ/data/repositories/google_drive_api.dart';

ApiResponse<T> ok<T>(T data) => ApiResponse<T>(success: true, data: data, statusCode: 200);

ApiResponse<T> apiError<T>(String code, String message) =>
    ApiResponse<T>(success: false, message: message, errorCode: code, statusCode: 400);

GoogleDriveConnectionInfo account(int id, String email, {String status = 'ACTIVE', int competitions = 0}) =>
    GoogleDriveConnectionInfo(id: id, accountEmail: email, status: status, competitionCount: competitions);

GoogleDriveStatus driveStatus({
  required GoogleDriveScenario scenario,
  List<GoogleDriveConnectionInfo> connections = const [],
  GoogleDriveAssignmentInfo? assignment,
  int? competitionId = 12,
  bool platformReady = true,
  bool clientConfigured = true,
}) {
  return GoogleDriveStatus(
    platformReady: platformReady,
    platformMessage: platformReady ? null : 'Google Drive connection is not available: the server could not create its encryption key.',
    oauthClientConfigured: clientConfigured,
    clientId: platformReady ? 'client.apps.googleusercontent.com' : null,
    competitionId: competitionId,
    competitionFolderName: competitionId == null ? null : 'UTURES+ - COMP012',
    scenario: scenario,
    assignment: assignment,
    connections: connections,
  );
}

/// Records calls; each response can be replaced per test.
class FakeDriveRepository implements GoogleDriveApi {
  FakeDriveRepository(this.statusValue);

  GoogleDriveStatus statusValue;
  final List<String> calls = [];

  ApiResponse<GoogleDriveConnectionInfo> Function(String state, String code) onExchange =
      (state, code) => ok(account(7, 'new@gmail.com'));
  ApiResponse<GoogleDriveConnectionInfo> Function(int id)? onVerify;
  Completer<void>? holdVerify;
  ApiResponse<GoogleDriveAssignmentInfo> Function(int competition, int connection)? onFolder;
  ApiResponse<GoogleDriveConnectionInfo> Function(int id, bool confirm)? onDisconnect;

  @override
  Future<ApiResponse<GoogleDriveStatus>> status({int? competitionId}) async {
    calls.add('status:$competitionId');
    return ok(statusValue);
  }

  @override
  Future<ApiResponse<GoogleOAuthSessionInfo>> startSession({int? competitionId, int? reconnectConnectionId}) async {
    calls.add('session:$competitionId:$reconnectConnectionId');
    return ok(GoogleOAuthSessionInfo(
      state: 'state-1',
      clientId: 'client.apps.googleusercontent.com',
      scope: 'https://www.googleapis.com/auth/drive.file',
      expiresAt: DateTime.now().add(const Duration(minutes: 10)),
    ));
  }

  @override
  Future<ApiResponse<GoogleDriveConnectionInfo>> exchange({required String state, required String code}) async {
    calls.add('exchange:$state:$code');
    return onExchange(state, code);
  }

  @override
  Future<ApiResponse<GoogleDriveConnectionInfo>> verify({required int connectionId, int? competitionId}) async {
    calls.add('verify:$connectionId');
    if (holdVerify != null) await holdVerify!.future;
    final handler = onVerify;
    if (handler != null) return handler(connectionId);
    return ok(GoogleDriveConnectionInfo(id: connectionId, accountEmail: 'user$connectionId@gmail.com'));
  }

  @override
  Future<ApiResponse<GoogleDriveAssignmentInfo>> prepareFolder({required int competitionId, required int connectionId}) async {
    calls.add('folder:$competitionId:$connectionId');
    final handler = onFolder;
    if (handler != null) return handler(competitionId, connectionId);
    return ok(GoogleDriveAssignmentInfo(
        connectionId: connectionId, folderName: 'UTURES+ - COMP012', active: false));
  }

  @override
  Future<ApiResponse<GoogleDriveAssignmentInfo>> assign({required int competitionId, required int connectionId}) async {
    calls.add('assign:$competitionId:$connectionId');
    return ok(GoogleDriveAssignmentInfo(
      connectionId: connectionId,
      accountEmail: 'user$connectionId@gmail.com',
      folderName: 'UTURES+ - COMP012',
      folderUrl: 'https://drive.google.com/drive/folders/f1',
    ));
  }

  String? savedClientId;

  @override
  Future<ApiResponse<GoogleDriveStatus>> saveOAuthClient({
    required String clientId,
    String clientSecret = '',
    int? competitionId,
  }) async {
    calls.add('saveClient:$clientId');
    savedClientId = clientId;
    statusValue = GoogleDriveStatus(
      platformReady: true,
      oauthClientConfigured: true,
      clientId: clientId,
      competitionId: statusValue.competitionId,
      competitionFolderName: statusValue.competitionFolderName,
      scenario: statusValue.scenario,
      connections: statusValue.connections,
    );
    return ok(statusValue);
  }

  @override
  Future<ApiResponse<GoogleDriveStatus>> unassign({required int competitionId}) async {
    calls.add('unassign:$competitionId');
    return ok(statusValue);
  }

  @override
  Future<ApiResponse<GoogleDriveConnectionInfo>> disconnect({required int connectionId, bool confirmVideoAccessLoss = false}) async {
    calls.add('disconnect:$connectionId:$confirmVideoAccessLoss');
    final handler = onDisconnect;
    if (handler != null) return handler(connectionId, confirmVideoAccessLoss);
    return ok(account(connectionId, 'x@gmail.com', status: 'DISCONNECTED'));
  }
}

/// Stands in for Google Identity Services: tests decide what the popup returns.
class FakeCodeClients implements GoogleCodeClientFactory {
  FakeCodeClients({this.supported = true});

  final bool supported;
  int requests = 0;
  String? lastState;
  String? lastLoginHint;
  void Function(GoogleCodeResponse)? _onResponse;
  void Function(GoogleCodeErrorKind)? _onError;

  @override
  bool get isSupported => supported;

  @override
  Future<void> load() async {}

  @override
  GoogleCodePopup create({
    required String clientId,
    required String scope,
    required String state,
    String? loginHint,
    required void Function(GoogleCodeResponse response) onResponse,
    required void Function(GoogleCodeErrorKind kind) onError,
  }) {
    lastState = state;
    lastLoginHint = loginHint;
    _onResponse = onResponse;
    _onError = onError;
    return _FakePopup(this);
  }

  void approve({String code = 'auth-code', String? state}) =>
      _onResponse!(GoogleCodeResponse(code: code, state: state ?? lastState, scope: 'drive.file'));

  void deny() => _onResponse!(const GoogleCodeResponse(error: 'access_denied'));

  void popupError(GoogleCodeErrorKind kind) => _onError!(kind);
}

class _FakePopup implements GoogleCodePopup {
  _FakePopup(this.factory);

  final FakeCodeClients factory;

  @override
  void requestCode() => factory.requests++;
}
