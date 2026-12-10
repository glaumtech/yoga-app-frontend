import '../../core/constants/app_constants.dart';
import '../../services/api_service.dart';
import '../models/api_response.dart';
import '../models/google_drive_models.dart';
import 'google_drive_api.dart';

/// Calls `/api/google-drive/*` with the app's JWT (added by [APIService]).
/// Every change sends `X-Requested-With`, which the backend requires.
class GoogleDriveRepository implements GoogleDriveApi {
  GoogleDriveRepository({APIService? apiService})
      : _api = apiService ?? APIService();

  final APIService _api;

  static Map<String, String> get _ajaxHeaders => {
        'Content-Type': 'application/json',
        'X-Requested-With': 'XMLHttpRequest',
      };

  static Map<String, dynamic> _map(dynamic json) => json is Map<String, dynamic>
      ? json
      : Map<String, dynamic>.from(json as Map);

  @override
  Future<ApiResponse<GoogleDriveStatus>> status({int? competitionId}) {
    final query = competitionId != null && competitionId > 0
        ? '?competitionId=$competitionId'
        : '';
    return _api.getResponse<GoogleDriveStatus>(
      url: '${EndPoints.googleDriveStatus}$query',
      apiType: APIType.aGet,
      fromJson: (json) => GoogleDriveStatus.fromJson(_map(json)),
    );
  }

  @override
  Future<ApiResponse<GoogleOAuthSessionInfo>> startSession({
    int? competitionId,
    int? reconnectConnectionId,
  }) {
    return _api.getResponse<GoogleOAuthSessionInfo>(
      url: EndPoints.googleDriveOAuthSession,
      apiType: APIType.aPost,
      header: _ajaxHeaders,
      body: {
        if (competitionId != null && competitionId > 0) 'competitionId': competitionId,
        if (reconnectConnectionId != null) 'reconnectConnectionId': reconnectConnectionId,
      },
      fromJson: (json) => GoogleOAuthSessionInfo.fromJson(_map(json)),
    );
  }

  /// Step 1: sends the popup's authorization code to the backend.
  @override
  Future<ApiResponse<GoogleDriveConnectionInfo>> exchange({
    required String state,
    required String code,
  }) {
    return _api.getResponse<GoogleDriveConnectionInfo>(
      url: EndPoints.googleDriveOAuthExchange,
      apiType: APIType.aPost,
      header: _ajaxHeaders,
      body: {'state': state, 'code': code},
      fromJson: (json) {
        final data = _map(json);
        return GoogleDriveConnectionInfo.fromJson(_map(data['connection']));
      },
    );
  }

  /// Step 2.
  @override
  Future<ApiResponse<GoogleDriveConnectionInfo>> verify({
    required int connectionId,
    int? competitionId,
  }) {
    return _api.getResponse<GoogleDriveConnectionInfo>(
      url: EndPoints.googleDriveVerifyConnection(connectionId),
      apiType: APIType.aPost,
      header: _ajaxHeaders,
      body: {if (competitionId != null) 'competitionId': competitionId},
      fromJson: (json) => GoogleDriveConnectionInfo.fromJson(_map(json)),
    );
  }

  /// Step 3.
  @override
  Future<ApiResponse<GoogleDriveAssignmentInfo>> prepareFolder({
    required int competitionId,
    required int connectionId,
  }) {
    return _api.getResponse<GoogleDriveAssignmentInfo>(
      url: EndPoints.googleDriveCompetitionFolder(competitionId),
      apiType: APIType.aPost,
      header: _ajaxHeaders,
      body: {'connectionId': connectionId},
      fromJson: (json) => GoogleDriveAssignmentInfo.fromJson(_map(json)),
    );
  }

  /// Step 4.
  @override
  Future<ApiResponse<GoogleDriveAssignmentInfo>> assign({
    required int competitionId,
    required int connectionId,
  }) {
    return _api.getResponse<GoogleDriveAssignmentInfo>(
      url: EndPoints.googleDriveCompetitionAssignment(competitionId),
      apiType: APIType.aPut,
      header: _ajaxHeaders,
      body: {'connectionId': connectionId},
      fromJson: (json) => GoogleDriveAssignmentInfo.fromJson(_map(json)),
    );
  }

  /// Stops Drive uploads for the competition (uploaded videos stay playable).
  @override
  Future<ApiResponse<GoogleDriveStatus>> unassign({required int competitionId}) {
    return _api.getResponse<GoogleDriveStatus>(
      url: EndPoints.googleDriveCompetitionAssignment(competitionId),
      apiType: APIType.aDelete,
      header: _ajaxHeaders,
      fromJson: (json) => GoogleDriveStatus.fromJson(_map(json)),
    );
  }

  /// Disconnects (and revokes) an organizer Google account.
  @override
  Future<ApiResponse<GoogleDriveConnectionInfo>> disconnect({
    required int connectionId,
    bool confirmVideoAccessLoss = false,
  }) {
    final query = confirmVideoAccessLoss ? '?confirmVideoAccessLoss=true' : '';
    return _api.getResponse<GoogleDriveConnectionInfo>(
      url: '${EndPoints.googleDriveConnection(connectionId)}$query',
      apiType: APIType.aDelete,
      header: _ajaxHeaders,
      fromJson: (json) => GoogleDriveConnectionInfo.fromJson(_map(json)),
    );
  }

  @override
  Future<ApiResponse<GoogleDriveStatus>> saveOAuthClient({
    required String clientId,
    String clientSecret = '',
    int? competitionId,
  }) {
    final query = competitionId != null && competitionId > 0 ? '?competitionId=$competitionId' : '';
    return _api.getResponse<GoogleDriveStatus>(
      url: '${EndPoints.googleDriveOAuthClient}$query',
      apiType: APIType.aPut,
      header: _ajaxHeaders,
      body: {
        'clientId': clientId,
        if (clientSecret.isNotEmpty) 'clientSecret': clientSecret,
      },
      fromJson: (json) => GoogleDriveStatus.fromJson(_map(json)),
    );
  }
}
