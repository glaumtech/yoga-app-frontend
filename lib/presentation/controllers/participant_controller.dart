import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:http/http.dart' as http;
import '../../data/repositories/participant_repository.dart';
import '../../data/repositories/school_repository.dart';
import 'payment_controller.dart';
import '../../data/repositories/location_repository.dart';
import '../../data/models/participant_model.dart';
import '../../data/models/api_response.dart';
import '../../data/models/score_response_model.dart';
import '../../data/models/district_model.dart';
import '../../data/models/school_model.dart';
import '../../data/models/state_model.dart';
import '../../data/models/institution_type_model.dart';
import '../../data/models/competition_model.dart';
import '../../core/utils/date_utils.dart' as app_date_utils;
import '../../core/utils/storage_service.dart';
import '../../core/utils/state_defaults.dart';
import '../../core/navigation/root_navigator_key.dart';
import '../../core/utils/snackbar_helper.dart';
import '../../core/utils/photo_capture_service.dart';
import '../../core/utils/photo_upload_processor.dart';
import '../../core/utils/upload_filename_helper.dart';
import '../../core/utils/registration_category_options.dart';
import '../../core/constants/app_constants.dart';
import '../models/bulk_registration_row.dart';
import '../widgets/app_dialog.dart';
import '../screens/participants/bulk_registration_options.dart';
import '../screens/participants/bulk_registration_template.dart';
import '../screens/participants/bulk_registration_xlsx.dart';
import 'competition_controller.dart';

// Web-specific imports
import 'dart:html' as html show AnchorElement, Blob, Url;

class ParticipantController extends GetxController {
  final ParticipantRepository _participantRepository = ParticipantRepository();
  final SchoolRepository _schoolRepository = SchoolRepository();
  final LocationRepository _locationRepository = LocationRepository();
  PaymentController get registrationPaymentController {
    if (!Get.isRegistered<PaymentController>(
      tag: 'participant_registration_payment',
    )) {
      Get.put(PaymentController(), tag: 'participant_registration_payment');
    }
    return Get.find<PaymentController>(tag: 'participant_registration_payment');
  }

  /// Replaced on [resetForm] so field validators do not linger after save/cancel.
  GlobalKey<FormState> formKey = GlobalKey<FormState>();

  /// Cleared text controllers during [resetForm] fire `onChanged`, which would otherwise
  /// call [validateRegistrationFormOnFieldChange] and show validation errors after Cancel.
  bool _suppressRegistrationValidate = false;

  /// Invalidates in-flight [submitRegistrationForm] work after [resetForm] / Cancel.
  Object _registrationSubmitOwner = Object();

  /// Clears the form-level [errorMessage] banner when the user edits a field.
  ///
  /// Does **not** call [FormState.validate] on the whole form: that would re-run
  /// every field's validator on each keystroke (e.g. name) and show errors on
  /// untouched fields. Per-field feedback comes from [AutovalidateMode.onUserInteraction]
  /// on each [TextFormField] after the user interacts with that field.
  void validateRegistrationFormOnFieldChange() {
    if (_suppressRegistrationValidate) {
      return;
    }
    if (errorMessage.value.isNotEmpty) {
      errorMessage.value = '';
    }
  }

  final RxList<ParticipantModel> participants = <ParticipantModel>[].obs;
  final RxList<ParticipantModel> myRegistrations =
      <ParticipantModel>[].obs; // User's registrations
  final RxBool isLoading = false.obs;

  /// Form / bulk registration validation and save errors (create tab only).
  final RxString errorMessage = ''.obs;

  /// List tab load failures only (participants list screen).
  final RxString listErrorMessage = ''.obs;
  final Rx<ParticipantModel?> selectedParticipant = Rx<ParticipantModel?>(null);
  final RxBool isListView = false.obs; // Toggle between create and list view
  final RxBool isBulkMode =
      false.obs; // Toggle between single and bulk registration
  final RxBool isViewMode =
      false.obs; // Toggle for view-only mode (non-editable)
  final RxString searchQuery =
      ''.obs; // Search query for filtering participants

  // Filter state
  final Rx<ParticipantFilterRequest> currentFilter =
      Rx<ParticipantFilterRequest>(ParticipantFilterRequest());
  final RxInt currentPage = 1.obs;
  final RxInt totalPages = 0.obs;
  final RxInt totalItems = 0.obs;
  final RxBool hasMorePages = false.obs;

  bool _ensureParticipantsListRunning = false;
  String? _lastParticipantsListEventId;

  // Sorting state
  final RxString sortBy =
      'createdAt'.obs; // createdAt, participantName, age, category, groupName
  final RxString sortOrder = 'desc'.obs; // asc, desc

  // Form state
  final TextEditingController nameController = TextEditingController();
  final TextEditingController participantPhoneController =
      TextEditingController();
  final TextEditingController schoolNameController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController yogaMasterNameController =
      TextEditingController();
  final TextEditingController yogaMasterContactController =
      TextEditingController();

  /// Scroll-to-error targets. Renewed with [formKey] on reset so remounts
  /// never keep two widgets attached to the same GlobalKey.
  GlobalKey nameFieldKey = GlobalKey();
  GlobalKey phoneFieldKey = GlobalKey();
  GlobalKey dateOfBirthFieldKey = GlobalKey();
  GlobalKey genderFieldKey = GlobalKey();
  GlobalKey photoFieldKey = GlobalKey();
  GlobalKey categoryFieldKey = GlobalKey();
  GlobalKey groupFieldKey = GlobalKey();
  GlobalKey institutionFieldKey = GlobalKey();
  GlobalKey yogaTeacherNameFieldKey = GlobalKey();
  GlobalKey yogaTeacherCellFieldKey = GlobalKey();
  GlobalKey postalAddressFieldKey = GlobalKey();
  GlobalKey termsFieldKey = GlobalKey();

  final nameFocusNode = FocusNode();
  final phoneFocusNode = FocusNode();
  final yogaTeacherNameFocusNode = FocusNode();
  final yogaTeacherCellFocusNode = FocusNode();
  final postalAddressFocusNode = FocusNode();

  final Rx<DateTime?> dateOfBirth = Rx<DateTime?>(null);
  final RxString gender = ''.obs;
  /// INSTITUTIONAL (requires institution + yoga teacher) or OPEN (yoga teacher optional).
  final RxString registrationCategory = 'INSTITUTIONAL'.obs;
  final RxBool isSpotRegistration = false.obs;
  final RxString selectedPaymentMode = 'GPAY'.obs;
  final Rx<XFile?> paymentProofImage = Rx<XFile?>(null);

  /// Server path from existing registration (edit mode — no re-upload required).
  final RxString existingPaymentProofPath = ''.obs;
  final RxBool optForECertificate = true.obs;
  final RxBool termsAccepted = false.obs;
  final RxBool showTermsError = false.obs;
  final RxBool showPhotoError = false.obs;
  final RxList<String> selectedCategories = <String>[].obs;
  /// ONLINE or OFFLINE for the selected category (same name can exist in both).
  final RxString selectedCategoryMode = ''.obs;
  final RxString selectedStage = ''.obs; // Selected stage name
  final RxString standard = ''.obs;
  final RxInt formResetTrigger =
      0.obs; // Trigger to force widget rebuilds on form reset
  /// Bumped when institution name is set programmatically (edit load) so UI rebuilds.
  final RxInt institutionFieldRevision = 0.obs;
  final Rx<File?> photoFile = Rx<File?>(null);
  final Rx<XFile?> selectedImage = Rx<XFile?>(null);
  static const String participantPhotoUploadNotes =
      'Use BROWSE or CAMERA\n'
      'Accepted: JPG or PNG\n'
      '• Photos over 1 MB are compressed to 1 MB';

  static const int bonafideMaxPdfBytes = 25 * 1024 * 1024;
  static const String bonafideUploadNotes =
      'Accepted: JPG, PNG, or PDF\n'
      '• Images over 2 MB are compressed to 2 MB\n'
      '• PDF: max 25 MB';

  final Rx<File?> bonafideFile = Rx<File?>(null);
  final Rx<XFile?> bonafideImage = Rx<XFile?>(null);
  final Rx<Uint8List?> bonafideBytes = Rx<Uint8List?>(null);
  final RxString bonafideFileName = ''.obs;
  final Rx<ParticipantModel?> participantToEdit = Rx<ParticipantModel?>(null);
  final RxString existingPhotoUrl = ''.obs;
  final RxString existingCertificateUrl = ''.obs;
  final RxBool isLoadingParticipant = false.obs;
  final RxString selectedEventId = ''.obs; // Selected competition/event ID

  // Institution search state
  final RxList<SchoolModel> institutionSuggestions = <SchoolModel>[].obs;
  final RxBool isLoadingInstitutions = false.obs;
  final RxnString selectedInstitutionId = RxnString();
  final Rxn<SchoolModel> selectedInstitution = Rxn<SchoolModel>();

  /// Optional filters for institution autocomplete (registration form).
  final RxInt institutionSearchFilterStateId = 0.obs;
  final RxInt institutionSearchFilterTypeId = 0.obs;
  final RxList<StateModel> institutionSearchStates = <StateModel>[].obs;
  final RxList<DistrictModel> institutionSearchDistricts =
      <DistrictModel>[].obs;
  final RxList<InstitutionTypeModel> institutionSearchTypes =
      <InstitutionTypeModel>[].obs;
  final RxBool isLoadingInstitutionSearchLocations = false.obs;
  final RxBool isLoadingInstitutionSearchDistricts = false.obs;
  Future<void>? _institutionSearchFilterDataFuture;

  /// Owned by this controller; passed to [StateSearchField] / [DistrictSearchField] (stateless).
  final TextEditingController institutionFilterStateTextController =
      TextEditingController();
  final FocusNode institutionFilterStateFocusNode = FocusNode();
  final TextEditingController institutionFilterDistrictTextController =
      TextEditingController();
  final FocusNode institutionFilterDistrictFocusNode = FocusNode();

  // Store institutionId from API response for edit mode
  final RxnString participantInstitutionId = RxnString();

  // Bulk registration state
  final TextEditingController bulkYogaTeacherNameController =
      TextEditingController();
  final TextEditingController bulkYogaTeacherCellController =
      TextEditingController();
  final TextEditingController bulkInstitutionNameController =
      TextEditingController();
  final RxList<BulkRegistrationRow> bulkRegistrationRows =
      <BulkRegistrationRow>[].obs;

  // Registration success state for the public competition registration flow.
  // Used to hide the form after successful save and show details instead.
  final RxBool registrationSaved = false.obs;
  final Rxn<ParticipantModel> lastRegisteredParticipant =
      Rxn<ParticipantModel>();

  void clearRegistrationConfirmation() {
    registrationSaved.value = false;
    lastRegisteredParticipant.value = null;
    pendingPaymentRegistrationId.value = null;
    registrationPaymentNotice.value = '';
  }

  /// Get participant image URL using the participantImage API endpoint
  String? getParticipantImageUrl(String? participantId) {
    if (participantId == null || participantId.isEmpty) {
      return null;
    }
    // Use the participantImage API endpoint from app_constants
    return '${BaseUrl.baseUrl}${EndPoints.participantImage(participantId)}';
  }

  /// Get participant registration photo URL using the new API endpoint
  String? getParticipantRegistrationPhotoUrl(
    String? registrationId, {
    String? cacheBuster,
  }) {
    if (registrationId == null || registrationId.isEmpty) {
      return null;
    }
    // Use the participant registration photo API endpoint
    final baseUrl =
        '${BaseUrl.baseUrl}${EndPoints.participantRegistrationPhoto(registrationId)}';
    return cacheBuster != null ? '$baseUrl?t=$cacheBuster' : baseUrl;
  }

  /// Get participant registration bonafied certificate URL using the new API endpoint
  String? getParticipantRegistrationCertificateUrl(
    String? registrationId, {
    String? cacheBuster,
  }) {
    if (registrationId == null || registrationId.isEmpty) {
      return null;
    }
    // Use the participant registration bonafied certificate API endpoint
    final baseUrl =
        '${BaseUrl.baseUrl}${EndPoints.participantRegistrationBonafiedCertificate(registrationId)}';
    return cacheBuster != null ? '$baseUrl?t=$cacheBuster' : baseUrl;
  }

  Future<void> ensureInstitutionSearchFiltersLoaded() async {
    _institutionSearchFilterDataFuture ??= _loadInstitutionSearchFilterData();
    await _institutionSearchFilterDataFuture!;
    // Apply default state only when opening create/bulk (not when switching to list).
    if (institutionSearchFilterStateId.value <= 0 &&
        institutionFilterStateTextController.text.trim().isEmpty) {
      await _applyDefaultInstitutionFilterStateIfEmpty();
    }
  }

  /// Force reload of institution search filter data (types/states/districts source cities).
  /// Useful when institution types/categories are updated in Settings.
  Future<void> refreshInstitutionSearchFilters() async {
    _institutionSearchFilterDataFuture = null;
    await ensureInstitutionSearchFiltersLoaded();
  }

  Future<void> _applyDefaultInstitutionFilterStateIfEmpty() async {
    if (institutionSearchFilterStateId.value > 0 ||
        institutionFilterStateTextController.text.trim().isNotEmpty) {
      return;
    }
    final tn = StateDefaults.findTamilNadu(institutionSearchStates);
    if (tn != null) {
      await setInstitutionSearchFilterState(tn.id);
    }
  }

  Future<void> _loadInstitutionSearchFilterData() async {
    isLoadingInstitutionSearchLocations.value = true;
    try {
      final statesRes = await _locationRepository.getAllStates();
      final typesRes = await _schoolRepository.getAllInstitutionTypes();
      if (statesRes.success && statesRes.data != null) {
        institutionSearchStates.assignAll(statesRes.data!);
        institutionSearchStates.sort(
          (a, b) => a.stateName.compareTo(b.stateName),
        );
        await _applyDefaultInstitutionFilterStateIfEmpty();
      }
      if (typesRes.success && typesRes.data != null) {
        institutionSearchTypes.assignAll(typesRes.data!);
        // Keep API response order (backend sorts by displayOrder).
      }
    } finally {
      isLoadingInstitutionSearchLocations.value = false;
    }
  }

  Future<void> setInstitutionSearchFilterState(int stateId) async {
    institutionSearchFilterStateId.value = stateId;
    institutionSearchDistricts.clear();
    institutionFilterDistrictTextController.clear();

    if (stateId <= 0) {
      institutionFilterStateTextController.clear();
      return;
    }

    final st = institutionSearchStates.firstWhereOrNull((s) => s.id == stateId);
    if (st != null) {
      institutionFilterStateTextController.text = st.stateName;
    }

    isLoadingInstitutionSearchDistricts.value = true;
    try {
      final res = await _locationRepository.getDistrictsByStateId(stateId);
      if (res.success && res.data != null) {
        institutionSearchDistricts.assignAll(res.data!);
      } else {
        institutionSearchDistricts.clear();
      }
    } finally {
      isLoadingInstitutionSearchDistricts.value = false;
    }
  }

  /// District id for API, or null if field empty / no exact match to known districts.
  int? _resolvedInstitutionSearchDistrictId() {
    final typed = institutionFilterDistrictTextController.text.trim();
    if (typed.isEmpty) return null;
    return institutionSearchDistricts
        .firstWhereOrNull(
          (d) => d.districtName.toLowerCase() == typed.toLowerCase(),
        )
        ?.id;
  }

  /// Clears institution filter UI only. Does not call district/state APIs.
  void _resetInstitutionSearchFilters() {
    institutionSearchFilterStateId.value = 0;
    institutionSearchFilterTypeId.value = 0;
    institutionSearchDistricts.clear();
    institutionFilterStateTextController.clear();
    institutionFilterDistrictTextController.clear();
  }

  void setInstitutionSearchFilterType(int typeId) {
    institutionSearchFilterTypeId.value = typeId;
  }

  // Search institutions
  Future<void> searchInstitutions(
    String query, {
    bool useInstitutionSearchFilters = true,
  }) async {
    if (query.trim().isEmpty) {
      institutionSuggestions.clear();
      return;
    }

    if (query.trim().length < 2) {
      // Don't search if query is too short
      return;
    }

    try {
      isLoadingInstitutions.value = true;
      final int? districtFilter = useInstitutionSearchFilters
          ? _resolvedInstitutionSearchDistrictId()
          : null;
      final response = await _schoolRepository.searchInstitutions(
        query: query.trim(),
        stateId:
            useInstitutionSearchFilters &&
                institutionSearchFilterStateId.value > 0
            ? institutionSearchFilterStateId.value
            : null,
        cityId: null,
        cityName: null,
        districtId: districtFilter,
        institutionTypeId:
            useInstitutionSearchFilters &&
                institutionSearchFilterTypeId.value > 0
            ? institutionSearchFilterTypeId.value
            : null,
      );

      if (response.success && response.data != null) {
        institutionSuggestions.value = response.data!.institutions;
      } else {
        institutionSuggestions.clear();
      }
    } catch (e) {
      print('Error searching institutions: $e');
      institutionSuggestions.clear();
    } finally {
      isLoadingInstitutions.value = false;
    }
  }

  static bool isPrivateInstitution(SchoolModel? school) {
    if (school == null) return false;
    final typeKey = school.institutionType.trim().toUpperCase();
    if (typeKey.contains('PRIVATE')) return true;
    final display = (school.institutionTypeDisplayName ?? '')
        .trim()
        .toLowerCase();
    return display.contains('private');
  }

