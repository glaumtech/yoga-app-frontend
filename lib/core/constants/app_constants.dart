import '../../config/app_config.dart';

class AppConstants {
  // App Info
  static const String appName = 'Yoga Competition Application';

  // Storage Keys
  static const String tokenKey = 'token_key';
  static const String participantVideoTokenKey = 'participant_video_token';
  static const String participantVideoLoginDobKey =
      'participant_video_login_dob';
  static const String participantVideoLoginRegNoKey =
      'participant_video_login_reg_no';
  static const String userKey = 'user_data';
  static const String roleKey = 'user_role';
  static const String permissionKeysKey = 'permission_keys';
  static const String orgMandatoryUpdateRequiredKey =
      'org_mandatory_update_required';
  static const String firstCompetitionRequiredKey =
      'first_competition_required';
  static const String usersListRecentCompetitionsKey =
      'users_list_recent_competitions';

  // User Roles
  static const String roleUser = 'user';

  // Standard/Groups
  static const List<String> standards = [
    'II, III',
    'IV, V',
    'VI, VII',
    'VIII, IX',
    'X - XII',
    'UG / PG',
  ];

  // Categories
  static const int juryCount = 5;

  /// Shown on all payment method / checkout UIs.
  static const String paymentInrOnlyMessage = 'Only INR accepted';

  /// Shown beside participant registration payment.
  static const String paymentOnlineModeNote =
      'The fees can be paid only through online mode using Net Banking, Credit Card, Debit Card and UPI. Processing charges and GST as applicable are chargeable to the candidates (in addition to the participation fees) by the concerned Bank/Payment Gateway Integrator.';

  /// Shown above Pay / Finalize actions before payment is collected.
  static const List<String> paymentPrePayNotes = [
    'You will be able to modify/correct the particulars before the payment is made. Once the payment is made, candidate particulars cannot be edited.',
    'I understand that once the fee is paid, it is neither transferrable nor refundable.',
  ];
}

class BaseUrl {
  static String get baseUrl {
    // Get base URL from environment configuration
    return AppConfig.baseUrl;
  }

  static const Duration apiTimeout = Duration(seconds: 30);
}

class EndPoints {
  /// AUTHENTICATION
  static String register = '/auth/register';
  static String logIn = '/auth/login';
  static String logOut = '/auth/logout';
  static String changePasswordSendOtp = '/api/auth/change-password/send-otp';
  static String changePasswordVerifyOtp = '/api/auth/change-password/verify-otp';
  static String changePasswordConfirm = '/api/auth/change-password/confirm';
  static String forgotPassword = '/api/auth/forgot-password';
  static String verifyOtp = '/api/auth/verify-otp';
  static String resetPassword = '/api/auth/reset-password';
  static String updateProfile = '/users/profile';

  /// PARTICIPANTS
  static String participantRegistration = '/participants/register';
  static String participantsFilterByEventId(String eventId) =>
      '/participants/$eventId/eventbased';
  static String participantRegistrationEventId(String eventId) =>
      '/participants/$eventId/register';
  static String participantDetailById(String id) => '/participants/getById/$id';
  static String participantUpdate(String id) => '/participants/update/$id';
  static String participantById(String id) => '/participants/$id';
  static String participantScores(String id) => '/participants/$id/scores';
  static String participantStatusVerify(String id, String status) =>
      '/participants/status_verify/$id/$status';

  static String participantImage(String id) => '/participants/image/$id';
  static String participantCertificate(String id) =>
      '/participants/$id/certificate';

  /// PARTICIPANT REGISTRATION
  static String participantRegistrationPhoto(String id) =>
      '/participant-registration/$id/photo';
  static String participantRegistrationBonafiedCertificate(String id) =>
      '/participant-registration/$id/bonafied-certificate';

