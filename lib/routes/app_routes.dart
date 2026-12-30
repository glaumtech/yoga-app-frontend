class AppRoutes {
  // Auth
  static const String splash = '/';
  static const String login = '/login';
  static const String signUp = '/signup';
  static const String forgotPassword = '/forgot-password';
  static const String verifyOtp = '/verify-otp';
  static const String resetPassword = '/reset-password';

  // Public
  static const String home = '/home';
  static const String competitions = '/competitions';
  static const String about = '/about';
  static const String contact = '/contact';
  static const String legal = '/legal/:docType';

  static String legalPath(String docType) => '/legal/$docType';

  /// Public competitions list; [status] is `ongoing`, `upcoming`, or `completed`.
  static String competitionsList({String? status}) {
    if (status == null || status.trim().isEmpty) {
      return competitions;
    }
    return '$competitions?status=${Uri.encodeQueryComponent(status.trim())}';
  }

  /// Public participant list for one competition (from home competitions list).
  static const String publicCompetitionParticipants =
      '/competitions/:competitionId/participants';

  static String publicCompetitionParticipantsPath(
    String competitionId, {
    String? competitionName,
    bool isPastCompetition = false,
  }) {
    final params = <String, String>{};
    final name = competitionName?.trim();
    if (name != null && name.isNotEmpty) {
      params['name'] = name;
    }
    if (isPastCompetition) {
      params['past'] = '1';
    }
    return Uri(
      path: '/competitions/$competitionId/participants',
      queryParameters: params.isEmpty ? null : params,
    ).toString();
  }

  /// User-facing participant registration for a competition (anyone can access).
  /// Uses opaque [registrationCode], not sequential competition id.
  static const String registerCompetition =
      '/register/competition/:registrationCode';
  static String registerCompetitionPath(String registrationCode) =>
      '/register/competition/$registrationCode';

  /// Public registration form opened in edit mode for an existing registration.
  static String registerCompetitionEditPath(
    String registrationCode, {
    required String registrationId,
  }) {
    return Uri(
      path: '/register/competition/$registrationCode',
      queryParameters: {'edit': registrationId},
    ).toString();
  }
  /// Public participant video URL / file upload.
  static const String participantVideoUpload = '/register/video-upload';
  static const String participantVideoUploadWithRegNo =
      '/register/video-upload/:registrationNo';

  static String participantVideoUploadPath({String? registrationNo}) {
    final regNo = registrationNo?.trim();
    if (regNo == null || regNo.isEmpty) {
      return participantVideoUpload;
    }
    return '$participantVideoUpload/${Uri.encodeComponent(regNo)}';
  }

  // Admin
  static const String adminLogin = '/admin/login';
  static const String adminDashboard = '/admin/dashboard';
  static const String reports = '/admin/reports';
  static const String participantRegistrationDetails =
      '/admin/reports/registration/:registrationId';

  static String participantRegistrationDetailsPath(
    String registrationId, {
    String? participantName,
    String? competitionName,
    String? registrationNo,
  }) {
    final params = <String, String>{};
    final name = participantName?.trim();
    if (name != null && name.isNotEmpty) {
      params['name'] = name;
    }
    final competition = competitionName?.trim();
    if (competition != null && competition.isNotEmpty) {
      params['competition'] = competition;
    }
    final regNo = registrationNo?.trim();
    if (regNo != null && regNo.isNotEmpty) {
      params['regNo'] = regNo;
    }
    return Uri(
      path: '/admin/reports/registration/$registrationId',
      queryParameters: params.isEmpty ? null : params,
    ).toString();
  }
  static const String settings = '/admin/settings';
  /// Standalone Google Drive setup guide (opened in a new browser tab).
  static const String googleDriveGuide = '/help/google-drive-guide';
  static const String settingsCertificateTab = 'certificate';
  static const String settingsGoogleDriveGuideTab = 'google-drive-guide';

  static String settingsPath({String? tab}) {
    final requestedTab = tab?.trim();
    if (requestedTab == null || requestedTab.isEmpty) return settings;
    return Uri(
      path: settings,
      queryParameters: {'tab': requestedTab},
    ).toString();
  }

  static const String sponsors = '/admin/sponsors';
  static const String userManagement = '/admin/users';
  static const String usersList = '/admin/users/list';
  static const String createCompetition = '/admin/competitions/create';
  static const String participantManagement = '/admin/participants';
  static const String schoolsList = '/admin/schools';
  static const String queueAdmin = '/admin/queue';

  // Jury
  static const String juryLogin = '/jury/login';
  static const String juryScoring = '/jury/scoring';

  // Organization Setup
  static const String organizationSetup = '/organization/setup';
  static const String organizationUpdate = '/organization/update';
  static const String organizationComplete = '/organization/complete';

  /// Public self-service onboarding for new organizers (no login required).
  static const String registerOrganization = '/register-organization';
}