  /// Bonafide upload applies only to Govt / Govt Aided **School** institutions.
  static bool isGovtAidedSchoolInstitution(SchoolModel? school) {
    if (school == null) return false;

    final typeKey = school.institutionType.trim().toUpperCase();
    if (typeKey == 'GOVT_SCHOOL' || typeKey == 'GOVT_AIDED_SCHOOL') {
      return true;
    }
    if (typeKey.contains('GOVT') &&
        typeKey.contains('SCHOOL') &&
        !typeKey.contains('COLLEGE')) {
      return true;
    }

    final display = (school.institutionTypeDisplayName ?? '')
        .trim()
        .toLowerCase();
    if (display.contains('govt') &&
        display.contains('school') &&
        !display.contains('college')) {
      return true;
    }

    return false;
  }

  bool get isBonafideCertificateApplicable {
    if (isOpenRegistrationCategory) return false;
    return isGovtAidedSchoolInstitution(selectedInstitution.value);
  }

  CompetitionModel? selectedCompetition() {
    if (!Get.isRegistered<CompetitionController>()) return null;
    if (selectedEventId.value.isEmpty) return null;
    return Get.find<CompetitionController>().competitions.firstWhereOrNull(
      (c) => c.id == selectedEventId.value,
    );
  }

  /// Spot registration is only allowed while the event is in progress.
  bool get isSpotRegistrationOptionVisible {
    final competition = selectedCompetition();
    return competition != null && competition.isEventOngoing;
  }

  void applySpotRegistrationRulesForSelectedEvent() {
    if (!isSpotRegistrationOptionVisible) {
      isSpotRegistration.value = false;
    }
  }

  void _clearBonafideCertificateFiles() {
    bonafideFile.value = null;
    bonafideImage.value = null;
    bonafideBytes.value = null;
    bonafideFileName.value = '';
    existingCertificateUrl.value = '';
  }

  static String fileNameFromStoragePath(String path) {
    final normalized = path.trim().replaceAll('\\', '/');
    if (normalized.isEmpty) return '';
    final segments = normalized.split('/');
    return segments.isNotEmpty ? segments.last : normalized;
  }

  /// Loads bonafide preview URL and display file name when the registration
  /// already has a stored certificate (path from API, not the download URL).
  void _loadExistingBonafideCertificate(ParticipantModel participant) {
    final storagePath = participant.bonafiedCertificate?.trim() ?? '';
    final hasLocalPick =
        bonafideFile.value != null ||
        bonafideImage.value != null ||
        bonafideBytes.value != null;

    if (storagePath.isEmpty) {
      existingCertificateUrl.value = '';
      if (!hasLocalPick) {
        bonafideFileName.value = '';
      }
      return;
    }

    if (participant.id != null && participant.id!.isNotEmpty) {
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      existingCertificateUrl.value =
          getParticipantRegistrationCertificateUrl(
            participant.id,
            cacheBuster: timestamp,
          ) ??
          '';
    } else {
      existingCertificateUrl.value = '';
    }

    if (!hasLocalPick) {
      bonafideFileName.value = fileNameFromStoragePath(storagePath);
    }
  }

  bool get hasBonafideCertificateSelected =>
      bonafideFile.value != null ||
      bonafideImage.value != null ||
      bonafideBytes.value != null ||
      existingCertificateUrl.value.trim().isNotEmpty;

  bool get isBonafidePdf {
    final name = bonafideFileName.value.trim().toLowerCase();
    if (name.endsWith('.pdf')) return true;
    if (name.endsWith('.jpg') ||
        name.endsWith('.jpeg') ||
        name.endsWith('.png')) {
      return false;
    }
    final bytes = bonafideBytes.value;
    if (bytes != null && bytes.isNotEmpty) {
      if (CompetitionController.brochureBytesLookLikeImage(bytes)) {
        return false;
      }
      if (CompetitionController.brochureBytesLookLikePdf(bytes)) {
        return true;
      }
    }
    return false;
  }