  /// PARTICIPANT REGISTRATIONS (New API)
  static String participantRegistrationCreate = '/participant-registration';
  static String participantRegistrationValidate =
      '/participant-registration/validate';
  static String participantRegistrationList = '/participant-registration/list';
  static String participantRegistrationById(String id) =>
      '/participant-registration/$id';
  static String participantRegistrationVerifyDob(String id) =>
      '/participant-registration/$id/verify-dob';
  static String participantRegistrationUpdate(String id) =>
      '/participant-registration/$id';
  static String participantRegistrationDelete(String id) =>
      '/participant-registration/$id';
  static String participantRegistrationDetailsPdf(String id) =>
      '/participant-registration/$id/registration-details';
  static String participantRegistrationDetailsImage(String id) =>
      '/participant-registration/$id/registration-details-image';
  static String participantRegistrationForScoring =
      '/participant-registration/for-scoring';
  static String participantRegistrationImport =
      '/participant-registration/import';
  static String juryScoring = '/jury-scoring';
  static String juryScoringSingle = '/jury-scoring/single';
  static String juryScoringStart = '/jury-scoring/start';
  static String juryScoringResetCompetitionData =
      '/jury-scoring/reset-competition-data';

  /// QUEUE ADMIN
  static String queueAdminCompetitions = '/queue-admin/competitions';
  static String queueAdminAssignments = '/queue-admin/assignments';
  static String queueAdminHistory(int registrationId) =>
      '/queue-admin/participants/$registrationId/assignments';

  /// SCORING
  static String scoringSave = '/scoring/save';
  static String scoringByEventId(String eventId) => '/scoring/event/$eventId';
  static String participantScoresByEventId(String eventId) =>
      '/scoring/event/$eventId';
  static String participantScoresByParticipantId(
    String eventId,
    String participantId,
  ) => '/scoring/event/$eventId/participant/$participantId';

  /// USER MANAGEMENT
  static String userList = '/user/list';
  static String userCreate = '/user';
  static String userUpdate(String id) => '/user/$id';
  static String userById(String id) => '/user/$id';
  static String userPhoto(String id) => '/user/$id/photo';
  static String userLogin = '/user/login';
  static const String userLoginWithToken = '/user/login/token';
  static String userLogout = '/user/logout';
  static String juryLoginTokenGenerate(String userId) =>
      '/juries/user/$userId/login-token';
  static String juryLoginTokenRevoke(String userId) =>
      '/juries/user/$userId/login-token';
  static String userTypes = '/user-type';
  static String juryAssignments(String userId) =>
      '/juries/user/$userId/assignments';

  /// COMPETITIONS
  static String competitionCreate = '/competition';
  static String competitionList = '/competition/list';
  static String competitionOptions = '/competition/options';
  static String competitionNameAvailable = '/competition/name-available';
  static String competitionUpdate(String id) => '/competition/$id';
  static String competitionById(String id) => '/competition/$id';
  static String competitionRenewalReminders =
      '/competition/renewal-reminders';
  static String competitionRenewalReminderDismiss(String id) =>
      '/competition/$id/renewal-reminder/dismiss';
  static String competitionCategoryConfig(String id) =>
      '/competition/$id/category-config';
  static String competitionTieBreakerGroups(String id, String categoryId) =>
      '/competition/$id/categories/$categoryId/tie-breaker/groups';
  static String competitionTieBreakerStart(String id, String categoryId) =>
      '/competition/$id/categories/$categoryId/tie-breaker/start';
  static String competitionCategoryUpgradeApply(String id, String categoryId) =>
      '/competition/$id/categories/$categoryId/upgrade/apply';
  static String competitionCategoryUpgradePreview(String id, String categoryId) =>
      '/competition/$id/categories/$categoryId/upgrade/preview';
  static String competitionDeletionInfo(String id) =>
      '/competition/$id/deletion-info';
  static String competitionBrochure(String id) => '/competition/$id/brochure';
  static String competitionRegistrationQr(String id) =>
      '/competition/$id/registration-qr';
  static String competitionParticipantsQr(String id) =>
      '/competition/$id/participants-qr';

  /// Public competitions list (home / unauthenticated)
  static String competitionPublic = '/competition/public';
  static String competitionByRegistrationCode(String registrationCode) =>
      '/competition/public/registration/$registrationCode';

