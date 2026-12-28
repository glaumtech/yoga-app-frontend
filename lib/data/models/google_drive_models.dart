/// Google Drive connection data returned by `/api/google-drive/*`.
/// The API never returns tokens or secrets, so none are modelled here.
library;

DateTime? _date(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

int? _int(dynamic value) => value == null ? null : int.tryParse('$value');

String? _text(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}

/// What the existing "Connect Google Drive" button should do (resolved by
/// the backend for the current organizer and competition).
enum GoogleDriveScenario {
  /// The competition already has a Drive.
  assigned,

  /// Connected before the one-click upgrade (competition's own credentials).
  legacy,

  /// The organizer has connections, none used by this competition yet.
  organizerHasConnections,

  /// No connections: open the Google popup directly.
  noConnections;

  static GoogleDriveScenario parse(String? raw) {
    switch ((raw ?? '').toUpperCase()) {
      case 'ASSIGNED':
        return GoogleDriveScenario.assigned;
      case 'LEGACY':
        return GoogleDriveScenario.legacy;
      case 'ORGANIZER_HAS_CONNECTIONS':
        return GoogleDriveScenario.organizerHasConnections;
      default:
        return GoogleDriveScenario.noConnections;
    }
  }
}

/// One Google account the organizer connected.
class GoogleDriveConnectionInfo {
  final int id;
  final String accountEmail;
  final String? displayName;

  /// ACTIVE, REAUTH_REQUIRED or DISCONNECTED.
  final String status;
  final String? statusMessage;
  final String? rootFolderUrl;
  final DateTime? lastVerifiedAt;
  final int competitionCount;
  final bool assignedToThisCompetition;

  const GoogleDriveConnectionInfo({
    required this.id,
    required this.accountEmail,
    this.displayName,
    this.status = 'ACTIVE',
    this.statusMessage,
    this.rootFolderUrl,
    this.lastVerifiedAt,
    this.competitionCount = 0,
    this.assignedToThisCompetition = false,
  });

  bool get isActive => status == 'ACTIVE';
  bool get needsReconnect => status == 'REAUTH_REQUIRED';

  factory GoogleDriveConnectionInfo.fromJson(Map<String, dynamic> json) {
    return GoogleDriveConnectionInfo(
      id: _int(json['id']) ?? 0,
      accountEmail: _text(json['accountEmail']) ?? '',
      displayName: _text(json['displayName']),
      status: _text(json['status']) ?? 'ACTIVE',
      statusMessage: _text(json['statusMessage']),
      rootFolderUrl: _text(json['rootFolderUrl']),
      lastVerifiedAt: _date(json['lastVerifiedAt']),
      competitionCount: _int(json['competitionCount']) ?? 0,
      assignedToThisCompetition: json['assignedToThisCompetition'] == true,
    );
  }
}

/// The Drive and folder a competition stores its videos in.
class GoogleDriveAssignmentInfo {
  final int connectionId;
  final String? accountEmail;
  final String? displayName;
  final String? folderId;
  final String? folderName;
  final String? folderUrl;
  final String? connectionStatus;
  final String? statusMessage;
  final DateTime? assignedAt;
  final DateTime? lastVerifiedAt;
  final bool active;

  const GoogleDriveAssignmentInfo({
    required this.connectionId,
    this.accountEmail,
    this.displayName,
    this.folderId,
    this.folderName,
    this.folderUrl,
    this.connectionStatus,
    this.statusMessage,
    this.assignedAt,
    this.lastVerifiedAt,
    this.active = true,
  });

  bool get needsReconnect =>
      connectionStatus != null && connectionStatus != 'ACTIVE';

  factory GoogleDriveAssignmentInfo.fromJson(Map<String, dynamic> json) {
    return GoogleDriveAssignmentInfo(
      connectionId: _int(json['connectionId']) ?? 0,
      accountEmail: _text(json['accountEmail']),
      displayName: _text(json['displayName']),
      folderId: _text(json['folderId']),
      folderName: _text(json['folderName']),
      folderUrl: _text(json['folderUrl']),
      connectionStatus: _text(json['connectionStatus']),
      statusMessage: _text(json['statusMessage']),
      assignedAt: _date(json['assignedAt']),
      lastVerifiedAt: _date(json['lastVerifiedAt']),
      active: json['active'] != false,
    );
  }
}

/// Everything the Google Drive section needs, from `GET /api/google-drive/status`.
class GoogleDriveStatus {
  final bool platformReady;
  final String? platformMessage;

  /// True once the organizer saved its Google OAuth client (one-time setup).
  final bool oauthClientConfigured;
  final String? clientId;
  final String scope;
  final int? competitionId;
  final String? competitionFolderName;
  final String rootFolderName;
  final GoogleDriveScenario scenario;
  final GoogleDriveAssignmentInfo? assignment;
  final String? legacyAccountEmail;
  final String? legacyFolderUrl;

  /// Google rejected the earlier-setup sign-in: uploads stop until reconnected.
  final bool legacyNeedsReconnect;
  final List<GoogleDriveConnectionInfo> connections;

  const GoogleDriveStatus({
    required this.platformReady,
    this.platformMessage,
    this.oauthClientConfigured = true,
    this.clientId,
    this.scope = 'https://www.googleapis.com/auth/drive.file',
    this.competitionId,
    this.competitionFolderName,
    this.rootFolderName = 'Yoga competition videos',
    required this.scenario,
    this.assignment,
    this.legacyAccountEmail,
    this.legacyFolderUrl,
    this.legacyNeedsReconnect = false,
    this.connections = const [],
  });

  List<GoogleDriveConnectionInfo> get usableConnections =>
      connections.where((c) => c.isActive).toList();

  factory GoogleDriveStatus.fromJson(Map<String, dynamic> json) {
    final assignment = json['assignment'];
    final legacy = json['legacy'];
    final list = json['connections'];
    return GoogleDriveStatus(
      platformReady: json['platformReady'] == true,
      platformMessage: _text(json['platformMessage']),
      oauthClientConfigured: json['oauthClientConfigured'] != false,
      clientId: _text(json['clientId']),
      scope: _text(json['scope']) ?? 'https://www.googleapis.com/auth/drive.file',
      competitionId: _int(json['competitionId']),
      competitionFolderName: _text(json['competitionFolderName']),
      rootFolderName: _text(json['rootFolderName']) ?? 'Yoga competition videos',
      scenario: GoogleDriveScenario.parse(json['scenario']?.toString()),
      assignment: assignment is Map
          ? GoogleDriveAssignmentInfo.fromJson(Map<String, dynamic>.from(assignment))
          : null,
      legacyAccountEmail: legacy is Map ? _text(legacy['accountEmail']) : null,
      legacyFolderUrl: legacy is Map ? _text(legacy['folderUrl']) : null,
      legacyNeedsReconnect: legacy is Map && legacy['needsReconnect'] == true,
      connections: list is List
          ? list
              .whereType<Map>()
              .map((m) => GoogleDriveConnectionInfo.fromJson(Map<String, dynamic>.from(m)))
              .toList()
          : const [],
    );
  }
}

/// A prepared Google popup sign-in.
class GoogleOAuthSessionInfo {
  final String state;
  final String clientId;
  final String scope;
  final String? loginHint;
  final DateTime expiresAt;

  const GoogleOAuthSessionInfo({
    required this.state,
    required this.clientId,
    required this.scope,
    this.loginHint,
    required this.expiresAt,
  });

  bool get isExpired =>
      DateTime.now().isAfter(expiresAt.subtract(const Duration(seconds: 20)));

  factory GoogleOAuthSessionInfo.fromJson(Map<String, dynamic> json) {
    final seconds = _int(json['expiresInSeconds']) ?? 600;
    return GoogleOAuthSessionInfo(
      state: json['state']?.toString() ?? '',
      clientId: json['clientId']?.toString() ?? '',
      scope: _text(json['scope']) ?? 'https://www.googleapis.com/auth/drive.file',
      loginHint: _text(json['loginHint']),
      expiresAt: DateTime.now().add(Duration(seconds: seconds)),
    );
  }
}