  Future<bool> pickBonafideCertificate() async {
    try {
      errorMessage.value = '';
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
        allowMultiple: false,
        withData: kIsWeb,
      );

      if (result == null || result.files.isEmpty) return false;

      final picked = result.files.first;
      final fileName = picked.name.trim();
      if (fileName.isEmpty) {
        errorMessage.value = 'Invalid file name';
        return false;
      }

      final lowerName = fileName.toLowerCase();
      const validExtensions = ['.jpg', '.jpeg', '.png', '.pdf'];
      if (!validExtensions.any(lowerName.endsWith)) {
        errorMessage.value =
            'Bonafide certificate or ID card must be an image (JPG, PNG) or PDF';
        return false;
      }

      final fileBytes = await _readPickedCertificateBytes(picked);
      if (fileBytes == null) {
        errorMessage.value = 'Unable to read certificate file';
        return false;
      }

      final isPdf = lowerName.endsWith('.pdf');
      if (isPdf) {
        if (fileBytes.length > bonafideMaxPdfBytes) {
          errorMessage.value = 'PDF certificate must be 25 MB or smaller';
          return false;
        }
        _applyBonafideSelection(
          bytes: fileBytes,
          fileName: fileName,
          isPdf: true,
          nativePath: picked.path,
        );
        return true;
      }

      final processed = await PhotoUploadProcessor.processBytes(
        fileBytes,
        originalFileName: fileName,
        compressThresholdBytes:
            PhotoUploadProcessor.documentImageCompressThresholdBytes,
        targetBytes: PhotoUploadProcessor.documentImageTargetBytes,
      );
      if (processed == null) return false;

      _applyBonafideSelection(
        bytes: processed.bytes,
        fileName: processed.fileName,
        isPdf: false,
        nativePath: processed.file?.path ?? picked.path,
        localFile: processed.file,
      );
      return true;
    } on PhotoUploadException catch (e) {
      errorMessage.value = e.message;
      return false;
    } catch (e) {
      errorMessage.value = 'Failed to pick certificate: ${e.toString()}';
      return false;
    }
  }

  Future<Uint8List?> _readPickedCertificateBytes(PlatformFile picked) async {
    if (kIsWeb) {
      final bytes = picked.bytes;
      if (bytes == null || bytes.isEmpty) return null;
      return bytes;
    }
    if (picked.path == null) return null;
    return File(picked.path!).readAsBytes();
  }

  void _applyBonafideSelection({
    required Uint8List bytes,
    required String fileName,
    required bool isPdf,
    String? nativePath,
    File? localFile,
  }) {
    bonafideFileName.value = fileName;
    existingCertificateUrl.value = '';

    if (kIsWeb) {
      bonafideBytes.value = bytes;
      bonafideImage.value = XFile.fromData(
        bytes,
        name: fileName,
        mimeType: isPdf ? 'application/pdf' : null,
      );
      bonafideFile.value = null;
      return;
    }

    final file = localFile ?? (nativePath != null ? File(nativePath) : null);
    if (file == null) {
      errorMessage.value = 'Unable to access certificate file';
      return;
    }

    bonafideImage.value = XFile(file.path, name: fileName);
    bonafideFile.value = file;
    bonafideBytes.value = null;
  }

  void _applyBonafideRulesForSelectedInstitution() {
    if (!isBonafideCertificateApplicable) {
      _clearBonafideCertificateFiles();
    }
  }

  Future<void> _syncSelectedInstitutionFromId() async {
    if (selectedInstitution.value != null) return;
    final id = selectedInstitutionId.value;
    if (id == null || id.isEmpty) return;

    final fromSuggestions = institutionSuggestions.firstWhereOrNull(
      (institution) => institution.id == id,
    );
    if (fromSuggestions != null) {
      selectedInstitution.value = fromSuggestions;
      _applyInstitutionNameToForm(fromSuggestions);
      _applyBonafideRulesForSelectedInstitution();
      return;
    }

    try {
      final response = await _schoolRepository.getInstitutionById(id);
      if (response.success && response.data != null) {
        selectedInstitution.value = response.data;
        _applyInstitutionNameToForm(response.data!);
        _applyBonafideRulesForSelectedInstitution();
      }
    } catch (e) {
      print('Error loading institution details: $e');
    }
  }

  void _applyInstitutionNameToForm(SchoolModel institution) {
    final name = institution.institutionName.trim();
    if (name.isEmpty) return;
    if (isBulkMode.value) {
      if (bulkInstitutionNameController.text != name) {
        bulkInstitutionNameController.text = name;
      }
    } else if (schoolNameController.text != name) {
      schoolNameController.text = name;
      institutionFieldRevision.value++;
    }
  }

  Future<void> _loadSelectedInstitutionForEdit() async {
    await _syncSelectedInstitutionFromId();
  }

  bool get isOpenRegistrationCategory =>
      registrationCategory.value.toUpperCase() == 'OPEN';

  bool get isInstitutionalRegistrationCategory => !isOpenRegistrationCategory;

  /// OPEN registrations give a postal address when the selected category's
  /// config posts the certificate ("Send certificate by post" in Gifts step).
  /// Institutional certificates go through the institution, so never asked.
  bool get requiresPostalAddress {
    if (!isOpenRegistrationCategory) return false;
    if (selectedCategories.isEmpty) return false;
    final configs = selectedCompetition()?.categoryConfigs;
    if (configs == null || configs.isEmpty) return false;
    final cfg = findCategoryConfig(
      configs: configs,
      categoryName: selectedCategories.first,
      mode: selectedCategoryMode.value,
    );
    return cfg?.certificateByPost ?? false;
  }

  /// Bulk row needs a postal address: OPEN registration and the row's
  /// category (and mode) posts the certificate.
  bool bulkRowRequiresPostalAddress(BulkRegistrationRow row) {
    if (!isOpenRegistrationCategory) return false;
    final categoryName = row.category.value.trim();
    if (categoryName.isEmpty) return false;
    final configs = selectedCompetition()?.categoryConfigs;
    if (configs == null || configs.isEmpty) return false;
    final cfg = findCategoryConfig(
      configs: configs,
      categoryName: categoryName,
      mode: row.categoryMode.value,
    );
    return cfg?.certificateByPost ?? false;
  }

  /// Show the bulk ADDRESS column when any category of the selected
  /// competition posts certificates and registration is OPEN.
  bool get bulkShowsPostalAddressColumn {
    if (!isOpenRegistrationCategory) return false;
    final configs = selectedCompetition()?.categoryConfigs;
    if (configs == null) return false;
    return configs.any((c) => c.certificateByPost);
  }

  static final RegExp _namePattern = RegExp(r'^[A-Za-z\s.]+$');
  static final RegExp _repeatedDigitPhone = RegExp(r'^(\d)\1{9}$');

  bool _isParticipantNameInvalid() {
    final value = nameController.text.trim();
    if (value.isEmpty) return true;
    return !_namePattern.hasMatch(value);
  }

  bool _isTenDigitPhoneInvalid(String raw) {
    final cell = raw.trim();
    if (cell.isEmpty) return true;
    if (cell.length != 10) return true;
    if (_repeatedDigitPhone.hasMatch(cell)) return true;
    return cell == '9876543210' || cell == '0123456789';
  }

  /// Scrolls to the first missing/invalid mandatory field and focuses text inputs.
  void scrollToFirstMissingRegistrationField() {
    if (_isParticipantNameInvalid()) {
      scrollToSection(nameFieldKey, focusNode: nameFocusNode);
      return;
    }
    if (_isTenDigitPhoneInvalid(participantPhoneController.text)) {
      scrollToSection(phoneFieldKey, focusNode: phoneFocusNode);
      return;
    }
    if (dateOfBirth.value == null) {
      scrollToSection(dateOfBirthFieldKey);
      return;
    }
    if (gender.value.isEmpty) {
      scrollToSection(genderFieldKey);
      return;
    }
    if (!isViewMode.value && !hasParticipantPhotoSelected) {
      scrollToSection(photoFieldKey);
      return;
    }
    if (selectedCategories.isEmpty) {
      scrollToSection(categoryFieldKey);
      return;
    }
    if (standard.value.isEmpty) {
      scrollToSection(groupFieldKey);
      return;
    }
    if (isInstitutionalRegistrationCategory) {
      if (schoolNameController.text.trim().isEmpty) {
        scrollToSection(institutionFieldKey);
        return;
      }
      if (yogaMasterNameController.text.trim().isEmpty) {
        scrollToSection(
          yogaTeacherNameFieldKey,
          focusNode: yogaTeacherNameFocusNode,
        );
        return;
      }
      if (_isTenDigitPhoneInvalid(yogaMasterContactController.text)) {
        scrollToSection(
          yogaTeacherCellFieldKey,
          focusNode: yogaTeacherCellFocusNode,
        );
        return;
      }
    } else {
      final teacherCell = yogaMasterContactController.text.trim();
      if (teacherCell.isNotEmpty && _isTenDigitPhoneInvalid(teacherCell)) {
        scrollToSection(
          yogaTeacherCellFieldKey,
          focusNode: yogaTeacherCellFocusNode,
        );
        return;
      }
      if (requiresPostalAddress && addressController.text.trim().isEmpty) {
        scrollToSection(
          postalAddressFieldKey,
          focusNode: postalAddressFocusNode,
        );
        return;
      }
    }
    if (!isEditMode && !termsAccepted.value) {
      scrollToSection(termsFieldKey);
      return;
    }
    scrollToFirstInvalidFormField();
  }

  void scrollToFirstInvalidFormField() {
    final formContext = formKey.currentContext;
    if (formContext == null) return;

    BuildContext? firstInvalid;
    void visit(Element element) {
      if (firstInvalid != null) return;
      if (element is StatefulElement) {
        final fieldState = element.state;
        if (fieldState is FormFieldState &&
            fieldState.mounted &&
            fieldState.hasError) {
          firstInvalid = element;
          return;
        }
      }
      element.visitChildren(visit);
    }

    formContext.visitChildElements(visit);
    final target = firstInvalid;
    if (target == null) return;
    _scrollToAndFocus(target);
  }

  void scrollToSection(GlobalKey key, {FocusNode? focusNode}) {
    final context = key.currentContext;
    if (context == null) {
      scrollToFirstInvalidFormField();
      return;
    }
    _scrollToAndFocus(context, focusNode: focusNode);
  }

  void _scrollToAndFocus(BuildContext context, {FocusNode? focusNode}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
        alignment: 0.12,
      );
      if (focusNode != null) {
        focusNode.requestFocus();
        return;
      }
      _requestTextFocusIn(context);
    });
  }

  void _requestTextFocusIn(BuildContext context) {
    var focused = false;
    void visit(Element element) {
      if (focused) return;
      final widget = element.widget;
      if (widget is EditableText) {
        widget.focusNode.requestFocus();
        focused = true;
        return;
      }
      element.visitChildren(visit);
    }

    context.visitChildElements(visit);
  }

  void setRegistrationCategory(String category) {
    final normalized = category.trim().toUpperCase();
    if (normalized != 'INSTITUTIONAL' && normalized != 'OPEN') {
      return;
    }
    if (registrationCategory.value == normalized) {
      return;
    }
    registrationCategory.value = normalized;
    if (normalized == 'OPEN') {
      selectedInstitutionId.value = null;
      selectedInstitution.value = null;
      participantInstitutionId.value = null;
      schoolNameController.text = '';
      bulkInstitutionNameController.clear();
      institutionSuggestions.clear();
      _resetInstitutionSearchFilters();
      _clearBonafideCertificateFiles();
      institutionFieldRevision.value++;
    }
    validateRegistrationFormOnFieldChange();
  }

  bool get hasParticipantPhotoSelected =>
      selectedImage.value != null ||
      photoFile.value != null ||
      existingPhotoUrl.value.trim().isNotEmpty;

  bool validateParticipantPhotoBeforeSave() {
    if (isViewMode.value) {
      showPhotoError.value = false;
      return true;
    }
    if (hasParticipantPhotoSelected) {
      showPhotoError.value = false;
      return true;
    }
    showPhotoError.value = true;
    errorMessage.value = "Participant's photo is required";
    return false;
  }

  Future<bool> validateBonafideBeforeSave() async {
    if (isOpenRegistrationCategory) {
      _clearBonafideCertificateFiles();
      return true;
    }

    await _syncSelectedInstitutionFromId();

    final school = selectedInstitution.value;
    if (school == null) {
      errorMessage.value = 'Please select an institution from the list';
      return false;
    }

    if (!isGovtAidedSchoolInstitution(school)) {
      _clearBonafideCertificateFiles();
      return true;
    }

    final hasCertificate = hasBonafideCertificateSelected;
    if (!hasCertificate) {
      errorMessage.value =
          'Bonafide certificate or ID card is required for Govt / Govt Aided School';
      return false;
    }

    return true;
  }

  /// Validates and normalizes upload filenames before payment / save.
  Future<bool> validateRegistrationUploadsBeforeSubmit() async {
    try {
      if (selectedImage.value != null || photoFile.value != null) {
        final photo = await UploadFilenameHelper.readParticipantPhoto(
          xFile: selectedImage.value,
          file: photoFile.value,
        );
        selectedImage.value = XFile.fromData(
          photo.bytes,
          name: photo.filename,
          mimeType: photo.filename.toLowerCase().endsWith('.png')
              ? 'image/png'
              : 'image/jpeg',
        );
        if (!kIsWeb && photoFile.value != null) {
          await photoFile.value!.writeAsBytes(photo.bytes);
        }
      }

      if (hasBonafideCertificateSelected) {
        final certificate = await UploadFilenameHelper.readBonafideCertificate(
          xFile: bonafideImage.value,
          file: bonafideFile.value,
        );
        bonafideFileName.value = certificate.filename;
        if (kIsWeb) {
          bonafideBytes.value = certificate.bytes;
          bonafideImage.value = XFile.fromData(
            certificate.bytes,
            name: certificate.filename,
            mimeType: certificate.filename.toLowerCase().endsWith('.pdf')
                ? 'application/pdf'
                : (certificate.filename.toLowerCase().endsWith('.png')
                    ? 'image/png'
                    : 'image/jpeg'),
          );
        } else if (bonafideFile.value != null) {
          await bonafideFile.value!.writeAsBytes(certificate.bytes);
          bonafideImage.value = XFile(
            bonafideFile.value!.path,
            name: certificate.filename,
          );
        }
      }

      if (paymentProofImage.value != null) {
        final proof = await UploadFilenameHelper.readPaymentProof(
          xFile: paymentProofImage.value!,
        );
        paymentProofImage.value = XFile.fromData(
          proof.bytes,
          name: proof.filename,
          mimeType: proof.filename.toLowerCase().endsWith('.png')
              ? 'image/png'
              : 'image/jpeg',
        );
      }

      return true;
    } on FormatException catch (e) {
      errorMessage.value = e.message;
      return false;
    } catch (e) {
      errorMessage.value = 'Invalid upload file: ${e.toString()}';
      return false;
    }
  }

  // Select institution
  void selectInstitution(SchoolModel institution) {
    if (isBulkMode.value) {
      bulkInstitutionNameController.text = institution.institutionName;
    } else {
      schoolNameController.text = institution.institutionName;
    }
    selectedInstitutionId.value = institution.id;
    selectedInstitution.value = institution;
    institutionSuggestions.clear();
    _applyBonafideRulesForSelectedInstitution();
  }

  /// Resolves stage name from group for bulk registration (competition stageGroups).
  String? resolveStageNameForGroup({
    required String groupName,
    required CompetitionModel? competition,
    required CompetitionController competitionController,
  }) {
    if (competition == null || groupName.isEmpty) return null;

    if (competition.stageGroups != null) {
      for (final entry in competition.stageGroups!.entries) {
        final stageId = int.tryParse(entry.key);
        if (stageId == null) continue;
        for (final groupId in entry.value) {
          final name = competitionController.getGroupNameById(groupId);
          if (name == groupName) {
            return competitionController.getStageNameById(stageId);
          }
        }
      }
    }

    if (competition.stageGroupLabels != null) {
      for (final entry in competition.stageGroupLabels!.entries) {
        if (entry.value.contains(groupName)) {
          return entry.key;
        }
      }
    }
    return null;
  }

  void setBulkRowGroup(
    BulkRegistrationRow row,
    String groupName, {
    required CompetitionModel? competition,
    required CompetitionController competitionController,
  }) {
    row.group.value = groupName;
    final stageName = resolveStageNameForGroup(
      groupName: groupName,
      competition: competition,
      competitionController: competitionController,
    );
    if (stageName != null && stageName.isNotEmpty) {
      selectedStage.value = stageName;
    }
  }

  Future<bool> _resolveBulkInstitutionId() async {
    if (selectedInstitutionId.value != null &&
        selectedInstitutionId.value!.isNotEmpty) {
      return true;
    }

    final name = bulkInstitutionNameController.text.trim();
    if (name.isEmpty) {
      errorMessage.value = 'Please select an institution from the list';
      return false;
    }

    await searchInstitutions(name);
    final matching = institutionSuggestions.firstWhereOrNull(
      (institution) =>
          institution.institutionName.trim().toLowerCase() ==
          name.toLowerCase(),
    );

    if (matching != null && matching.id != null) {
      selectInstitution(matching);
      return true;
    }

    errorMessage.value = 'Please select an institution from the list';
    return false;
  }

  @override
  void onInit() {
    super.onInit();
    registrationPaymentController;
    ever(isLoading, (_) => _syncRegistrationSubmitBusy());
    ever(
      registrationPaymentController.isPaymentInProgress,
      (_) => _syncRegistrationSubmitBusy(),
    );
    // Participants are now loaded by event ID only
    // Initialize bulk registration with one empty row
    resetBulkRegistrationForm();
  }

  // Bulk registration methods
  void addBulkRegistrationRow() {
    bulkRegistrationRows.add(BulkRegistrationRow());
  }

  /// Filled rows of [row]'s category on this bulk form, including registered rows.
  int filledBulkCountForCategory(BulkRegistrationRow row) {
    final name = row.category.value.trim().toLowerCase();
    final mode = row.categoryMode.value.trim().toUpperCase();
    var count = 0;
    for (final candidate in bulkRegistrationRows) {
      if (candidate.category.value.trim().toLowerCase() != name) continue;
      if (mode.isNotEmpty &&
          candidate.categoryMode.value.trim().toUpperCase() != mode) {
        continue;
      }
      final filled = candidate.isRegistered.value ||
          candidate.nameController.text.trim().isNotEmpty;
      if (filled) count++;
    }
    return count;
  }

  bool _bulkRowHasEntry(BulkRegistrationRow row) {
    return row.nameController.text.trim().isNotEmpty ||
        row.phoneController.text.trim().isNotEmpty ||
        row.dateOfBirth.value != null ||
        row.gender.value.isNotEmpty ||
        row.category.value.trim().isNotEmpty ||
        row.group.value.isNotEmpty ||
        row.addressController.text.trim().isNotEmpty ||
        row.hasPhoto;
  }

  bool _bulkPaysOnline(CompetitionController competitionController) {
    return competitionController.organizationPaymentModel.value
            .trim()
            .toUpperCase() ==
        'PAY_PER_PARTICIPANT';
  }

  void removeBulkRegistrationRow(int index) {
    if (index >= 0 && index < bulkRegistrationRows.length) {
      bulkRegistrationRows[index].dispose();
      bulkRegistrationRows.removeAt(index);
    }
    if (bulkRegistrationRows.isEmpty) {
      addBulkRegistrationRow();
    }
  }

  Future<void> downloadBulkRegistrationTemplate(
    BulkRegistrationTemplateSelection selection, {
    required List<String> sexes,
    required List<String> categories,
    required List<String> groups,
  }) async {
    final bytes = buildBulkRegistrationTemplateXlsx(
      selection: selection,
      sexes: sexes,
      categories: categories,
      groups: groups,
    );
    final filename = _bulkTemplateFilename(selection.competitionName);
    try {
      if (kIsWeb) {
        final blob = html.Blob([
          bytes,
        ], 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet');
        final blobUrl = html.Url.createObjectUrlFromBlob(blob);
        html.AnchorElement(href: blobUrl)
          ..setAttribute('download', filename)
          ..click();
        html.Url.revokeObjectUrl(blobUrl);
        SnackbarHelper.showSuccessMessage('Template download started');
        return;
      }

      final directory =
          await getDownloadsDirectory() ?? await getTemporaryDirectory();
      final file = File('${directory.path}${Platform.pathSeparator}$filename');
      await file.writeAsBytes(bytes, flush: true);
      SnackbarHelper.showSuccessMessage('Template saved to ${file.path}');
    } catch (e) {
      SnackbarHelper.showErrorMessage('Could not download the template');
    }
  }

  Future<bool> importBulkRegistrationTemplateFile() async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['xlsx', 'csv'],
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return false;

    final file = picked.files.single;
    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      SnackbarHelper.showErrorMessage('The selected file is empty');
      return false;
    }
    if (bytes.length > 2 * 1024 * 1024) {
      SnackbarHelper.showErrorMessage(
        'The template file must be 2 MB or smaller',
      );
      return false;
    }

    final ParsedBulkRegistrationTemplate parsed;
    final extension = file.extension?.toLowerCase() ?? '';
    if (extension == 'xlsx') {
      try {
        parsed = parseBulkRegistrationRows(
          readBulkRegistrationXlsxRows(bytes),
        );
      } catch (_) {
        SnackbarHelper.showErrorMessage(
          'Could not read the Excel template. Download it again.',
        );
        return false;
      }
    } else {
      parsed = parseBulkRegistrationTemplate(bytes);
    }
    if (parsed.error != null) {
      SnackbarHelper.showErrorMessage(parsed.error!);
      return false;
    }

    final selection = parsed.selection!;
    final competitionController = Get.find<CompetitionController>();
    final competition = _competitionForBulkTemplate(
      competitionController,
      selection,
    );
    if (competition?.id == null || competition!.id!.isEmpty) {
      SnackbarHelper.showErrorMessage(
        'Competition "${selection.competitionName}" was not found',
      );
      return false;
    }

    final competitionId = competition.id!;
    if (selectedEventId.value != competitionId) {
      selectedEventId.value = competitionId;
      for (final row in bulkRegistrationRows) {
        if (row.isRegistered.value) continue;
        row.category.value = '';
        row.categoryMode.value = '';
        row.group.value = '';
        row.stage.value = '';
      }
    }
    await competitionController.ensureCompetitionLoadedForRegistration(
      competitionId,
    );
    final loadedCompetition =
        competitionController.competitions.firstWhereOrNull(
          (item) => item.id == competitionId,
        ) ??
        competition;
    applySpotRegistrationRulesForSelectedEvent();

    if (bulkRegistrationRows.every(
      (row) => row.isRegistered.value || !_bulkRowHasEntry(row),
    )) {
      final pending = bulkRegistrationRows
          .where((row) => !row.isRegistered.value)
          .toList();
      for (final row in pending) {
        row.dispose();
        bulkRegistrationRows.remove(row);
      }
    }

    var unmatchedRows = 0;
    for (final participant in parsed.participants) {
      final dob = participant.dateOfBirth;
      final resolved = _resolveBulkTemplateFields(
        loadedCompetition,
        competitionController,
        participant,
      );
      if (!resolved.complete) unmatchedRows++;
      bulkRegistrationRows.add(
        BulkRegistrationRow(
          nameController: TextEditingController(text: participant.name),
          phoneController: TextEditingController(text: participant.phone),
          dateOfBirthController: TextEditingController(
            text: dob == null
                ? ''
                : '${dob.year.toString().padLeft(4, '0')}-'
                      '${dob.month.toString().padLeft(2, '0')}-'
                      '${dob.day.toString().padLeft(2, '0')}',
          ),
          addressController: TextEditingController(
            text: participant.postalAddress,
          ),
          dateOfBirth: dob,
          gender: resolved.sex,
          category: resolved.categoryName,
          categoryMode: resolved.categoryMode,
          group: resolved.groupName,
          stage: resolved.stageName,
        ),
      );
    }
    if (bulkRegistrationRows.isEmpty) {
      addBulkRegistrationRow();
    }
    bulkRegistrationRows.refresh();
    validateRegistrationFormOnFieldChange();

    final notes = <String>[
      'Imported ${parsed.participants.length} participants for ${competition.competitionName}. Add a photo on each row before you register.',
    ];
    if (parsed.invalidPhones > 0) {
      notes.add(
        '${parsed.invalidPhones} phone number${parsed.invalidPhones == 1 ? '' : 's'} must be 10 digits.',
      );
    }
    if (parsed.invalidDates > 0) {
      notes.add(
        '${parsed.invalidDates} date${parsed.invalidDates == 1 ? '' : 's'} of birth could not be read. Use dd/MM/yyyy.',
      );
    }
    if (unmatchedRows > 0) {
      notes.add(
        '$unmatchedRows row${unmatchedRows == 1 ? '' : 's'} ${unmatchedRows == 1 ? 'has' : 'have'} a missing or unknown sex, category, or group. Set those columns to values from this competition.',
      );
    }
    SnackbarHelper.showSuccessMessage(notes.join(' '));
    return true;
  }

  ({
    String sex,
    String categoryName,
    String categoryMode,
    String groupName,
    String stageName,
    bool complete,
  })
  _resolveBulkTemplateFields(
    CompetitionModel competition,
    CompetitionController competitionController,
    ParsedBulkParticipant participant,
  ) {
    final category = _matchTemplateCategory(
      buildRegistrationCategoryOptions(
        configs: competition.categoryConfigs,
        categoryNames: competition.categories,
        competitionMode: competition.competitionMode,
      ),
      participant.categoryName,
      participant.categoryMode,
    );
    final sexOptions = bulkSexOptions(
      competition,
      categoryName: category?.categoryName ?? participant.categoryName,
      categoryMode: category?.mode ?? participant.categoryMode,
    );
    final sex = _matchTemplateLabel(sexOptions, participant.sex);
    final categoryGroupName =
        category?.categoryName ?? participant.categoryName;
    final categoryGroupMode = category?.mode ?? participant.categoryMode;
    final group =
        _matchTemplateGroup(
          groupStageEntriesForBulk(
            competition,
            competitionController,
            categoryName: categoryGroupName,
            categoryMode: categoryGroupMode,
          ),
          participant.groupName,
          participant.stageName,
        ) ??
        _matchTemplateGroup(
          groupStageEntriesForBulk(competition, competitionController),
          participant.groupName,
          participant.stageName,
        );
    final sexValue = sex ?? participant.sex.trim();
    final categoryName = category?.categoryName ?? participant.categoryName.trim();
    final categoryMode = category?.mode ??
        (participant.categoryMode.trim().isEmpty
            ? ''
            : RegistrationCategoryOption.normalizeMode(participant.categoryMode));
    final parsedGroup = _splitGroupStageLabel(
      participant.groupName,
      participant.stageName,
    );
    final groupName = group?.groupName ?? parsedGroup.groupName;
    final stageName = group?.stageName ?? parsedGroup.stageName;
    final complete = participant.sex.trim().isNotEmpty &&
        sex != null &&
        category != null &&
        group != null;
    return (
      sex: sexValue,
      categoryName: categoryName,
      categoryMode: categoryMode,
      groupName: groupName,
      stageName: stageName,
      complete: complete,
    );
  }

  RegistrationCategoryOption? _matchTemplateCategory(
    List<RegistrationCategoryOption> options,
    String categoryRaw,
    String modeRaw,
  ) {
    final raw = categoryRaw.trim();
    if (raw.isEmpty) return null;
    var name = raw;
    var modeText = modeRaw.trim();
    final labeled = RegExp(
      r'^(.*?)\s*\((online|offline)\)\s*$',
      caseSensitive: false,
    ).firstMatch(raw);
    if (labeled != null) {
      name = labeled.group(1)!.trim();
      if (modeText.isEmpty) modeText = labeled.group(2)!;
    }
    final mode = modeText.isEmpty
        ? null
        : RegistrationCategoryOption.normalizeMode(modeText);
    final matches = options
        .where(
          (option) => option.categoryName.toLowerCase() == name.toLowerCase(),
        )
        .where((option) => mode == null || option.mode == mode)
        .toList();
    if (mode != null) return matches.isEmpty ? null : matches.first;
    if (matches.length == 1) return matches.first;
    return null;
  }

  String? _matchTemplateLabel(List<String> options, String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;
    for (final option in options) {
      if (option.toLowerCase() == text.toLowerCase()) return option;
    }
    return null;
  }

  ({String groupName, String stageName}) _splitGroupStageLabel(
    String groupRaw,
    String stageRaw,
  ) {
    var group = groupRaw.replaceAll('\u00a0', ' ').trim();
    var stage = stageRaw.replaceAll('\u00a0', ' ').trim();
    final labeled = RegExp(
      r'^(.*?)\s*\(\s*group\s+(.+?)\)\s*$',
      caseSensitive: false,
    ).firstMatch(group);
    if (labeled != null) {
      group = labeled.group(1)!.trim();
      if (stage.isEmpty) stage = labeled.group(2)!.trim();
    }
    return (groupName: group, stageName: stage);
  }

  ({String groupName, String stageName})? _matchTemplateGroup(
    List<({String groupName, String stageName})> entries,
    String groupRaw,
    String stageRaw,
  ) {
    final parsed = _splitGroupStageLabel(groupRaw, stageRaw);
    final group = parsed.groupName;
    final stage = parsed.stageName;
    if (group.isEmpty) return null;
    final matches = entries
        .where(
          (entry) =>
              entry.groupName.toLowerCase() == group.toLowerCase() &&
              (stage.isEmpty ||
                  entry.stageName.toLowerCase() == stage.toLowerCase()),
        )
        .toList();
    if (matches.length == 1) return matches.first;
    if (stage.isNotEmpty && matches.isNotEmpty) return matches.first;
    return null;
  }

  CompetitionModel? _competitionForBulkTemplate(
    CompetitionController competitionController,
    BulkRegistrationTemplateSelection selection,
  ) {
    final id = selection.competitionId.trim();
    if (id.isNotEmpty) {
      final byId = competitionController.competitions.firstWhereOrNull(
        (competition) => competition.id == id,
      );
      if (byId != null) return byId;
    }
    final name = selection.competitionName.trim().toLowerCase();
    if (name.isEmpty) return null;
    return competitionController.competitions.firstWhereOrNull(
      (competition) => competition.competitionName.trim().toLowerCase() == name,
    );
  }

  String _bulkTemplateFilename(String competitionName) {
    final safe = competitionName
        .replaceAll(RegExp(r'[<>:"/\\|?*]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (safe.isEmpty) return 'bulk_registration_template.xlsx';
    return 'bulk_registration_$safe.xlsx';
  }

  void resetBulkRegistrationForm() {
    bulkPendingPaymentIds.clear();
    bulkYogaTeacherNameController.clear();
    bulkYogaTeacherCellController.clear();
    bulkInstitutionNameController.clear();
    isSpotRegistration.value = false;
    optForECertificate.value = true;
    termsAccepted.value = false;
    for (final row in bulkRegistrationRows) {
      row.dispose();
    }
    bulkRegistrationRows.clear();
    addBulkRegistrationRow();
    selectedInstitutionId.value = null;
    selectedInstitution.value = null;
    institutionSuggestions.clear();
    _resetInstitutionSearchFilters();
  }

  /// Registers the active (last unregistered) bulk row, keeps saved rows visible,
  /// and appends a new empty row. Common fields reset only on list / navigation.
  ///
  /// [requireTerms] is set by the public registration page, where the
  /// terms & conditions checkbox must be ticked before registering.
  Future<bool> registerCurrentBulkParticipant({
    required CompetitionController competitionController,
    bool requireTerms = false,
  }) async {
    if (!formKey.currentState!.validate()) {
      scrollToFirstInvalidFormField();
      return false;
    }

    if (requireTerms && !termsAccepted.value) {
      errorMessage.value = 'Please accept the terms and conditions';
      scrollToSection(termsFieldKey);
      return false;
    }

    if (selectedEventId.value.isEmpty) {
      errorMessage.value = 'Please select a competition';
      return false;
    }

    if (isInstitutionalRegistrationCategory) {
      if (bulkYogaTeacherNameController.text.trim().isEmpty) {
        errorMessage.value = 'Please enter yoga teacher name';
        return false;
      }

      if (bulkYogaTeacherCellController.text.trim().isEmpty) {
        errorMessage.value = 'Please enter yoga teacher cell number';
        return false;
      }
    } else {
      final teacherCell = bulkYogaTeacherCellController.text.trim();
      if (teacherCell.isNotEmpty && teacherCell.length != 10) {
        errorMessage.value = 'Cell number must be 10 digits';
        return false;
      }
    }

    if (bulkRegistrationRows.isEmpty) {
      addBulkRegistrationRow();
    }

    final pendingRows = bulkRegistrationRows.where((candidate) {
      if (candidate.isRegistered.value) return false;
      return _bulkRowHasEntry(candidate);
    }).toList();
    if (pendingRows.isEmpty) {
      errorMessage.value = 'Please enter at least one participant';
      return false;
    }

    int? institutionId;
    if (isInstitutionalRegistrationCategory) {
      if (!await _resolveBulkInstitutionId()) {
        return false;
      }
      institutionId = int.tryParse(selectedInstitutionId.value ?? '');
      if (institutionId == null) {
        errorMessage.value = 'Invalid institution selected';
        return false;
      }
    }

    final competitionId = int.tryParse(selectedEventId.value);
    if (competitionId == null) {
      errorMessage.value = 'Invalid competition ID';
      return false;
    }

    final selectedCompetition = competitionController.competitions
        .firstWhereOrNull((c) => c.id == selectedEventId.value);
    final payOnline = _bulkPaysOnline(competitionController);
    final paymentMode = payOnline
        ? 'ONLINE'
        : (selectedPaymentMode.value.trim().isEmpty
              ? 'GPAY'
              : selectedPaymentMode.value);

    final prepared = <({
      BulkRegistrationRow row,
      Map<String, dynamic> data,
      int categoryId,
      String mode,
      int bulkCount,
      String stageName,
      double payableRupees,
    })>[];

    for (final row in pendingRows) {
      if (row.category.value.trim().isEmpty) {
        errorMessage.value = 'Please select a category';
        return false;
      }

      if (!row.isValid) {
        final phoneMessage = row.phoneValidationMessage;
        final otherFieldsFilled = row.nameController.text.trim().isNotEmpty &&
            row.dateOfBirth.value != null &&
            row.gender.value.isNotEmpty &&
            row.category.value.trim().isNotEmpty &&
            row.group.value.isNotEmpty &&
            row.hasPhoto;
        errorMessage.value = phoneMessage != null && otherFieldsFilled
            ? phoneMessage
            : 'Please fill name, phone, date of birth, sex, category, group, and photo for the participant';
        return false;
      }

      final needsPostalAddress = bulkRowRequiresPostalAddress(row);
      if (needsPostalAddress && row.addressController.text.trim().isEmpty) {
        errorMessage.value =
            'Please enter the postal address for ${row.nameController.text.trim()}';
        return false;
      }

      final stageName = row.stage.value.isNotEmpty
          ? row.stage.value
          : (selectedStage.value.isNotEmpty
                ? selectedStage.value
                : resolveStageNameForGroup(
                    groupName: row.group.value,
                    competition: selectedCompetition,
                    competitionController: competitionController,
                  ));

      final categoryId = competitionController.getCategoryIdByName(
        row.category.value,
      );
      if (categoryId == null) {
        errorMessage.value = 'Invalid category selected';
        return false;
      }

      final groupId =
          await competitionController.resolveGroupIdByName(row.group.value);
      if (groupId == null) {
        errorMessage.value = 'Invalid group selected';
        return false;
      }

      // Stage is optional (e.g. online challenges): null lets the backend
      // derive it from the competition's stage–group mapping.
      final stageId = (stageName == null || stageName.isEmpty)
          ? null
          : competitionController.getStageIdByName(stageName);

      final age = app_date_utils.AppDateUtils.calculateAge(
        row.dateOfBirth.value!,
      );
      final dobString =
          '${row.dateOfBirth.value!.year}-'
          '${row.dateOfBirth.value!.month.toString().padLeft(2, '0')}-'
          '${row.dateOfBirth.value!.day.toString().padLeft(2, '0')}';
      final bulkCount = filledBulkCountForCategory(row);
      final mode = row.categoryMode.value.trim().isEmpty
          ? ''
          : RegistrationCategoryOption.normalizeMode(row.categoryMode.value);
      final payableRupees = payOnline
          ? competitionController.resolveCategoryPayableFeeRupees(
              selectedEventId.value,
              categoryId,
              spotRegistration: isSpotRegistration.value,
              bulkCategoryCount: bulkCount,
              categoryMode: mode,
            )
          : 0.0;

      final registrationData = <String, dynamic>{
        'competitionId': competitionId,
        'dateOfBirth': dobString,
        'age': age,
        'categoryId': categoryId,
        'stageId': stageId,
        'registrationCategory': registrationCategory.value,
        'participantName': row.nameController.text.trim().toUpperCase(),
        'participantPhone': row.phoneController.text.trim(),
        'sex': row.gender.value,
        'groupId': groupId,
        'paymentMode': paymentMode,
        'isSpotRegistration': isSpotRegistration.value,
        'optForECertificate': true,
        'bulkCategoryCount': bulkCount,
      };
      if (mode.isNotEmpty) {
        registrationData['categoryMode'] = mode;
      }
      if (isInstitutionalRegistrationCategory) {
        registrationData['yogaTeacherName'] =
            bulkYogaTeacherNameController.text.trim();
        registrationData['institutionId'] = institutionId;
        registrationData['yogaTeacherCell'] =
            bulkYogaTeacherCellController.text.trim();
      } else {
        final yogaName = bulkYogaTeacherNameController.text.trim();
        final yogaCell = bulkYogaTeacherCellController.text.trim();
        if (yogaName.isNotEmpty) {
          registrationData['yogaTeacherName'] = yogaName;
        }
        if (yogaCell.isNotEmpty) {
          registrationData['yogaTeacherCell'] = yogaCell;
        }
        if (needsPostalAddress) {
          registrationData['postalAddress'] =
              row.addressController.text.trim();
        }
      }
      prepared.add((
        row: row,
        data: registrationData,
        categoryId: categoryId,
        mode: mode,
        bulkCount: bulkCount,
        stageName: stageName ?? '',
        payableRupees: payableRupees,
      ));
    }

    final totalPaise = prepared.fold<int>(
      0,
      (sum, item) => sum + (item.payableRupees * 100).round(),
    );
    final collectOnline = payOnline && totalPaise >= 100;
    if (collectOnline) {
      isLoading.value = true;
      errorMessage.value = '';
      try {
        for (final item in prepared) {
          final validation = await _participantRepository
              .validateParticipantRegistration(registrationData: item.data);
          if (!validation.success) {
            isLoading.value = false;
            errorMessage.value = validation.message ??
                'Please fix the registration details before payment.';
            return false;
          }
        }
      } catch (e) {
        isLoading.value = false;
        errorMessage.value = 'Unable to validate registration: ${e.toString()}';
        return false;
      }
      isLoading.value = false;
    }

    // Save-first: every participant is stored (payment PENDING) before checkout,
    // then one payment covers all of them. A failed / interrupted payment keeps
    // the registrations so they can be paid again or enabled by an admin.
    var savedCount = 0;
    final payableIds = <int>[];
    try {
      isLoading.value = true;
      errorMessage.value = '';

      for (final item in prepared) {
        final response = await _participantRepository
            .createParticipantRegistration(
              registrationData: item.data,
              photoFile: item.row.photoFile.value,
              photoXFile: item.row.photoXFile.value,
            );
        if (!response.success) {
          isLoading.value = false;
          errorMessage.value = savedCount == 0
              ? (response.message ?? 'Failed to register participant')
              : '$savedCount of ${prepared.length} participants were saved. ${response.message ?? ''}';
          SnackbarHelper.showErrorMessage(errorMessage.value);
          if (payableIds.isNotEmpty) {
            bulkPendingPaymentIds.assignAll(payableIds);
          }
          return false;
        }
        item.row.isRegistered.value = true;
        if (item.row.stage.value.isEmpty && item.stageName.isNotEmpty) {
          item.row.stage.value = item.stageName;
        }
        savedCount++;
        final regId = _extractRegistrationId(response.data);
        if (collectOnline &&
            regId != null &&
            (item.payableRupees * 100).round() >= 100) {
          payableIds.add(regId);
        }
      }
      isLoading.value = false;
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'Error registering participant: ${e.toString()}';
      SnackbarHelper.showErrorMessage(errorMessage.value);
      if (payableIds.isNotEmpty) {
        bulkPendingPaymentIds.assignAll(payableIds);
      }
      return false;
    }

    var paid = true;
    if (payableIds.isNotEmpty) {
      paid = await _payBulkRegistrations(payableIds);
    }

    errorMessage.value = '';
    if (selectedEventId.value.isNotEmpty) {
      await loadParticipantsByEventId(
        selectedEventId.value,
        resetPage: true,
      );
    }
    if (!paid) {
      final err = registrationPaymentController.paymentError.value;
      errorMessage.value =
          '$savedCount participant(s) saved, but the payment is not completed'
          '${err.isNotEmpty ? ' ($err)' : ''}. Use "Pay now" to finish, or '
          'show the payment proof to the admin.';
      SnackbarHelper.showErrorMessage(errorMessage.value);
      return false;
    }
    await _showBulkRegistrationCompletedDialog(savedCount);
    resetBulkRegistrationForm();
    return true;
  }

  /// Saved bulk registrations whose single payment has not completed.
  final RxList<int> bulkPendingPaymentIds = <int>[].obs;

  Future<bool> _payBulkRegistrations(List<int> ids) async {
    final result = await registrationPaymentController.payForSavedRegistrations(
      registrationIds: ids,
      description: 'Competition registration fee for ${ids.length} participant(s)',
    );
    if (result != null) {
      bulkPendingPaymentIds.clear();
      return true;
    }
    bulkPendingPaymentIds.assignAll(ids);
    return false;
  }

  /// "Pay now" for bulk registrations that were saved but not paid.
  Future<bool> retryBulkPendingPayment() async {
    if (bulkPendingPaymentIds.isEmpty) return false;
    final ids = List<int>.from(bulkPendingPaymentIds);
    final ok = await _payBulkRegistrations(ids);
    if (selectedEventId.value.isNotEmpty) {
      await loadParticipantsByEventId(selectedEventId.value, resetPage: true);
    }
    if (ok) {
      errorMessage.value = '';
      await _showBulkRegistrationCompletedDialog(ids.length);
      resetBulkRegistrationForm();
    } else {
      final err = registrationPaymentController.paymentError.value;
      errorMessage.value =
          'Payment is not completed${err.isNotEmpty ? ' ($err)' : ''}. '
          'The participants stay saved — try again or show the payment proof to the admin.';
    }
    return ok;
  }

  /// GetX dialogs need [GetMaterialApp]. This app uses GoRouter, so a missing
  /// overlay throws "Unexpected null value" after a successful save.
  Future<void> _showBulkRegistrationCompletedDialog(int savedCount) async {
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    await AppDialog.show(
      context,
      title: 'Registration completed',
      message: '$savedCount participant(s) registered successfully.',
      confirmText: 'OK',
    );
  }

  Future<void> submitBulkRegistration() async {
    if (selectedEventId.value.isEmpty) {
      errorMessage.value = 'Please select a competition';
      return;
    }

    if (isInstitutionalRegistrationCategory) {
      if (bulkYogaTeacherNameController.text.trim().isEmpty) {
        errorMessage.value = 'Please enter yoga teacher name';
        return;
      }

      if (bulkYogaTeacherCellController.text.trim().isEmpty) {
        errorMessage.value = 'Please enter yoga teacher cell number';
        return;
      }

      if (bulkInstitutionNameController.text.trim().isEmpty) {
        errorMessage.value = 'Please enter institution name';
        return;
      }
    }

    // Validate at least one row has data
    final validRows = bulkRegistrationRows.where((row) => row.isValid).toList();
    if (validRows.isEmpty) {
      final missingPhoto = bulkRegistrationRows.any(
        (row) =>
            !row.hasPhoto &&
            (row.nameController.text.trim().isNotEmpty ||
                row.dateOfBirth.value != null ||
                row.gender.value.isNotEmpty ||
                row.group.value.isNotEmpty),
      );
      errorMessage.value = missingPhoto
          ? "Participant's photo is required"
          : 'Please enter at least one participant';
      return;
    }

    try {
      isLoading.value = true;
      errorMessage.value = '';

      int successCount = 0;
      int failureCount = 0;

      for (final row in validRows) {
        final age = app_date_utils.AppDateUtils.calculateAge(
          row.dateOfBirth.value!,
        );

        final participant = ParticipantModel(
          participantName: row.nameController.text.trim().toUpperCase(),
          participantPhone: row.phoneController.text.trim(),
          dateOfBirth: row.dateOfBirth.value!,
          age: age,
          gender: row.gender.value,
          category: row.category.value,
          standard: row.group.value,
          schoolName: bulkInstitutionNameController.text.trim(),
          address: '', // Not required in bulk registration
          yogaMasterName: bulkYogaTeacherNameController.text.trim(),
          yogaMasterContact: bulkYogaTeacherCellController.text.trim(),
          registrationCategory: registrationCategory.value,
        );

        final success = await createParticipant(
          participant: participant,
          photoFile: row.photoFile.value,
          photoXFile: row.photoXFile.value,
          eventId: selectedEventId.value,
        );

        if (success) {
          successCount++;
        } else {
          failureCount++;
        }
      }

      isLoading.value = false;

      if (successCount > 0) {
        Get.snackbar(
          'Success',
          '$successCount participant(s) registered successfully${failureCount > 0 ? '. $failureCount failed.' : ''}',
          backgroundColor: Colors.green,
          colorText: Colors.white,
        );
        resetBulkRegistrationForm();
        await loadParticipantsByEventId(selectedEventId.value, resetPage: true);
      } else {
        errorMessage.value = 'Failed to register participants';
        Get.snackbar(
          'Error',
          errorMessage.value,
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      isLoading.value = false;
      errorMessage.value = 'Error registering participants: ${e.toString()}';
      Get.snackbar(
        'Error',
        errorMessage.value,
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  @override
  void onClose() {
    // See CompetitionController.onClose — avoid dispose during logout teardown.
    bulkRegistrationRows.clear();
    super.onClose();
  }

  /// Load user's registrations for a specific event
  Future<void> loadMyRegistrations(String eventId) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final filter = ParticipantFilterRequest(page: 0, size: 50);
      final response = await _participantRepository.getParticipantsByEventId(
        eventId: eventId,
        filter: filter,
      );

      if (response.success && response.data != null) {
        myRegistrations.value = response.data!.participants;
      } else {
        errorMessage.value = response.message ?? 'Failed to load registrations';
      }

      isLoading.value = false;
    } catch (e) {
      errorMessage.value = 'Failed to load registrations: ${e.toString()}';
      isLoading.value = false;
    }
  }

  /// Loads competitions (if needed), picks a default event, then loads participants
  /// for the list tab. Safe to call from initState / tab switch (single-flight).
  Future<void> ensureParticipantsListLoaded(
    CompetitionController competitionController, {
    bool forceReload = false,
  }) async {
    if (_ensureParticipantsListRunning) return;
    _ensureParticipantsListRunning = true;
    try {
      if (competitionController.competitions.isEmpty) {
        await competitionController.ensureRegistrationCompetitionChoicesLoaded();
      }

      var eventId = selectedEventId.value;
      if (eventId.isEmpty) {
        final withId = competitionController.competitions
            .where((c) => c.id != null)
            .toList();
        if (withId.isNotEmpty) {
          eventId = withId.first.id!;
          selectedEventId.value = eventId;
        }
      }

      if (eventId.isEmpty) return;

      final needsLoad =
          forceReload ||
          participants.isEmpty ||
          _lastParticipantsListEventId != eventId;
      if (!needsLoad) return;

      await loadParticipantsByEventId(
        eventId,
        resetPage: true,
        replaceItems: true,
      );
      _lastParticipantsListEventId = eventId;
    } finally {
      _ensureParticipantsListRunning = false;
    }
  }

  Future<void> loadParticipantsByEventId(
    String eventId, {
    ParticipantFilterRequest? filter,
    bool resetPage = false,
    bool replaceItems = false,
  }) async {
    try {
      isLoading.value = true;
      listErrorMessage.value = '';

      // Reset page if needed
      if (resetPage) {
        currentPage.value = 1;
      }

      // Convert 1-indexed currentPage to 0-indexed API page
      final apiPage = currentPage.value > 0 ? currentPage.value - 1 : 0;
      final competitionId = int.tryParse(eventId);

      if (competitionId == null) {
        listErrorMessage.value = 'Invalid competition ID';
        isLoading.value = false;
        return;
      }

      // Use search query if available
      final searchTerm = searchQuery.value.isNotEmpty
          ? searchQuery.value
          : null;

      final response = await _participantRepository
          .listParticipantRegistrations(
            search: searchTerm,
            competitionId: competitionId,
            page: apiPage,
            limit: 20,
            sortBy: sortBy.value,
            order: sortOrder.value,
          );

      if (response.success && response.data != null) {
        final data = response.data!;

        // The API response structure: { "data": { "registrations": [...], "pagination": {...} } }
        // But APIService already extracts the "data" field, so we get { "registrations": [...], "pagination": {...} }
        final registrations = data['registrations'] as List<dynamic>?;
        final pagination = data['pagination'] as Map<String, dynamic>?;

        if (registrations != null) {
          // Convert registration data to ParticipantModel
          final participantList = registrations.map((reg) {
            return _mapRegistrationToParticipant(reg as Map<String, dynamic>);
          }).toList();

          // When navigating with explicit pagination controls, we want to replace the list
          // with the selected page's items (not append like infinite scroll).
          final shouldReplace =
              resetPage || replaceItems || currentPage.value == 1;

          if (shouldReplace) {
            participants.value = participantList;
          } else {
            // Append for pagination
            participants.addAll(participantList);
          }
        } else {
          if (resetPage || currentPage.value == 1) {
            participants.clear();
          }
        }

        // Update pagination info
        if (pagination != null) {
          currentPage.value = (pagination['page'] as int? ?? 0) + 1;
          totalPages.value = pagination['totalPages'] as int? ?? 0;
          totalItems.value = pagination['total'] as int? ?? 0;
          hasMorePages.value = currentPage.value < totalPages.value;
        } else {
          // Fallback pagination if not provided
          if (registrations != null) {
            if (registrations.length < 20) {
              totalPages.value = currentPage.value;
            } else {
              totalPages.value = currentPage.value + 1;
            }
            totalItems.value = registrations.length;
          }
        }
      } else {
        listErrorMessage.value =
            response.message ?? 'Failed to load participants';
        if (resetPage || currentPage.value == 1) {
          participants.clear();
        }
      }

      isLoading.value = false;
    } catch (e) {
      listErrorMessage.value = 'An error occurred: ${e.toString()}';
      isLoading.value = false;
    }
  }

  // Map registration response to ParticipantModel
  // Also stores institutionId for edit mode
  ParticipantModel _mapRegistrationToParticipant(Map<String, dynamic> reg) {
    String? mappedInstitutionId;
    if (reg['institutionId'] != null) {
      mappedInstitutionId = reg['institutionId']?.toString();
    } else if (reg['institution_id'] != null) {
      mappedInstitutionId = reg['institution_id']?.toString();
    } else if (reg['institution'] != null && reg['institution'] is Map) {
      final institution = reg['institution'] as Map<String, dynamic>;
      if (institution['id'] != null) {
        mappedInstitutionId = institution['id']?.toString();
      }
    }
    // Keep for edit/view form init (last mapped row wins when listing).
    participantInstitutionId.value = mappedInstitutionId;

    final rawRegCategory =
        (reg['registrationCategory'] ?? reg['registration_category'])
            ?.toString()
            .trim()
            .toUpperCase();
    final mappedRegistrationCategory = rawRegCategory == 'OPEN'
        ? 'OPEN'
        : (rawRegCategory == 'INSTITUTIONAL'
              ? 'INSTITUTIONAL'
              : ((mappedInstitutionId == null || mappedInstitutionId.isEmpty)
                    ? 'OPEN'
                    : 'INSTITUTIONAL'));

    // Parse date of birth
    DateTime dob;
    if (reg['dateOfBirth'] != null) {
      try {
        dob = DateTime.parse(reg['dateOfBirth'] as String);
      } catch (e) {
        print('Error parsing dateOfBirth: $e');
        dob = DateTime.now(); // Fallback
      }
    } else {
      dob = DateTime.now(); // Fallback
    }

    // Parse createdAt
    DateTime createdAt;
    if (reg['createdAt'] != null) {
      try {
        createdAt = DateTime.parse(reg['createdAt'] as String);
      } catch (e) {
        createdAt = DateTime.now();
      }
    } else {
      createdAt = DateTime.now();
    }

    // Parse updatedAt
    DateTime? updatedAt;
    if (reg['updatedAt'] != null) {
      try {
        updatedAt = DateTime.parse(reg['updatedAt'] as String);
      } catch (e) {
        updatedAt = null;
      }
    }

    return ParticipantModel(
      id: reg['id']?.toString(),
      participantName: reg['participantName'] as String? ?? '',
      dateOfBirth: dob,
      age: reg['age'] as int? ?? 0,
      gender: _normalizeGender(
        reg['sex'] as String? ?? reg['gender'] as String?,
      ),
      category:
          reg['categoryName'] as String? ?? reg['category'] as String? ?? '',
      standard: reg['groupName'] as String? ?? reg['standard'] as String? ?? '',
      schoolName:
          reg['institutionName'] as String? ??
          reg['schoolName'] as String? ??
          '',
      address: (reg['postalAddress'] ?? reg['address'])?.toString() ?? '',
      yogaMasterName:
          reg['yogaTeacherName'] as String? ??
          reg['yogaMasterName'] as String? ??
          '',
      yogaMasterContact:
          reg['yogaTeacherCell'] as String? ??
          reg['yogaMasterContact'] as String? ??
          '',
      participantPhone:
          reg['participantPhone']?.toString() ??
          reg['participant_phone']?.toString() ??
          '',
      photoUrl: reg['photo'] as String?,
      bonafiedCertificate:
          reg['bonafiedCertificate'] as String? ??
          reg['bonafied_certificate'] as String?,
      participantCode:
          reg['participantCode'] as String? ??
          reg['participant_code'] as String?,
      registrationNo:
          reg['registrationNo'] as String? ??
          reg['registration_no'] as String? ??
          reg['registrationNumber'] as String? ??
          reg['registration_number'] as String?,
      paymentCode:
          reg['paymentCode'] as String? ?? reg['payment_code'] as String?,
      status: reg['status'] as String?,
      createdAt: createdAt,
      updatedAt: updatedAt,
      createdBy: reg['createdBy']?.toString(),
      updatedBy: reg['updatedBy']?.toString(),
      eventId: reg['competitionId']?.toString(),
      isSpotRegistration:
          _parseRegBool(reg['isSpotRegistration']) ||
          _parseRegBool(reg['is_spot_registration']) ||
          _parseRegBool(reg['spotRegistration']),
      optForECertificate:
          _parseRegBool(reg['optForECertificate']) ||
          _parseRegBool(reg['opt_for_e_certificate']),
      isUpgrade:
          _parseRegBool(reg['isUpgrade']) ||
          _parseRegBool(reg['is_upgrade']),
      upgradeFromRegistrationId: reg['upgradeFromRegistrationId'] is int
          ? reg['upgradeFromRegistrationId'] as int
          : int.tryParse(
              reg['upgradeFromRegistrationId']?.toString() ??
                  reg['upgrade_from_registration_id']?.toString() ??
                  '',
            ),
      upgradeFromCategoryId: reg['upgradeFromCategoryId'] is int
          ? reg['upgradeFromCategoryId'] as int
          : int.tryParse(
              reg['upgradeFromCategoryId']?.toString() ??
                  reg['upgrade_from_category_id']?.toString() ??
                  '',
            ),
      stageId: reg['stageId'] is int
          ? reg['stageId'] as int
          : int.tryParse(reg['stageId']?.toString() ?? ''),
      categoryId: reg['categoryId'] is int
          ? reg['categoryId'] as int
          : int.tryParse(reg['categoryId']?.toString() ?? ''),
      groupId: reg['groupId'] is int
          ? reg['groupId'] as int
          : int.tryParse(reg['groupId']?.toString() ?? ''),
      categoryMode: () {
        final raw = (reg['categoryMode'] ?? reg['category_mode'])
            ?.toString()
            .trim()
            .toUpperCase();
        return raw == 'ONLINE' || raw == 'OFFLINE' ? raw : null;
      }(),
      paymentMode: reg['paymentMode']?.toString(),
      paymentProofPath: reg['paymentProofPath']?.toString(),
      paymentStatus:
          (reg['paymentStatus'] ?? reg['payment_status'])?.toString(),
      amount: () {
        final raw = reg['amount'];
        if (raw is num) return raw.toDouble();
        return double.tryParse(raw?.toString() ?? '');
      }(),
      registrationCategory: mappedRegistrationCategory,
    );
  }

  String _normalizeRegistrationPaymentMode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'GPAY';
    final upper = raw.trim().toUpperCase();
    if (upper == 'CASH') return 'CASH';
    if (upper == 'GPAY') return 'GPAY';
    if (upper == 'ONLINE') return 'ONLINE';
    return upper;
  }

  void _applyPaymentFieldsForEdit(ParticipantModel participant) {
    paymentProofImage.value = null;
    existingPaymentProofPath.value = '';
    selectedPaymentMode.value = 'GPAY';
    final mode = participant.paymentMode;
    if (mode != null && mode.trim().isNotEmpty) {
      selectedPaymentMode.value = _normalizeRegistrationPaymentMode(mode);
    }
    final proof = participant.paymentProofPath?.trim();
    if (proof != null && proof.isNotEmpty) {
      existingPaymentProofPath.value = proof;
    }
  }

  /// Normalize API/UI gender variants into values used by the form radio group.
  /// The form expects exactly 'MALE' or 'FEMALE' (empty string means "not selected").
  String _normalizeGender(String? raw) {
    if (raw == null) return '';
    final v = raw.trim();
    if (v.isEmpty) return '';
    final upper = v.toUpperCase();

    // Common backend variants
    if (upper == 'MALE' || upper == 'M' || upper == 'BOY' || upper == 'B') {
      return 'MALE';
    }
    if (upper == 'FEMALE' || upper == 'F' || upper == 'GIRL' || upper == 'G') {
      return 'FEMALE';
    }

    // Handle title-case variants like "Male"/"Female"
    if (upper.startsWith('MALE')) return 'MALE';
    if (upper.startsWith('FEMALE')) return 'FEMALE';

    return '';
  }

  bool _parseRegBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) return value.toLowerCase() == 'true' || value == '1';
    return false;
  }

  // Sorting methods
  void setSorting(String newSortBy, String newOrder) {
    sortBy.value = newSortBy;
    sortOrder.value = newOrder;
    final eventId = selectedEventId.value;
    if (eventId.isNotEmpty) {
      loadParticipantsByEventId(eventId, resetPage: true);
    }
  }

  // Pagination methods
  void nextPage() {
    if (currentPage.value < totalPages.value) {
      currentPage.value++;
      final eventId = selectedEventId.value;
      if (eventId.isNotEmpty) {
        loadParticipantsByEventId(eventId, replaceItems: true);
      }
    }
  }

  void previousPage() {
    if (currentPage.value > 1) {
      currentPage.value--;
      final eventId = selectedEventId.value;
      if (eventId.isNotEmpty) {
        loadParticipantsByEventId(eventId, replaceItems: true);
      }
    }
  }

  void goToPage(int page) {
    if (page >= 1 && page <= totalPages.value) {
      currentPage.value = page;
      final eventId = selectedEventId.value;
      if (eventId.isNotEmpty) {
        loadParticipantsByEventId(eventId, replaceItems: true);
      }
    }
  }

  Future<void> loadNextPage(String eventId) async {
    if (hasMorePages.value && !isLoading.value) {
      currentPage.value++;
      await loadParticipantsByEventId(eventId, resetPage: false);
    }
  }

  void resetFilter() {
    currentFilter.value = ParticipantFilterRequest();
    currentPage.value = 1;
    totalPages.value = 1;
    totalItems.value = 0;
    hasMorePages.value = false;
    participants.clear();
  }

  Future<bool> createParticipant({
    required ParticipantModel participant,
    File? photoFile,
    XFile? photoXFile,
    required String eventId,
  }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await _participantRepository.createParticipant(
        participant: participant,
        photoFile: photoFile,
        photoXFile: photoXFile,
        eventId: eventId,
      );

      if (response.success && response.data != null) {
        participants.add(response.data!);
        isLoading.value = false;
        return true;
      } else {
        errorMessage.value = response.message ?? 'Failed to create participant';
        isLoading.value = false;
        return false;
      }
    } catch (e) {
      errorMessage.value = 'An error occurred: ${e.toString()}';
      isLoading.value = false;
      return false;
    }
  }

  Future<bool> updateParticipant({
    required String id,
    required ParticipantModel participant,
    dynamic photoFile, // File on mobile, null on web
    XFile? photoXFile,
  }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await _participantRepository.updateParticipant(
        id: id,
        participant: participant,
        photoFile: photoFile,
        photoXFile: photoXFile,
      );

      if (response.success && response.data != null) {
        final index = participants.indexWhere((p) => p.id == id);
        if (index != -1) {
          participants[index] = response.data!;
        }
        isLoading.value = false;
        return true;
      } else {
        errorMessage.value = response.message ?? 'Failed to update participant';
        isLoading.value = false;
        return false;
      }
    } catch (e) {
      errorMessage.value = 'An error occurred: ${e.toString()}';
      isLoading.value = false;
      return false;
    }
  }

  Future<bool> deleteParticipant(String id) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      // Use the new registration API for deletion
      final response = await _participantRepository
          .deleteParticipantRegistration(id);

      if (response.success) {
        participants.removeWhere((p) => p.id == id);
        isLoading.value = false;
        return true;
      } else {
        errorMessage.value = response.message ?? 'Failed to delete participant';
        isLoading.value = false;
        return false;
      }
    } catch (e) {
      errorMessage.value = 'An error occurred: ${e.toString()}';
      isLoading.value = false;
      return false;
    }
  }

  Future<bool> updateScores({
    required String id,
    required Map<String, double> juryScores,
  }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await _participantRepository.updateScores(
        id: id,
        juryScores: juryScores,
      );

      if (response.success && response.data != null) {
        final index = participants.indexWhere((p) => p.id == id);
        if (index != -1) {
          participants[index] = response.data!;
        }
        isLoading.value = false;
        return true;
      } else {
        errorMessage.value = response.message ?? 'Failed to update scores';
        isLoading.value = false;
        return false;
      }
    } catch (e) {
      errorMessage.value = 'An error occurred: ${e.toString()}';
      isLoading.value = false;
      return false;
    }
  }

  Future<ApiResponse<ScoreResponseModel>> getParticipantScoresByEventId(
    String eventId,
  ) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await _participantRepository
          .getParticipantScoresByEventId(eventId);

      isLoading.value = false;
      return response;
    } catch (e) {
      errorMessage.value = 'An error occurred: ${e.toString()}';
      isLoading.value = false;
      return ApiResponse(
        success: false,
        message: 'Error fetching scores: ${e.toString()}',
      );
    }
  }

  Future<ApiResponse<SingleParticipantScoreResponseModel>>
  getParticipantScoresByParticipantId(
    String eventId,
    String participantId,
  ) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await _participantRepository
          .getParticipantScoresByParticipantId(eventId, participantId);

      isLoading.value = false;
      return response;
    } catch (e) {
      errorMessage.value = 'An error occurred: ${e.toString()}';
      isLoading.value = false;
      return ApiResponse(
        success: false,
        message: 'Error fetching participant score: ${e.toString()}',
      );
    }
  }

  Future<ApiResponse<Map<String, dynamic>>> saveScores({
    required String eventId,
    required List<Map<String, dynamic>> scoreOfParticipants,
  }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await _participantRepository.saveScores(
        eventId: eventId,
        scoreOfParticipants: scoreOfParticipants,
      );

      isLoading.value = false;
      return response;
    } catch (e) {
      errorMessage.value = 'An error occurred: ${e.toString()}';
      isLoading.value = false;
      return ApiResponse(
        success: false,
        message: 'Error saving scores: ${e.toString()}',
      );
    }
  }

  Future<bool> updateParticipantStatus(String id, String status) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await _participantRepository.updateParticipantStatus(
        id: id,
        status: status,
      );

      if (response.success) {
        // Note: Participants reload should be handled by the calling screen with eventId
        Get.snackbar(
          'Success',
          'Participant status updated to ${status.toUpperCase()}',
        );
        isLoading.value = false;
        return true;
      } else {
        errorMessage.value =
            response.message ?? 'Failed to update participant status';
        Get.snackbar('Error', errorMessage.value);
        isLoading.value = false;
        return false;
      }
    } catch (e) {
      errorMessage.value =
          'Failed to update participant status: ${e.toString()}';
      Get.snackbar('Error', errorMessage.value);
      isLoading.value = false;
      return false;
    }
  }

  void setSelectedParticipant(ParticipantModel? participant) {
    selectedParticipant.value = participant;
  }

  // Form management methods
  Future<void> pickImage() async {
    await pickParticipantPhoto(ImageSource.gallery);
  }

  Future<void> takePhoto() async {
    await pickParticipantPhoto(ImageSource.camera);
  }

  /// Pick or capture participant photo (gallery or camera).
  Future<void> pickParticipantPhoto(
    ImageSource source, {
    BuildContext? context,
  }) async {
    try {
      final XFile? file = await PhotoCaptureService.pickImage(
        source: source,
        context: context,
        imageQuality: 85,
      );

      if (file == null) return;

      final processed = await PhotoUploadProcessor.processXFile(file);
      if (processed == null) return;

      selectedImage.value = processed.xFile;
      if (!kIsWeb) {
        photoFile.value = processed.file;
      } else {
        photoFile.value = null;
      }
      existingPhotoUrl.value = '';
      showPhotoError.value = false;
      errorMessage.value = '';
    } on PhotoUploadException catch (e) {
      final message = e.message;
      if (context != null && context.mounted) {
        SnackbarHelper.showError(context, message);
      } else {
        errorMessage.value = message;
      }
    } catch (e) {
      final message = source == ImageSource.camera
          ? 'Failed to take photo: ${e.toString()}'
          : 'Failed to pick image: ${e.toString()}';
      if (context != null && context.mounted) {
        SnackbarHelper.showError(context, message);
      } else {
        errorMessage.value = message;
      }
    }
  }

  Future<void> selectDateOfBirth(BuildContext context) async {
    // Use existing dateOfBirth if available, otherwise default to 10 years ago
    final DateTime initialDate =
        dateOfBirth.value ??
        DateTime.now().subtract(const Duration(days: 365 * 10));

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'Select Date of Birth',
    );

    if (picked != null) {
      dateOfBirth.value = picked;
    }
  }

  void setGender(String? value) {
    gender.value = _normalizeGender(value);
  }

  void toggleCategory(String categoryValue) {
    if (selectedCategories.contains(categoryValue)) {
      selectedCategories.remove(categoryValue);
    } else {
      selectedCategories.add(categoryValue);
    }
  }

  bool isCategorySelected(String categoryValue) {
    return selectedCategories.contains(categoryValue);
  }

  void setStandard(String? value) {
    standard.value = value ?? '';
  }

  void toggleViewMode(bool showList) {
    isListView.value = showList;
    if (showList) {
      errorMessage.value = '';
      final competitionController = Get.isRegistered<CompetitionController>()
          ? Get.find<CompetitionController>()
          : Get.put(CompetitionController());
      unawaited(ensureParticipantsListLoaded(competitionController));
    } else {
      listErrorMessage.value = '';
    }
  }

  void _renewRegistrationFormKey() {
    formKey = GlobalKey<FormState>();
    nameFieldKey = GlobalKey();
    phoneFieldKey = GlobalKey();
    dateOfBirthFieldKey = GlobalKey();
    genderFieldKey = GlobalKey();
    photoFieldKey = GlobalKey();
    categoryFieldKey = GlobalKey();
    groupFieldKey = GlobalKey();
    institutionFieldKey = GlobalKey();
    yogaTeacherNameFieldKey = GlobalKey();
    yogaTeacherCellFieldKey = GlobalKey();
    postalAddressFieldKey = GlobalKey();
    termsFieldKey = GlobalKey();
    formResetTrigger.value = formResetTrigger.value + 1;
  }

  void resetForm() {
    _suppressRegistrationValidate = true;
    _registrationSubmitOwner = Object();
    isLoading.value = false;

    // Clear all reactive values first - this will trigger Obx rebuilds
    dateOfBirth.value = null;
    gender.value = '';
    registrationCategory.value = 'INSTITUTIONAL';
    optForECertificate.value = true;
    termsAccepted.value = false;
    showTermsError.value = false;
    showPhotoError.value = false;
    selectedCategories.clear();
    selectedCategoryMode.value = '';
    selectedStage.value = '';
    standard.value = '';
    photoFile.value = null;
    selectedImage.value = null;
    existingPhotoUrl.value = '';
    _clearBonafideCertificateFiles();
    selectedPaymentMode.value = 'GPAY';
    paymentProofImage.value = null;
    existingPaymentProofPath.value = '';
    selectedInstitutionId.value = null;
    selectedInstitution.value = null;
    participantInstitutionId.value = null;
    institutionSuggestions.clear(); // Clear institution suggestions
    _resetInstitutionSearchFilters();

    // Clear all text controllers - set to empty string explicitly
    nameController.text = '';
    participantPhoneController.text = '';
    schoolNameController.text = '';
    addressController.text = '';
    yogaMasterNameController.text = '';
    yogaMasterContactController.text = '';

    // Clear other state
    errorMessage.value = '';
    registrationPaymentController.resetPaymentState();
    participantToEdit.value = null;
    isLoadingParticipant.value = false;
    isViewMode.value = false;

    institutionFieldRevision.value = 0;

    // Fresh Form + remount fields (see KeyedSubtree in form screen).
    _renewRegistrationFormKey();

    // Don't clear selectedEventId - keep the competition selected for convenience
    // selectedEventId.value = '';

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _suppressRegistrationValidate = false;
    });
  }

  /// Initialize form for registration screen
  /// Handles reset logic for both new registration and edit mode
  void initializeRegistrationForm(String? participantId) {
    if (participantId != null && participantId.isNotEmpty) {
      // For edit mode: only reset if this is a different participant
      final currentEditId = participantToEdit.value?.id;
      if (currentEditId != participantId) {
        // Clear all form data first
        _clearFormData();

        // Fetch participant data after first frame
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (formKey.currentState != null && formKey.currentContext != null) {
            formKey.currentState?.reset();
            fetchParticipantById(participantId);
          }
        });
      }
    } else {
      // For new registration: always reset form
      _clearFormData();

      // Reset form state after first frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (formKey.currentState != null && formKey.currentContext != null) {
          formKey.currentState?.reset();
        }
      });
    }
  }

  /// Initialize form for edit — loads full registration (incl. payment proof) from API.
  void initializeFormFromModel(ParticipantModel participant) {
    isBulkMode.value = false;
    if (participant.id != null && participant.id!.isNotEmpty) {
      unawaited(fetchParticipantById(participant.id!));
      return;
    }
    _clearFormData();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (formKey.currentState != null && formKey.currentContext != null) {
        formKey.currentState?.reset();
        initializeFormForEdit(participant);
      }
    });
  }

  /// Clear all form controllers and reactive values
  void _clearFormData() {
    nameController.clear();
    participantPhoneController.clear();
    schoolNameController.clear();
    addressController.clear();
    yogaMasterNameController.clear();
    yogaMasterContactController.clear();
    _resetInstitutionSearchFilters();
    dateOfBirth.value = null;
    gender.value = '';
    registrationCategory.value = 'INSTITUTIONAL';
    optForECertificate.value = true;
    termsAccepted.value = false;
    showTermsError.value = false;
    showPhotoError.value = false;
    isSpotRegistration.value = false;
    selectedCategories.clear();
    selectedCategoryMode.value = '';
    selectedStage.value = '';
    standard.value = '';
    photoFile.value = null;
    selectedImage.value = null;
    errorMessage.value = '';
    existingPhotoUrl.value = '';
    _clearBonafideCertificateFiles();
    existingPaymentProofPath.value = '';
    paymentProofImage.value = null;
    selectedInstitutionId.value = null;
    selectedInstitution.value = null;
    participantInstitutionId.value = null;
    isLoadingParticipant.value = false;
    participantToEdit.value = null;
    isViewMode.value = false;
  }

  /// Load registration from API and open the form in read-only view mode.
  Future<bool> loadRegistrationForView(String registrationId) async {
    try {
      isLoadingParticipant.value = true;
      errorMessage.value = '';
      isListView.value = false;

      final response = await _participantRepository
          .getParticipantRegistrationById(registrationId);

      if (response.success && response.data != null) {
        final reg = response.data!['registration'];
        if (reg is Map<String, dynamic>) {
          initializeFormForView(_mapRegistrationToParticipant(reg));
          isLoadingParticipant.value = false;
          return true;
        }
        errorMessage.value = 'Invalid participant registration response';
        isLoadingParticipant.value = false;
        return false;
      }

      errorMessage.value =
          response.message ?? 'Failed to fetch participant details';
      isLoadingParticipant.value = false;
      return false;
    } catch (e) {
      errorMessage.value = 'Error loading participant: ${e.toString()}';
      isLoadingParticipant.value = false;
      return false;
    }
  }

  /// Fetch participant details by ID from API
  Future<bool> fetchParticipantById(String participantId) async {
    try {
      isLoadingParticipant.value = true;
      errorMessage.value = '';

      final response = await _participantRepository
          .getParticipantRegistrationById(participantId);

      if (response.success && response.data != null) {
        final reg = response.data!['registration'];
        if (reg is Map<String, dynamic>) {
          initializeFormForEdit(_mapRegistrationToParticipant(reg));
          isLoadingParticipant.value = false;
          return true;
        }
        errorMessage.value = 'Invalid participant registration response';
        isLoadingParticipant.value = false;
        return false;
      } else {
        errorMessage.value =
            response.message ?? 'Failed to fetch participant details';
        isLoadingParticipant.value = false;
        return false;
      }
    } catch (e) {
      errorMessage.value = 'Error loading participant: ${e.toString()}';
      isLoadingParticipant.value = false;
      return false;
    }
  }

  /// Initialize form with participant data for viewing (non-editable)
  /// Restores the category dropdown (name + Online/Offline mode) for edit/view.
  /// The same category can be configured both Offline and Online, so the mode
  /// must be restored too — otherwise the dropdown falls back to the first
  /// option with that name (Offline) and saving would switch the registration.
  void _restoreCategorySelection(ParticipantModel participant) {
    selectedCategories.clear();
    selectedCategoryMode.value = '';
    var name = participant.category.trim();
    String? mode = participant.categoryMode?.trim().toUpperCase();
    // Tolerate display labels such as "COMMON (Online)".
    final suffix = RegExp(r'\s*\((online|offline)\)\s*$', caseSensitive: false)
        .firstMatch(name);
    if (suffix != null) {
      mode ??= suffix.group(1)!.toUpperCase();
      name = name.substring(0, suffix.start).trim();
    }
    if (name.isNotEmpty) {
      selectedCategories.add(name);
    }
    if (mode == 'ONLINE' || mode == 'OFFLINE') {
      selectedCategoryMode.value = mode!;
    }
  }

  /// Stage name from the registration's stored stageId, when known.
  String? _stageNameFromParticipant(ParticipantModel participant) {
    final stageId = participant.stageId;
    if (stageId == null) return null;
    try {
      final name = Get.find<CompetitionController>().getStageNameById(stageId);
      return name != null && name.trim().isNotEmpty ? name : null;
    } catch (_) {
      return null;
    }
  }

  void initializeFormForView(ParticipantModel participant) {
    isBulkMode.value = false;
    // Clear all form data first
    _clearFormData();

    // Set view mode flag
    isViewMode.value = true;

    // Initialize form with participant data directly
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (formKey.currentState != null && formKey.currentContext != null) {
        formKey.currentState?.reset();
      }

      print('Initializing form for view: ${participant.participantName}');
      print('Participant ID: ${participant.id}');

      // DO NOT set participantToEdit - this keeps isEditMode as false
      // This ensures all fields remain non-editable

      // Set competition/event ID first (needed for category dropdown)
      if (participant.eventId != null && participant.eventId!.isNotEmpty) {
        selectedEventId.value = participant.eventId!;
      }

      // Use participant registration photo API endpoint to get image URL
      if (participant.id != null && participant.id!.isNotEmpty) {
        // Use the new participant registration photo API with cache-busting
        final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
        final imageUrl = getParticipantRegistrationPhotoUrl(
          participant.id,
          cacheBuster: timestamp,
        );
        existingPhotoUrl.value = imageUrl ?? '';
        _loadExistingBonafideCertificate(participant);

        print('Photo URL from API: ${existingPhotoUrl.value}');
        print('Certificate URL from API: ${existingCertificateUrl.value}');
        print('Bonafide file name: ${bonafideFileName.value}');
        print('Participant ID: ${participant.id}');
        print('Is Edit Mode: ${isEditMode}');
      } else {
        // Fallback to photoUrl if ID is not available
        existingPhotoUrl.value = participant.photoUrl ?? '';
        _loadExistingBonafideCertificate(participant);
        print('Photo URL from model: ${existingPhotoUrl.value}');
      }

      // Set form fields
      nameController.text = participant.participantName;
      participantPhoneController.text = participant.participantPhone;
      final viewInstitutionName = participant.schoolName.trim();
      if (viewInstitutionName.isNotEmpty) {
        schoolNameController.text = viewInstitutionName;
        institutionFieldRevision.value++;
      }
      // Set institution ID from participantInstitutionId (stored from API response)
      if (participantInstitutionId.value != null &&
          participantInstitutionId.value!.isNotEmpty) {
        selectedInstitutionId.value = participantInstitutionId.value;
      }
      addressController.text = participant.address;
      standard.value = participant.standard;
      gender.value = _normalizeGender(participant.gender);
      registrationCategory.value =
          participant.registrationCategory.toUpperCase() == 'OPEN'
          ? 'OPEN'
          : 'INSTITUTIONAL';
      isSpotRegistration.value = participant.isSpotRegistration;
      optForECertificate.value = true;
      dateOfBirth.value = participant.dateOfBirth;

      // Extract stage from group value if it's in the format "GroupName (GROUP StageName)"
      // Otherwise, try to find the stage from competition data
      if (participant.standard.isNotEmpty) {
        final standardValue = participant.standard;

        // Check if standard contains stage info in format "II (GROUP A)"
        if (standardValue.contains('(GROUP')) {
          // Extract stage name (between "GROUP " and ")")
          final stagePart = standardValue
              .split('GROUP ')
              .last
              .replaceAll(')', '')
              .trim();
          selectedStage.value = stagePart;

          // Extract just the group name (before " (GROUP")
          final groupName = standardValue.split(' (GROUP').first.trim();
          standard.value = groupName;
        } else if (_stageNameFromParticipant(participant) != null) {
          selectedStage.value = _stageNameFromParticipant(participant)!;
        } else {
          // Standard is just the group name, need to find which stage contains this group
          // Get CompetitionController to find the stage
          try {
            final compController = Get.find<CompetitionController>();
            final selectedCompetition = compController.competitions
                .firstWhereOrNull((c) => c.id == selectedEventId.value);

            if (selectedCompetition != null &&
                selectedCompetition.stageGroups != null) {
              // Find which stage contains this group
              String? foundStageName;
              selectedCompetition.stageGroups!.forEach((stageIdStr, groupIds) {
                final stageId = int.tryParse(stageIdStr);
                if (stageId != null) {
                  final stageName = compController.getStageNameById(stageId);
                  if (stageName != null && stageName.isNotEmpty) {
                    // Check if any group in this stage matches
                    for (final groupId in groupIds) {
                      final groupName = compController.getGroupNameById(
                        groupId,
                      );
                      if (groupName != null && groupName == standardValue) {
                        foundStageName = stageName;
                        break;
                      }
                    }
                  }
                }
              });

              if (foundStageName != null && foundStageName!.isNotEmpty) {
                selectedStage.value = foundStageName!;
              }
            }
          } catch (e) {
            print('Error finding stage for group: $e');
            // If we can't find the stage, leave it empty - user will need to select it
          }
        }
      }

      // Set category - use the category name directly from participant
      _restoreCategorySelection(participant);

      // Set yoga master info
      yogaMasterNameController.text = participant.yogaMasterName;
      yogaMasterContactController.text = participant.yogaMasterContact;

      print(
        'Form initialized for view - Name: ${nameController.text}, Category: ${selectedCategories.join(", ")}, Institution: ${schoolNameController.text}, Institution ID: ${selectedInstitutionId.value}, Stage: ${selectedStage.value}, Group: ${standard.value}, Photo URL: ${existingPhotoUrl.value}',
      );
    });
  }

  /// Initialize form with participant data for editing
  void initializeFormForEdit(ParticipantModel participant) {
    isBulkMode.value = false;
    print('Initializing form for edit: ${participant.participantName}');
    print('Participant ID: ${participant.id}');

    // Clear view mode flag
    isViewMode.value = false;

    // Set participant to edit first (this sets isEditMode to true)
    participantToEdit.value = participant;
    _applyPaymentFieldsForEdit(participant);

    // Set competition/event ID first (needed for category dropdown)
    if (participant.eventId != null && participant.eventId!.isNotEmpty) {
      selectedEventId.value = participant.eventId!;
    }

    // Use participant registration photo API endpoint to get image URL
    // Set photo URL after participantToEdit to ensure isEditMode is true
    if (participant.id != null && participant.id!.isNotEmpty) {
      // Use the new participant registration photo API with cache-busting
      final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      final imageUrl = getParticipantRegistrationPhotoUrl(
        participant.id,
        cacheBuster: timestamp,
      );
      existingPhotoUrl.value = imageUrl ?? '';
      _loadExistingBonafideCertificate(participant);

      print('Photo URL from API: ${existingPhotoUrl.value}');
      print('Certificate URL from API: ${existingCertificateUrl.value}');
      print('Bonafide file name: ${bonafideFileName.value}');
      print('Participant ID: ${participant.id}');
      print('Is Edit Mode: ${isEditMode}');
    } else {
      // Fallback to photoUrl if ID is not available
      existingPhotoUrl.value = participant.photoUrl ?? '';
      _loadExistingBonafideCertificate(participant);
      print('Photo URL from model: ${existingPhotoUrl.value}');
    }

    // Set form fields
    nameController.text = participant.participantName;
    participantPhoneController.text = participant.participantPhone;
    final institutionName = participant.schoolName.trim();
    if (institutionName.isNotEmpty) {
      schoolNameController.text = institutionName;
      institutionFieldRevision.value++;
    }
    // Set institution ID from participantInstitutionId (stored from API response)
    // This is critical - must be set before validation
    if (participantInstitutionId.value != null &&
        participantInstitutionId.value!.isNotEmpty) {
      selectedInstitutionId.value = participantInstitutionId.value;
      print(
        'Set selectedInstitutionId from participantInstitutionId: ${selectedInstitutionId.value}',
      );
      unawaited(_loadSelectedInstitutionForEdit());
    } else {
      // If participantInstitutionId is not set, try to find it by name
      // Note: This is async and might complete after widget disposal, so we check if still needed
      if (participant.schoolName.isNotEmpty) {
        // Search for the institution and set the ID
        searchInstitutions(
              participant.schoolName,
              useInstitutionSearchFilters: false,
            )
            .then((_) {
              // Check if we're still in edit mode and the value hasn't been set
              if (participantToEdit.value?.id == participant.id &&
                  (selectedInstitutionId.value == null ||
                      selectedInstitutionId.value!.isEmpty)) {
                final matchingInstitution = institutionSuggestions
                    .firstWhereOrNull(
                      (institution) =>
                          institution.institutionName.trim().toLowerCase() ==
                          participant.schoolName.trim().toLowerCase(),
                    );
                if (matchingInstitution != null &&
                    matchingInstitution.id != null) {
                  selectedInstitutionId.value = matchingInstitution.id;
                  participantInstitutionId.value = matchingInstitution.id;
                  selectedInstitution.value = matchingInstitution;
                  _applyInstitutionNameToForm(matchingInstitution);
                  _applyBonafideRulesForSelectedInstitution();
                  print(
                    'Found and set institution ID by name: ${selectedInstitutionId.value}',
                  );
                }
              }
            })
            .catchError((error) {
              // Silently handle errors to avoid assertion failures
              print('Error searching institution: $error');
            });
      }
    }
    addressController.text = participant.address;
    standard.value = participant.standard;
    gender.value = _normalizeGender(participant.gender);
    registrationCategory.value =
        participant.registrationCategory.toUpperCase() == 'OPEN'
        ? 'OPEN'
        : 'INSTITUTIONAL';
    isSpotRegistration.value = participant.isSpotRegistration;
    optForECertificate.value = true;
    dateOfBirth.value = participant.dateOfBirth;
    // Extract stage from group value if it's in the format "GroupName (GROUP StageName)"
    // Otherwise, try to find the stage from competition data
    if (participant.standard.isNotEmpty) {
      final standardValue = participant.standard;

      // Check if standard contains stage info in format "II (GROUP A)"
      if (standardValue.contains('(GROUP')) {
        // Extract stage name (between "GROUP " and ")")
        final stagePart = standardValue
            .split('GROUP ')
            .last
            .replaceAll(')', '')
            .trim();
        selectedStage.value = stagePart;

        // Extract just the group name (before " (GROUP")
        final groupName = standardValue.split(' (GROUP').first.trim();
        standard.value = groupName;
      } else if (_stageNameFromParticipant(participant) != null) {
        selectedStage.value = _stageNameFromParticipant(participant)!;
      } else {
        // Standard is just the group name, need to find which stage contains this group
        // Get CompetitionController to find the stage
        try {
          final compController = Get.find<CompetitionController>();
          final selectedCompetition = compController.competitions
              .firstWhereOrNull((c) => c.id == selectedEventId.value);

          if (selectedCompetition != null &&
              selectedCompetition.stageGroups != null) {
            // Find which stage contains this group
            String? foundStageName;
            selectedCompetition.stageGroups!.forEach((stageIdStr, groupIds) {
              final stageId = int.tryParse(stageIdStr);
              if (stageId != null) {
                final stageName = compController.getStageNameById(stageId);
                if (stageName != null && stageName.isNotEmpty) {
                  // Check if any group in this stage matches
                  for (final groupId in groupIds) {
                    final groupName = compController.getGroupNameById(groupId);
                    if (groupName != null && groupName == standardValue) {
                      foundStageName = stageName;
                      break;
                    }
                  }
                }
              }
            });

            if (foundStageName != null && foundStageName!.isNotEmpty) {
              selectedStage.value = foundStageName!;
            }
          }
        } catch (e) {
          print('Error finding stage for group: $e');
          // If we can't find the stage, leave it empty - user will need to select it
        }
      }
    }

    // Set category - use the category name directly from participant
    _restoreCategorySelection(participant);

    // Set yoga master info
    yogaMasterNameController.text = participant.yogaMasterName;
    yogaMasterContactController.text = participant.yogaMasterContact;

    print(
      'Form initialized - Name: ${nameController.text}, Category: ${selectedCategories.join(", ")}, Institution: ${schoolNameController.text}, Stage: ${selectedStage.value}, Group: ${standard.value}, Photo URL: ${existingPhotoUrl.value}',
    );
  }

  /// Build ParticipantModel from current form data
  ParticipantModel buildParticipantModelFromForm(String? participantId) {
    final age = app_date_utils.AppDateUtils.calculateAge(dateOfBirth.value!);

    // Combine selected categories into a comma-separated string
    final categoryString = selectedCategories.join(', ');

    return ParticipantModel(
      id: participantId,
      participantName: nameController.text.trim().toUpperCase(),
      dateOfBirth: dateOfBirth.value!,
      age: age,
      gender: gender.value,
      category: categoryString,
      standard: standard.value,
      schoolName: schoolNameController.text.trim(),
      address: addressController.text.trim(),
      yogaMasterName: yogaMasterNameController.text.trim(),
      yogaMasterContact: yogaMasterContactController.text.trim(),
      participantPhone: participantPhoneController.text.trim(),
      registrationCategory: registrationCategory.value,
    );
  }

  /// Get image bytes from selected image
  Future<Uint8List?> getImageBytes() async {
    try {
      // Use selectedImage (XFile) which works on both web and mobile
      if (selectedImage.value != null) {
        return await selectedImage.value!.readAsBytes();
      }
    } catch (e) {
      print('Error reading image bytes: $e');
    }
    return null;
  }

  /// Submit update form for existing participant
  Future<bool> submitUpdateForm(String participantId) async {
    if (!formKey.currentState!.validate()) {
      scrollToFirstMissingRegistrationField();
      return false;
    }

    if (dateOfBirth.value == null) {
      errorMessage.value = 'Please select date of birth';
      scrollToFirstMissingRegistrationField();
      return false;
    }

    if (gender.value.isEmpty) {
      errorMessage.value = 'Please select gender';
      scrollToFirstMissingRegistrationField();
      return false;
    }

    if (selectedCategories.isEmpty) {
      errorMessage.value = 'Please select at least one category';
      scrollToFirstMissingRegistrationField();
      return false;
    }

    if (standard.value.isEmpty) {
      errorMessage.value = 'Please select standard/group';
      scrollToFirstMissingRegistrationField();
      return false;
    }

    if (!validateParticipantPhotoBeforeSave()) {
      scrollToFirstMissingRegistrationField();
      return false;
    }

    if (!await validateBonafideBeforeSave()) {
      return false;
    }

    final participant = buildParticipantModelFromForm(participantId);

    final success = await updateParticipant(
      id: participantId,
      participant: participant,
      photoFile: photoFile.value,
      photoXFile: selectedImage.value,
    );

    // Don't reload participants list after update
    // The calling screen (e.g., event details) will handle refreshing its own list
    // This prevents unnecessary API calls to event-based endpoints

    return success;
  }

  /// Check if form is in edit mode
  bool get isEditMode => participantToEdit.value != null;

  /// Generate next registration number based on existing registrations
  /// Format: [Category][Gender][Stage][Number]
  /// Example: CBA001 (Common Boys Stage A, number 001)
  ///          CGA001 (Common Girls Stage A, number 001)
  ///          SBA001 (Special Boys Stage A, number 001)
  ///          SGA001 (Special Girls Stage A, number 001)
  ///
  /// NOTE: This method calls the eventbased API to fetch existing participants.
  /// Currently disabled to avoid unnecessary API calls - backend should generate registration numbers.
  /// Uncomment the call in submitRegistrationForm if frontend generation is needed.
  // ignore: unused_element
  Future<String?> _generateNextRegistrationNumber({
    required int competitionId,
    required String categoryName,
    required String gender,
    required String stageName,
    required CompetitionController compController,
  }) async {
    try {
      // Build prefix: Category + Gender + Stage
      // Category: C = Common, S = Special
      final categoryPrefix = categoryName.toUpperCase().startsWith('C')
          ? 'C'
          : 'S';

      // Gender: B = Boy/Male, G = Girl/Female
      final genderPrefix =
          gender.toUpperCase().startsWith('M') || gender.toUpperCase() == 'MALE'
          ? 'B'
          : 'G';

      // Stage: A, B, C, D, E, F (first letter of stage name)
      final stagePrefix = stageName.isNotEmpty
          ? stageName[0].toUpperCase()
          : 'A';

      final prefix = '$categoryPrefix$genderPrefix$stagePrefix';

      // Fetch existing participants with same competition, category, gender, and stage
      final categoryId = compController.getCategoryIdByName(categoryName);
      final stageId = compController.getStageIdByName(stageName);

      if (categoryId == null || stageId == null) {
        print(
          'Warning: Could not find category or stage ID for registration number generation',
        );
        return null;
      }

      // Create filter to get participants with same competition, category, gender, and stage
      final filter = ParticipantFilterRequest(
        page: 0,
        size: 1000, // Get a large number to find all matching participants
        category: categoryName,
        sortBy: 'registrationNo',
        sortDirection: 'desc',
      );

      // Fetch participants
      final response = await _participantRepository.getParticipantsByEventId(
        eventId: competitionId.toString(),
        filter: filter,
      );

      if (!response.success || response.data == null) {
        print(
          'Warning: Could not fetch participants for registration number generation',
        );
        // Return first number if we can't fetch
        return '${prefix}001';
      }

      final participants = response.data!.participants;

      // Filter participants by gender and stage
      final matchingParticipants = participants.where((p) {
        final matchesGender =
            p.gender.toUpperCase().startsWith('M') ==
                gender.toUpperCase().startsWith('M') ||
            (p.gender.toUpperCase() == 'MALE' &&
                (gender.toUpperCase() == 'MALE' ||
                    gender.toUpperCase().startsWith('M'))) ||
            (p.gender.toUpperCase() == 'FEMALE' &&
                (gender.toUpperCase() == 'FEMALE' ||
                    gender.toUpperCase().startsWith('F')));

        // Check if participant's stage matches (we need to check by stage name or ID)
        // Since we don't have direct stage info in ParticipantModel, we'll check registration number prefix
        final matchesStage =
            p.registrationNo != null &&
            p.registrationNo!.length >= 3 &&
            p.registrationNo![2] == stagePrefix;

        return matchesGender && matchesStage;
      }).toList();

      // Find the highest registration number
      int maxNumber = 0;
      for (final participant in matchingParticipants) {
        if (participant.registrationNo != null &&
            participant.registrationNo!.startsWith(prefix) &&
            participant.registrationNo!.length > prefix.length) {
          try {
            final numberPart = participant.registrationNo!.substring(
              prefix.length,
            );
            final number = int.tryParse(numberPart);
            if (number != null && number > maxNumber) {
              maxNumber = number;
            }
          } catch (e) {
            // Skip invalid registration numbers
            continue;
          }
        }
      }

      // Increment and format
      final nextNumber = maxNumber + 1;
      final formattedNumber = nextNumber.toString().padLeft(3, '0');

      return '$prefix$formattedNumber';
    } catch (e) {
      print('Error generating registration number: $e');
      // Return first number on error
      final categoryPrefix = categoryName.toUpperCase().startsWith('C')
          ? 'C'
          : 'S';
      final genderPrefix =
          gender.toUpperCase().startsWith('M') || gender.toUpperCase() == 'MALE'
          ? 'B'
          : 'G';
      final stagePrefix = stageName.isNotEmpty
          ? stageName[0].toUpperCase()
          : 'A';
      return '${categoryPrefix}${genderPrefix}${stagePrefix}001';
    }
  }

  Future<bool> submitRegistrationForm({
    required String eventId,
    CompetitionController? competitionController,
  }) async {
    if (!formKey.currentState!.validate()) {
      scrollToFirstMissingRegistrationField();
      return false;
    }

    if (!isEditMode && !termsAccepted.value) {
      showTermsError.value = true;
      errorMessage.value = 'Please accept the terms & conditions to continue';
      scrollToFirstMissingRegistrationField();
      return false;
    }
    showTermsError.value = false;

    final submitOwner = Object();
    _registrationSubmitOwner = submitOwner;

    if (dateOfBirth.value == null) {
      errorMessage.value = 'Please select date of birth';
      scrollToFirstMissingRegistrationField();
      return false;
    }

    if (gender.value.isEmpty) {
      errorMessage.value = 'Please select gender';
      scrollToFirstMissingRegistrationField();
      return false;
    }

    if (selectedCategories.isEmpty) {
      errorMessage.value = 'Please select at least one category';
      scrollToFirstMissingRegistrationField();
      return false;
    }

    if (standard.value.isEmpty) {
      errorMessage.value = 'Please select standard/group';
      scrollToFirstMissingRegistrationField();
      return false;
    }

    if (selectedStage.value.isEmpty) {
      errorMessage.value = 'Please select a stage';
      scrollToFirstMissingRegistrationField();
      return false;
    }

    if (!validateParticipantPhotoBeforeSave()) {
      scrollToFirstMissingRegistrationField();
      return false;
    }

    // Check if institution is selected (institutional category only)
    if (isInstitutionalRegistrationCategory) {
      if (selectedInstitutionId.value == null ||
          selectedInstitutionId.value!.isEmpty) {
        // If institution name is provided but ID is not set, try to find it
        if (schoolNameController.text.trim().isNotEmpty) {
          // Search for the institution by name
          await searchInstitutions(
            schoolNameController.text.trim(),
            useInstitutionSearchFilters: false,
          );

          if (!identical(_registrationSubmitOwner, submitOwner)) {
            isLoading.value = false;
            errorMessage.value = '';
            return false;
          }

          // Check if we found a matching institution
          final matchingInstitution = institutionSuggestions.firstWhereOrNull(
            (institution) =>
                institution.institutionName.trim().toLowerCase() ==
                schoolNameController.text.trim().toLowerCase(),
          );

          if (matchingInstitution != null && matchingInstitution.id != null) {
            selectedInstitutionId.value = matchingInstitution.id;
            selectedInstitution.value = matchingInstitution;
            _applyBonafideRulesForSelectedInstitution();
          } else {
            // If still not found, check if participantInstitutionId is available (from edit mode)
            if (participantInstitutionId.value != null &&
                participantInstitutionId.value!.isNotEmpty) {
              selectedInstitutionId.value = participantInstitutionId.value;
            } else {
              errorMessage.value = 'Please select an institution from the list';
              scrollToFirstMissingRegistrationField();
              return false;
            }
          }
        } else {
          errorMessage.value = 'Please select an institution from the list';
          scrollToFirstMissingRegistrationField();
          return false;
        }
      }
    }

    if (!await validateBonafideBeforeSave()) {
      if (!identical(_registrationSubmitOwner, submitOwner)) {
        errorMessage.value = '';
      } else {
        scrollToFirstMissingRegistrationField();
      }
      return false;
    }

    if (!await validateRegistrationUploadsBeforeSubmit()) {
      if (!identical(_registrationSubmitOwner, submitOwner)) {
        errorMessage.value = '';
      }
      return false;
    }

    final age = app_date_utils.AppDateUtils.calculateAge(dateOfBirth.value!);

    // Get CompetitionController if not provided
    final compController =
        competitionController ?? Get.find<CompetitionController>();

    // Convert names to IDs
    final competitionId = int.tryParse(eventId);
    if (competitionId == null) {
      errorMessage.value = 'Invalid competition ID';
      return false;
    }

    // Keep selected competition in sync for UI flows (public registration screen).
    if (selectedEventId.value.isEmpty) {
      selectedEventId.value = eventId;
    }
    applySpotRegistrationRulesForSelectedEvent();

    if (requiresPostalAddress && addressController.text.trim().isEmpty) {
      errorMessage.value = 'Please enter the postal address for the certificate';
      scrollToFirstMissingRegistrationField();
      return false;
    }

    final categoryName = selectedCategories.first;
    final categoryId = compController.getCategoryIdByName(categoryName);
    if (categoryId == null) {
      errorMessage.value = 'Invalid category selected';
      return false;
    }

    int? institutionId;
    if (isInstitutionalRegistrationCategory) {
      institutionId = int.tryParse(selectedInstitutionId.value ?? '');
      if (institutionId == null) {
        errorMessage.value = 'Invalid institution selected';
        return false;
      }
    }

    final groupId = await compController.resolveGroupIdByName(standard.value);
    if (groupId == null) {
      errorMessage.value = 'Invalid group selected';
      return false;
    }

    // Stage is optional (e.g. online challenges): when it can't be resolved,
    // send null and the backend derives it from the competition's
    // stage–group mapping.
    final stageId = selectedStage.value.trim().isEmpty
        ? null
        : compController.getStageIdByName(selectedStage.value);

    // Format date as YYYY-MM-DD
    final dobString =
        '${dateOfBirth.value!.year}-'
        '${dateOfBirth.value!.month.toString().padLeft(2, '0')}-'
        '${dateOfBirth.value!.day.toString().padLeft(2, '0')}';

    // Note: Registration number should be auto-generated by backend
    // We don't need to generate it on frontend to avoid unnecessary API calls
    // If backend doesn't generate it, uncomment the code below
    // String? nextRegistrationNo;
    // if (!isEditMode) {
    //   nextRegistrationNo = await _generateNextRegistrationNumber(...);
    // }

    // Online fee for this registration (paid right after it is saved).
    final payBeforeSave = _shouldCollectRegistrationPaymentBeforeSave(
      compController,
      eventId,
      categoryId,
    );

    if (payBeforeSave) {
      var amountPaise = _resolveRegistrationFeePaise(
        compController,
        eventId,
        categoryId,
      );
      if (amountPaise < 100) {
        await compController.ensureCompetitionLoadedForRegistration(eventId);
        amountPaise = _resolveRegistrationFeePaise(
          compController,
          eventId,
          categoryId,
        );
      }
      if (amountPaise < 100) {
        errorMessage.value = 'Invalid fee for selected category';
        return false;
      }
    }

    // Prepare registration data before payment so server validation can run first.
    final registrationData = <String, dynamic>{
      'competitionId': competitionId,
      'dateOfBirth': dobString,
      'age': age,
      'categoryId': categoryId,
      'stageId': stageId,
      'registrationCategory': registrationCategory.value,
      'participantName': nameController.text.trim().toUpperCase(),
      'participantPhone': participantPhoneController.text.trim(),
      'sex': gender.value,
      'groupId': groupId,
      'paymentMode': payBeforeSave
          ? 'ONLINE'
          : _resolvePaymentModeForSubmit(compController, eventId),
      'isSpotRegistration': isSpotRegistration.value,
      'optForECertificate': true,
      // Registration number will be auto-generated by backend based on competition, category, gender, and stage
    };
    if (selectedCategoryMode.value.trim().isNotEmpty) {
      registrationData['categoryMode'] =
          RegistrationCategoryOption.normalizeMode(selectedCategoryMode.value);
    }
    if (isInstitutionalRegistrationCategory) {
      registrationData['yogaTeacherName'] =
          yogaMasterNameController.text.trim();
      registrationData['institutionId'] = institutionId;
      registrationData['yogaTeacherCell'] =
          yogaMasterContactController.text.trim();
    } else {
      final yogaName = yogaMasterNameController.text.trim();
      final yogaCell = yogaMasterContactController.text.trim();
      if (yogaName.isNotEmpty) {
        registrationData['yogaTeacherName'] = yogaName;
      }
      if (yogaCell.isNotEmpty) {
        registrationData['yogaTeacherCell'] = yogaCell;
      }
      if (requiresPostalAddress) {
        registrationData['postalAddress'] = addressController.text.trim();
      }
    }

    if (!isEditMode) {
      isLoading.value = true;
      errorMessage.value = '';
      try {
        final validation = await _participantRepository
            .validateParticipantRegistration(registrationData: registrationData);
        if (!identical(_registrationSubmitOwner, submitOwner)) {
          isLoading.value = false;
          errorMessage.value = '';
          return false;
        }
        if (!validation.success) {
          isLoading.value = false;
          errorMessage.value = validation.message ??
              'Please fix the registration details before payment.';
          return false;
        }
      } catch (e) {
        isLoading.value = false;
        if (identical(_registrationSubmitOwner, submitOwner)) {
          errorMessage.value =
              'Unable to validate registration: ${e.toString()}';
        }
        return false;
      }
      isLoading.value = false;
    }

    // Save-first: the registration is stored (payment PENDING) before checkout,
    // so a network drop or page refresh during payment never loses the details.
    // The payment is then applied by checkout confirm, the Razorpay webhook, the
    // server reconcile job, or an admin after seeing payment proof.
    pendingPaymentRegistrationId.value = null;
    registrationPaymentNotice.value = '';

    try {
      isLoading.value = true;
      errorMessage.value = '';

      // Check if we're in edit mode
      if (isEditMode && participantToEdit.value?.id != null) {
        // Use PUT API for update
        final participantId = participantToEdit.value!.id!;
        final response = await _participantRepository
            .updateParticipantRegistration(
              id: participantId,
              registrationData: registrationData,
              photoFile: photoFile.value,
              photoXFile: selectedImage.value,
              bonafiedCertificateFile: bonafideFile.value,
              bonafiedCertificateXFile: bonafideImage.value,
            );

        if (!identical(_registrationSubmitOwner, submitOwner)) {
          isLoading.value = false;
          errorMessage.value = '';
          return false;
        }

        isLoading.value = false;

        if (response.success) {
          // Don't refresh image URLs here - they will be refreshed when form is re-initialized
          // The resetForm() will clear everything, and if we're staying in edit mode,
          // the form will be re-initialized with fresh data

          // Reload participants list if we have an event ID selected
          if (selectedEventId.value.isNotEmpty) {
            await loadParticipantsByEventId(
              selectedEventId.value,
              resetPage: true,
            );
          }

          // Payment receipt is only for new registrations, not updates.
          registrationSaved.value = false;
          lastRegisteredParticipant.value = null;

          // Reset form immediately after successful update (clears validators)
          resetForm();
          return true;
        } else {
          errorMessage.value =
              response.message ?? 'Failed to update participant';
          return false;
        }
      } else {
        // Use POST API for create
        final response = await _participantRepository
            .createParticipantRegistration(
              registrationData: registrationData,
              photoFile: photoFile.value,
              photoXFile: selectedImage.value,
              bonafiedCertificateFile: bonafideFile.value,
              bonafiedCertificateXFile: bonafideImage.value,
              paymentProofXFile: paymentProofImage.value,
            );

        if (!identical(_registrationSubmitOwner, submitOwner)) {
          isLoading.value = false;
          errorMessage.value = '';
          return false;
        }

        if (!response.success) {
          isLoading.value = false;
          errorMessage.value =
              response.message ?? 'Failed to register participant';
          return false;
        }

        _captureLastRegisteredFromCreateResponse(response.data);

        if (payBeforeSave) {
          final regId = _extractRegistrationId(response.data);
          if (regId != null) {
            isLoading.value = false;
            await _payForSavedRegistration(regId);
          }
        }

        isLoading.value = false;

        // Reload participants list if we have an event ID selected
        if (selectedEventId.value.isNotEmpty) {
          await loadParticipantsByEventId(
            selectedEventId.value,
            resetPage: true,
          );
        }

        if (lastRegisteredParticipant.value == null &&
            participants.isNotEmpty) {
          lastRegisteredParticipant.value = participants.first;
        }

        registrationSaved.value = true;

        // Reset form immediately after successful save (clears validators)
        resetForm();
        return true;
      }
    } catch (e) {
      isLoading.value = false;
      if (identical(_registrationSubmitOwner, submitOwner)) {
        errorMessage.value = isEditMode
            ? 'Error updating participant: ${e.toString()}'
            : 'Error registering participant: ${e.toString()}';
      }
      return false;
    }
  }

  // Get filtered participants based on search query
  // Note: Search is now handled by the API, so this just returns the participants list
  List<ParticipantModel> get filteredParticipants {
    return List<ParticipantModel>.from(participants);
  }

  void reset() {
    participants.clear();
    myRegistrations.clear();
    selectedParticipant.value = null;
    participantToEdit.value = null;
    isLoading.value = false;
    errorMessage.value = '';
    listErrorMessage.value = '';
    currentFilter.value = ParticipantFilterRequest();
    currentPage.value = 1;
    totalPages.value = 0;
    totalItems.value = 0;
    hasMorePages.value = false;
    resetForm();
  }

  /// Download participant certificate
  Future<void> downloadParticipantCertificate(String participantId) async {
    try {
      Get.snackbar(
        'Downloading',
        'Preparing certificate download...',
        backgroundColor: Colors.blue,
        colorText: Colors.white,
        duration: const Duration(seconds: 1),
      );

      final url =
          '${BaseUrl.baseUrl}${EndPoints.participantCertificate(participantId)}';
      final uri = Uri.parse(url);

      // Include auth token if available
      final token = StorageService.getString(AppConstants.tokenKey);
      final headers = <String, String>{
        'Accept': 'application/pdf',
        'Content-Type': 'application/pdf',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        if (kIsWeb) {
          // Web: Create blob and trigger download
          final blob = html.Blob([response.bodyBytes]);
          final blobUrl = html.Url.createObjectUrlFromBlob(blob);
          html.AnchorElement(href: blobUrl)
            ..setAttribute('download', 'certificate_$participantId.pdf')
            ..click();
          html.Url.revokeObjectUrl(blobUrl);

          Get.snackbar(
            'Success',
            'Certificate download started',
            backgroundColor: Colors.green,
            colorText: Colors.white,
          );
        } else {
          // Mobile: Save file and open it
          // For mobile, we'll use the data URI approach which should work
          final dataUri = Uri.dataFromBytes(
            response.bodyBytes,
            mimeType: 'application/pdf',
          );
          if (await canLaunchUrl(dataUri)) {
            await launchUrl(dataUri, mode: LaunchMode.externalApplication);
            Get.snackbar(
              'Success',
              'Certificate opened',
              backgroundColor: Colors.green,
              colorText: Colors.white,
            );
          } else {
            Get.snackbar(
              'Error',
              'Could not open certificate',
              backgroundColor: Colors.red,
              colorText: Colors.white,
            );
          }
        }
      } else {
        Get.snackbar(
          'Error',
          'Failed to download certificate (status ${response.statusCode})',
          backgroundColor: Colors.red,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to download certificate: ${e.toString()}',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }

  /// Download PDF with participant registration details (receipt).
  Future<void> downloadParticipantRegistrationDetails(
    String registrationId,
  ) async {
    if (registrationId.isEmpty) {
      SnackbarHelper.showErrorMessage('Missing registration id');
      return;
    }
    try {
      SnackbarHelper.show(
        title: 'Downloading',
        message: 'Preparing registration details…',
        backgroundColor: Colors.blue,
        duration: const Duration(seconds: 1),
      );

      final url =
          '${BaseUrl.baseUrl}${EndPoints.participantRegistrationDetailsPdf(registrationId)}';
      final uri = Uri.parse(url);

      final token = StorageService.getString(AppConstants.tokenKey);
      final headers = <String, String>{
        'Accept': 'application/pdf, application/octet-stream, */*',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final safeName = 'participant_registration_$registrationId.pdf';
        if (kIsWeb) {
          final blob = html.Blob([response.bodyBytes]);
          final blobUrl = html.Url.createObjectUrlFromBlob(blob);
          html.AnchorElement(href: blobUrl)
            ..setAttribute('download', safeName)
            ..click();
          html.Url.revokeObjectUrl(blobUrl);

          SnackbarHelper.showSuccessMessage('Download started');
        } else {
          final dataUri = Uri.dataFromBytes(
            response.bodyBytes,
            mimeType: 'application/pdf',
          );
          if (await canLaunchUrl(dataUri)) {
            await launchUrl(dataUri, mode: LaunchMode.externalApplication);
            SnackbarHelper.showSuccessMessage('Registration details opened');
          } else {
            SnackbarHelper.showErrorMessage('Could not open PDF');
          }
        }
      } else {
        SnackbarHelper.showErrorMessage(
          'Failed to download (status ${response.statusCode})',
        );
      }
    } catch (e) {
      SnackbarHelper.showErrorMessage(
        'Failed to download registration details: ${e.toString()}',
      );
    }
  }

  String registrationSubmitButtonLabel(
    CompetitionController compController,
    String eventId,
  ) {
    if (isEditMode) {
      return 'UPDATE';
    }
    return 'Pay & Register Now';
  }

  int _resolveRegistrationFeePaise(
    CompetitionController compController,
    String eventId,
    int categoryId,
  ) {
    final fee = compController.resolveCategoryPayableFeeRupees(
      eventId,
      categoryId,
      spotRegistration: isSpotRegistration.value,
      categoryMode: selectedCategoryMode.value,
    );
    return (fee * 100).round();
  }

  bool _shouldCollectRegistrationPaymentBeforeSave(
    CompetitionController compController,
    String eventId,
    int categoryId,
  ) {
    if (isEditMode) {
      return false;
    }
    // On Demand only: online Razorpay when the category has a registration fee.
    return _resolveRegistrationFeePaise(compController, eventId, categoryId) >=
        100;
  }

  final RxBool registrationSubmitBusy = false.obs;

  void _syncRegistrationSubmitBusy() {
    registrationSubmitBusy.value =
        isLoading.value ||
        registrationPaymentController.isPaymentInProgress.value;
  }

  String _resolvePaymentModeForSubmit(
    CompetitionController compController,
    String eventId,
  ) {
    // On Demand only — registration fees are collected online via Razorpay.
    return 'ONLINE';
  }

  int? _extractRegistrationId(Map<String, dynamic>? data) {
    if (data == null) return null;
    final reg = data['registration'];
    if (reg is Map && reg['id'] != null) {
      return int.tryParse(reg['id'].toString());
    }
    return null;
  }

  void _captureLastRegisteredFromCreateResponse(Map<String, dynamic>? data) {
    if (data == null) return;
    final reg = data['registration'];
    if (reg is Map<String, dynamic>) {
      lastRegisteredParticipant.value =
          ParticipantModel.fromRegistrationResponse(reg);
    }
  }

  // ---------------------------------------------------------------- save-first payment

  /// Registration saved but its online payment is not confirmed yet.
  final RxnInt pendingPaymentRegistrationId = RxnInt();
  final RxString registrationPaymentNotice = ''.obs;
  final RxBool isRetryingRegistrationPayment = false.obs;

  static const String _paymentPendingNotice =
      'Registration saved, but the payment is not completed yet. '
      'Tap "Pay now" to finish. If money was already deducted, tap '
      '"Check payment status" — or show the payment proof to the organizer.';

  /// Opens checkout for a saved registration and refreshes the receipt.
  Future<bool> _payForSavedRegistration(int registrationId) async {
    final result = await registrationPaymentController.payForSavedRegistrations(
      registrationIds: [registrationId],
      description: 'Competition registration fee',
    );
    if (result != null) {
      pendingPaymentRegistrationId.value = null;
      registrationPaymentNotice.value = '';
      await _refreshLastRegistered(registrationId);
      return true;
    }
    pendingPaymentRegistrationId.value = registrationId;
    final err = registrationPaymentController.paymentError.value;
    registrationPaymentNotice.value = err.isNotEmpty
        ? '$err. $_paymentPendingNotice'
        : _paymentPendingNotice;
    return false;
  }

  /// "Pay now" on the success panel.
  Future<bool> retryPendingRegistrationPayment() async {
    final id = pendingPaymentRegistrationId.value ??
        int.tryParse(lastRegisteredParticipant.value?.id ?? '');
    if (id == null || isRetryingRegistrationPayment.value) return false;
    isRetryingRegistrationPayment.value = true;
    try {
      return await _payForSavedRegistration(id);
    } finally {
      isRetryingRegistrationPayment.value = false;
    }
  }

  /// "Check payment status": asks the server to look the order up on Razorpay.
  Future<bool> checkPendingRegistrationPayment() async {
    final id = pendingPaymentRegistrationId.value ??
        int.tryParse(lastRegisteredParticipant.value?.id ?? '');
    final orderId = registrationPaymentController.lastPendingOrderId.value ??
        lastRegisteredParticipant.value?.razorpayOrderId;
    if (id == null || isRetryingRegistrationPayment.value) return false;
    isRetryingRegistrationPayment.value = true;
    try {
      if (orderId != null && orderId.isNotEmpty) {
        final result =
            await registrationPaymentController.checkPendingOrder(orderId);
        if (result != null) {
          pendingPaymentRegistrationId.value = null;
          registrationPaymentNotice.value = '';
          await _refreshLastRegistered(id);
          return true;
        }
      }
      await _refreshLastRegistered(id);
      final paid = (lastRegisteredParticipant.value?.paymentStatus ?? '')
              .toUpperCase() ==
          'PAID';
      if (paid) {
        pendingPaymentRegistrationId.value = null;
        registrationPaymentNotice.value = '';
        return true;
      }
      registrationPaymentNotice.value =
          'Payment not received yet. $_paymentPendingNotice';
      return false;
    } finally {
      isRetryingRegistrationPayment.value = false;
    }
  }

  Future<void> _refreshLastRegistered(int registrationId) async {
    try {
      final response = await _participantRepository
          .getParticipantRegistrationById('$registrationId');
      if (response.success && response.data != null) {
        _captureLastRegisteredFromCreateResponse(response.data);
      }
    } catch (_) {
      // Keep the receipt we already have.
    }
  }
}