  /// One-click Google Drive (organizer connections + competition assignment).
  static const String googleDriveStatus = '/api/google-drive/status';
  static const String googleDriveOAuthSession = '/api/google-drive/oauth/session';
  static const String googleDriveOAuthExchange = '/api/google-drive/oauth/exchange';
  static const String googleDriveOAuthClient = '/api/google-drive/oauth-client';
  static String googleDriveVerifyConnection(int connectionId) =>
      '/api/google-drive/connections/$connectionId/verify';
  static String googleDriveConnection(int connectionId) =>
      '/api/google-drive/connections/$connectionId';
  static String googleDriveCompetitionFolder(int competitionId) =>
      '/api/google-drive/competitions/$competitionId/folder';
  static String googleDriveCompetitionAssignment(int competitionId) =>
      '/api/google-drive/competitions/$competitionId/assignment';

  /// Participant video upload (public)
  static String participantVideoLogin = '/participant-video/login';
  static String participantVideoLoginPreview = '/participant-video/login-preview';
  static String participantVideoToppers = '/participant-video/toppers';
  static String participantVideoMe = '/participant-video/me';
  static String participantVideoStart = '/participant-video/start';
  static String participantVideoCount = '/participant-video/count';
  static String participantVideoUrl = '/participant-video/url';
  static String participantVideoUpload = '/participant-video/upload';
  static String participantVideoFile = '/participant-video/file';
  static String participantVideoFileLink = '/participant-video/file-link';

  /// Participant feedback (public + participant-token auth)
  static String participantFeedback = '/participant-feedback';
  static String participantFeedbackMe = '/participant-feedback/me';
  static String participantFeedbackPublicByCompetition(String competitionId) =>
      '/participant-feedback/public/competition/$competitionId';
  static String participantFeedbackImage(String id) =>
      '/participant-feedback/$id/image';

  /// Payment gateway
  static String paymentPackages = '/payment/packages';
  static String subscriptionModes = '/subscription-mode';
  static String paymentSubscriptionOrder = '/payment/subscription/order';
  static String paymentSubscriptionVerify = '/payment/subscription/verify';
  static String paymentRegistrationOrder = '/payment/registration/order';
  static String paymentRegistrationVerify = '/payment/registration/verify';
  /// Save-first: order for registrations that are already saved (payment pending).
  static String paymentRegistrationPendingOrder =
      '/payment/registration/pending-order';
  static String paymentRegistrationConfirm = '/payment/registration/confirm';
  /// Ask the server to check Razorpay for an order (after refresh / network drop).
  static String paymentReconcile = '/payment/reconcile';

  /// Admin "Pending payments" (saved but not paid).
  static String pendingPayments = '/pending-payments';
  static String pendingPaymentRegistrationCheck(int id) =>
      '/pending-payments/registration/$id/check';
  static String pendingPaymentRegistrationEnable(int id) =>
      '/pending-payments/registration/$id/enable';
  static String pendingPaymentCompetitionCheck(int id) =>
      '/pending-payments/competition/$id/check';
  static String pendingPaymentCompetitionEnable(int id) =>
      '/pending-payments/competition/$id/enable';
  static String paymentCompetitionMaintenanceOrder(int competitionId) =>
      '/payment/competition/$competitionId/maintenance-order';
  static String paymentCompetitionMaintenanceVerify(int competitionId) =>
      '/payment/competition/$competitionId/maintenance-verify';
  static String apiCreateOrder = '/api/create-order';
  static String apiVerifyPayment = '/api/verify-payment';
  static String apiMarkPaymentFailed = '/api/mark-payment-failed';
  static String paymentOnDemandContext = '/payment/on-demand/context';
  static String paymentSettings = '/payment/settings';
  static String paymentSettingsHistory = '/payment/settings/history';
  static String participantRegistrationPaymentVerify(String id) =>
      '/participant-registration/$id/payment/verify';
  static String participantRegistrationPaymentReject(String id) =>
      '/participant-registration/$id/payment/reject';

