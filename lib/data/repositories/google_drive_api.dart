import '../models/api_response.dart';
import '../models/google_drive_models.dart';

/// Google Drive connection API used by the Connect Google Drive flow.
/// Implemented by `GoogleDriveRepository`; kept separate so the flow and
/// dialog do not depend on the app-wide HTTP/session stack (and can be tested).
abstract class GoogleDriveApi {
  Future<ApiResponse<GoogleDriveStatus>> status({int? competitionId});

  Future<ApiResponse<GoogleOAuthSessionInfo>> startSession({
    int? competitionId,
    int? reconnectConnectionId,
  });

  Future<ApiResponse<GoogleDriveConnectionInfo>> exchange({
    required String state,
    required String code,
  });

  Future<ApiResponse<GoogleDriveConnectionInfo>> verify({
    required int connectionId,
    int? competitionId,
  });

  Future<ApiResponse<GoogleDriveAssignmentInfo>> prepareFolder({
    required int competitionId,
    required int connectionId,
  });

  Future<ApiResponse<GoogleDriveAssignmentInfo>> assign({
    required int competitionId,
    required int connectionId,
  });

  Future<ApiResponse<GoogleDriveStatus>> unassign({required int competitionId});

  /// Saves the organizer's own Google OAuth client (first Connect only).
  /// A blank [clientSecret] keeps the stored one for the same client ID.
  Future<ApiResponse<GoogleDriveStatus>> saveOAuthClient({
    required String clientId,
    String clientSecret = '',
    int? competitionId,
  });

  Future<ApiResponse<GoogleDriveConnectionInfo>> disconnect({
    required int connectionId,
    bool confirmVideoAccessLoss = false,
  });
}