  /// COMPETITION OPTIONS
  static String categoryList = '/category';
  static String categoryCreate = '/category';
  static String categoryAmountConfig = '/category/amount-config';
  static String categoryById(int id) => '/category/$id';
  static String categoryByCompetition(int competitionId) =>
      '/category/competition/$competitionId';
  /// One entry per configured (category, mode) — jury category allotment.
  static String categoryAllotmentOptionsByCompetition(int competitionId) =>
      '/category/competition/$competitionId/allotment-options';
  /// Online submissions of a participant for the jury scoring screen.
  static String juryParticipantVideos(int registrationId) =>
      '/jury-scoring/participant-videos/$registrationId';
  static String prizeList = '/prize';
  static String prizeCreate = '/prize';
  static String prizeById(int id) => '/prize/$id';
  static String stageList = '/stage';
  static String stageCreate = '/stage';
  static String stageById(int id) => '/stage/$id';
  static String stageByCompetition(int competitionId) =>
      '/stage/competition/$competitionId';
  static String groupList = '/group';
  static String groupCreate = '/group';

  /// LOCATIONS
  static String stateList = '/state';
  static String stateCreate = '/state';
  static String stateById(int id) => '/state/$id';
  static String cityList = '/city';
  static String locationCounts = '/city/counts';
  static String cityCreate = '/city';
  static String cityById(int id) => '/city/$id';
  static String locationImport = '/city/import';
  static String cityListByState(int stateId) => '/city/state/$stateId';
  static String districtList = '/district';
  static String districtCreate = '/district';
  static String districtById(int id) => '/district/$id';
  static String districtListByState(int stateId) => '/district/state/$stateId';
  static String villageListByStateAndDistrict(int stateId, int districtId) =>
      '/city/villages/state/$stateId/district/$districtId';

  /// INSTITUTIONS
  static String institutionCreate = '/institution';
  static String institutionList = '/institution/list';
  static String institutionPrint = '/institution/print';
  static String institutionPostalPrint = '/institution/print/postal';
  static String institutionById(String id) => '/institution/$id';
  static String institutionUpdate(String id) => '/institution/$id';
  static String institutionDelete(String id) => '/institution/$id';
  static String institutionSearch = '/institution/search';

  /// INSTITUTION TYPES & CATEGORIES
  static String institutionTypeList = '/institution-type';
  static String institutionTypeById(int id) => '/institution-type/$id';
  static String institutionTypeReorder = '/institution-type/reorder';
  static String institutionCategoryList = '/institution-category';
  static String institutionCategoryCreate = '/institution-category';
  static String institutionCategoryByType(int typeId) =>
      '/institution-category/type/$typeId';
  static String institutionCategoryById(int id) => '/institution-category/$id';
  static String institutionCategoryReorder = '/institution-category/reorder';

  /// REPORTS
  static String competitionReportSummary(int competitionId) =>
      '/reports/competition/$competitionId/summary';

  static String competitionParticipantScores(int competitionId) =>
      '/reports/competition/$competitionId/participant-scores';

  static String competitionParticipantScoresTable(int competitionId) =>
      '/reports/competition/$competitionId/participant-scores/table';

  static String competitionParticipantsTable(int competitionId) =>
      '/reports/competition/$competitionId/participants/table';

  static String competitionParticipantScoreDetails(int competitionId) =>
      '/reports/competition/$competitionId/participant-scores/details';

  static String competitionParticipantCountStatus(int competitionId) =>
      '/reports/competition/$competitionId/participant-scores/count-status';

  /// REPORTS PRINT (PDF / Excel as blob)
  static String competitionPrizeWinnersPrint(int competitionId) =>
      '/reports/competition/$competitionId/print/prize-winners';

  /// Winner certificate PDF generated from certificate-template design.
  /// Query params: competitionId, stageId, categoryId, participantRegistrationId, optional prizeRank
  static String winnerCertificateFromTemplate =
      '/settings/certificate-templates/winner-certificate/download';

  static String competitionParticipantsPrint(int competitionId) =>
      '/reports/competition/$competitionId/print/participants';

  static String competitionInstitutionsPrint(int competitionId) =>
      '/reports/competition/$competitionId/print/institutions';

  static String competitionMastersPrint(int competitionId) =>
      '/reports/competition/$competitionId/print/masters';

  static String competitionMastersExcel(int competitionId) =>
      '/reports/competition/$competitionId/print/masters/excel';

  static String competitionParticipantsExcel(int competitionId) =>
      '/reports/competition/$competitionId/print/participants/excel';

  static String competitionRegisteredParticipantsExcel(int competitionId) =>
      '/reports/competition/$competitionId/print/participants/registered/excel';

  static String competitionParticipantECertificatePrint(int competitionId) =>
      '/reports/competition/$competitionId/print/participant-e-certificate';

  /// Prize winner downloads their own prize certificate.
  static String competitionParticipantWinnerCertificatePrint(
    int competitionId,
  ) =>
      '/reports/competition/$competitionId/print/participant-winner-certificate';

  static String organizationReport(int organizationId) =>
      '/reports/organization/$organizationId';

  static String organizationReportExcel(int organizationId) =>
      '/reports/organization/$organizationId/excel';

  static const String organizations = '/organization';

  static String competitionFinancialReport(int competitionId) =>
      '/reports/competition/$competitionId/financial';

  static String competitionFinancialReportPrint(int competitionId) =>
      '/reports/competition/$competitionId/print/financial';

  static String competitionCysTransfers(int competitionId) =>
      '/reports/competition/$competitionId/cys-transfers';

  static String competitionCysTransferById(int competitionId, int transferId) =>
      '/reports/competition/$competitionId/cys-transfers/$transferId';

  static String competitionCysTransferScreenshot(
          int competitionId, int transferId) =>
      '/reports/competition/$competitionId/cys-transfers/$transferId/screenshot';

  static String competitionAmountRequests(int competitionId) =>
      '/reports/competition/$competitionId/amount-requests';

  static String competitionAmountRequestById(int competitionId, int requestId) =>
      '/reports/competition/$competitionId/amount-requests/$requestId';

  static String competitionAmountRequestView(int competitionId, int requestId) =>
      '/reports/competition/$competitionId/amount-requests/$requestId/view';

  static const String pendingAmountRequests = '/reports/amount-requests/pending';

  static const String competitionFeedbacks = '/reports/feedbacks';

  static const String participantReportFeedbacks =
      '/reports/feedbacks/participants';

  static const String competitionFeedbacksExcel = '/reports/feedbacks/excel';

  static String competitionFeedbackById(int feedbackId) =>
      '/reports/feedbacks/$feedbackId';

  static String legalDocument(String docType) => '/legal/$docType';

  /// ORGANIZATION / BRANCH SETUP
  static String organizationSetupFoundation = '/organization/setup/foundation';
  static String organizationSetupFoundationWithPayment =
      '/organization/setup/foundation-with-payment';
  static String organizationSetupComplete = '/organization/setup/complete';
  static String organizationSetupAdmins = '/organization/setup/admins';

  /// Organization / branch CRUD (authenticated).
  static String organizationById(int id) => '/organization/$id';
  static String branchById(int id) => '/branch/$id';
  static String branchLogo(int id) => '/branch/$id/logo';
  static String branchPanImage(int id) => '/branch/$id/pan-image';
  static String branchAadharImage(int id) => '/branch/$id/aadhar-image';
  static String branchAadharFrontImage(int id) => '/branch/$id/aadhar-front-image';
  static String branchAadharBackImage(int id) => '/branch/$id/aadhar-back-image';

  /// Branch-level certificate template CRUD.
  static String certificateTemplates = '/settings/certificate-templates';
  static String certificateTemplateById(int id) =>
      '/settings/certificate-templates/$id';
  static String certificateTemplateSetDefault(int id) =>
      '/settings/certificate-templates/$id/default';

  /// PERMISSIONS (app-level permission definitions)
  static String permission = '/permission';
  static String permissionById(String id) => '/permission/$id';
}
