import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import '../../controllers/participant_controller.dart';
import '../../widgets/photo_source_buttons.dart';
import '../../controllers/competition_controller.dart';
import '../../controllers/participant_registration_form_controller.dart'
    show
        ParticipantRegistrationFormController,
        kParticipantRegistrationFormControllerTag;
import '../../controllers/school_controller.dart';
import '../../widgets/form_label_with_hint.dart';
import '../../widgets/searchable_dropdown_field.dart';
import '../../widgets/form_title.dart';
import '../../widgets/buttons.dart';
import '../../../data/models/competition_model.dart';
import '../../../data/models/district_model.dart';
import '../../../core/utils/date_utils.dart' as app_date_utils;
import '../../../core/utils/registration_category_options.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../core/utils/storage_service.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/permission_store.dart';
import '../../widgets/registration_payment_section.dart';
import '../../widgets/registration_terms_section.dart';
import '../../widgets/institution/institution_name_autocomplete_field.dart';
import '../../widgets/location/district_search_field.dart';
import '../../widgets/location/state_search_field.dart';
import '../schools/school_create_screen.dart';
import '../../widgets/pinned_scroll_views.dart';

String? _eventIdForRegistrationSave(
  ParticipantController participantController,
  CompetitionController competitionController,
) {
  final selectedId = participantController.selectedEventId.value;
  final fromList = competitionController.competitions.firstWhereOrNull(
    (c) => c.id == selectedId,
  );
  final idFromList = fromList?.id;
  if (idFromList != null && idFromList.isNotEmpty) {
    return idFromList;
  }
  if (selectedId.isNotEmpty) return selectedId;
  return null;
}

CompetitionModel? _competitionForRegistration(
  ParticipantController participantController,
  CompetitionController competitionController,
) {
  final id = participantController.selectedEventId.value;
  if (id.isEmpty) return null;
  return competitionController.competitions.firstWhereOrNull((c) => c.id == id);
}

HomeCompetitionModel? _homeCompetitionForRegistration(
  ParticipantController participantController,
  CompetitionController competitionController,
) {
  final id = participantController.selectedEventId.value;
  if (id.isEmpty) return null;
  return competitionController.homeCompetitions.firstWhereOrNull(
    (c) => c.id?.toString() == id,
  );
}

List<RegistrationCategoryOption> _categoryOptionsForRegistration(
  ParticipantController participantController,
  CompetitionController competitionController,
) {
  final competition = _competitionForRegistration(
    participantController,
    competitionController,
  );
  final home = _homeCompetitionForRegistration(
    participantController,
    competitionController,
  );
  return buildRegistrationCategoryOptions(
    configs: competition?.categoryConfigs,
    categoryModes: home?.categoryModes,
    categoryNames: (competition?.categories != null &&
            competition!.categories!.isNotEmpty)
        ? competition.categories
        : home?.categories,
    competitionMode: competition?.competitionMode,
  );
}

String? _selectedCategoryValueKey(
  ParticipantController controller,
  List<RegistrationCategoryOption> options,
) {
  if (controller.selectedCategories.isEmpty || options.isEmpty) return null;
  final name = controller.selectedCategories.first.trim();
  final mode = controller.selectedCategoryMode.value;
  final match = options.firstWhereOrNull(
    (o) =>
        o.categoryName.trim().toLowerCase() == name.toLowerCase() &&
        (mode.isEmpty || o.mode == mode),
  );
  return match?.valueKey;
}

void _applyRegistrationCategorySelection(
  ParticipantController controller,
  RegistrationCategoryOption option,
) {
  controller.selectedCategories.value = [option.categoryName];
  controller.selectedCategoryMode.value = option.mode;
  controller.standard.value = '';
  controller.selectedStage.value = '';
  controller.validateRegistrationFormOnFieldChange();
}

List<({String groupName, String stageName})> _groupStageEntriesForRegistration(
  CompetitionModel? competition,
  CompetitionController competitionController, {
  String? categoryName,
  String? categoryMode,
}) {
  if (competition == null) return const [];

  // Prefer groups configured for the selected category (stage allotment).
  final selectedCategory = categoryName?.trim() ?? '';
  if (selectedCategory.isNotEmpty &&
      competition.categoryConfigs != null &&
      competition.categoryConfigs!.isNotEmpty) {
    final cfg = findCategoryConfig(
      configs: competition.categoryConfigs!,
      categoryName: selectedCategory,
      mode: categoryMode,
    );
    if (cfg != null) {
      final fromAllotment = <({String groupName, String stageName})>[];
      if (cfg.stageAllotment.isNotEmpty) {
        final stages = cfg.stageAllotment.keys.toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
        for (final stageName in stages) {
          final groups = _groupsInCreatedOrder(
            cfg.stageAllotment[stageName] ?? const [],
            selectedGroups: cfg.selectedGroups,
          );
          for (final groupName in groups) {
            fromAllotment.add((groupName: groupName, stageName: stageName));
          }
        }
        if (fromAllotment.isNotEmpty) return fromAllotment;
      }

      if (cfg.selectedGroups.isNotEmpty) {
        final stageByGroup = <String, String>{};
        final labels = competition.stageGroupLabels;
        if (labels != null) {
          for (final e in labels.entries) {
            for (final g in e.value) {
              stageByGroup[g.trim().toLowerCase()] = e.key;
            }
          }
        }
        final groups = _groupsInCreatedOrder(cfg.selectedGroups);
        for (final groupName in groups) {
          final stageName =
              stageByGroup[groupName.trim().toLowerCase()] ?? 'Stage';
          fromAllotment.add((groupName: groupName, stageName: stageName));
        }
        if (fromAllotment.isNotEmpty) return fromAllotment;
      }
    }
  }

  final entries = <({String groupName, String stageName})>[];

  if (competition.stageGroups != null && competition.stageGroups!.isNotEmpty) {
    final sortedStageIds =
        competition.stageGroups!.keys
            .map((id) => int.tryParse(id))
            .whereType<int>()
            .toList()
          ..sort((a, b) {
            final stageA =
                competitionController.getStageNameById(a)?.toLowerCase() ?? '';
            final stageB =
                competitionController.getStageNameById(b)?.toLowerCase() ?? '';
            return stageA.compareTo(stageB);
          });

    for (final stageId in sortedStageIds) {
      final stageName = competitionController.getStageNameById(stageId);
      if (stageName == null) continue;

      final groupIds = List<int>.from(
        competition.stageGroups![stageId.toString()] ?? const [],
      );

      for (final groupId in groupIds) {
        final groupName = competitionController.getGroupNameById(groupId);
        if (groupName != null) {
          entries.add((groupName: groupName, stageName: stageName));
        }
      }
    }
  }

  if (entries.isEmpty && competition.stageGroupLabels != null) {
    final sortedStages = competition.stageGroupLabels!.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    for (final stageName in sortedStages) {
      final groups = _groupsInCreatedOrder(
        competition.stageGroupLabels![stageName] ?? const [],
      );
      for (final groupName in groups) {
        entries.add((groupName: groupName, stageName: stageName));
      }
    }
  }

  return entries;
}

/// Registration group list in Challenge Config / created order, not A–Z.
List<String> _groupsInCreatedOrder(
  Iterable<String> groups, {
  List<String> selectedGroups = const [],
}) {
  final seen = <String>{};
  final result = <String>[];

  void add(String raw) {
    final name = raw.trim();
    if (name.isEmpty) return;
    if (seen.add(name.toLowerCase())) {
      result.add(name);
    }
  }

  if (selectedGroups.isNotEmpty) {
    final wanted = {
      for (final g in groups)
        if (g.trim().isNotEmpty) g.trim().toLowerCase(),
    };
    for (final g in selectedGroups) {
      if (wanted.contains(g.trim().toLowerCase())) add(g);
    }
  }
  for (final g in groups) {
    add(g);
  }
  return result;
}

class ParticipantRegistrationFormScreen extends StatefulWidget {
  final String? initialCompetitionId;

  /// When false (e.g. public registration from a specific competition route),
  /// the competition selector is hidden; [initialCompetitionId] / [selectedEventId] is used.
  final bool showCompetitionDropdown;

  /// When set, view-mode Cancel uses this instead of returning to participant list.
  final VoidCallback? onViewBack;

  /// Hide the view-mode Cancel button when navigation is handled externally.
  final bool showViewCancelButton;

  /// Flat layout for public registration landing (no card chrome / title).
  final bool embeddedInLandingPage;

  const ParticipantRegistrationFormScreen({
    super.key,
    this.initialCompetitionId,
    this.showCompetitionDropdown = true,
    this.onViewBack,
    this.showViewCancelButton = true,
    this.embeddedInLandingPage = false,
  });

  @override
  State<ParticipantRegistrationFormScreen> createState() =>
      _ParticipantRegistrationFormScreenState();
}

class _ParticipantRegistrationFormScreenState
    extends State<ParticipantRegistrationFormScreen> {
  /// Shown when name / DOB / category / group are locked on public edit.
  // static const String _organizerPhone = '+91 9952825358';
  static const String _lockedIdentityFieldMessage =
      'This field can\'t be edited. Contact the organizer.';

  Worker? _formResetWorker;
  int _formResetToken = 0;

  /// Public registration edit: identity fields stay fixed after registration.
  bool _areIdentityFieldsLocked(ParticipantController controller) {
    return widget.embeddedInLandingPage && controller.isEditMode;
  }

  Widget _wrapLockedIdentityField({
    required bool locked,
    required Widget child,
  }) {
    if (!locked) return child;
    return Tooltip(
      message: _lockedIdentityFieldMessage,
      waitDuration: const Duration(milliseconds: 300),
      child: child,
    );
  }

  @override
  void initState() {
    super.initState();
    if (Get.isRegistered<ParticipantRegistrationFormController>(
      tag: kParticipantRegistrationFormControllerTag,
    )) {
      Get.delete<ParticipantRegistrationFormController>(
        tag: kParticipantRegistrationFormControllerTag,
        force: true,
      );
    }
    Get.put(
      ParticipantRegistrationFormController(
        initialCompetitionId: widget.initialCompetitionId,
      ),
      tag: kParticipantRegistrationFormControllerTag,
    );

    final participantController = Get.isRegistered<ParticipantController>()
        ? Get.find<ParticipantController>()
        : Get.put(ParticipantController());
    _formResetToken = participantController.formResetTrigger.value;
    // Remount Form only when reset intentionally fires — never wrap Form in Obx
    // (Obx would rebuild on every field observable and duplicate GlobalKeys).
    _formResetWorker = ever<int>(participantController.formResetTrigger, (
      token,
    ) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || token == _formResetToken) return;
        setState(() => _formResetToken = token);
      });
    });
  }

  @override
  void dispose() {
    _formResetWorker?.dispose();
    _formResetWorker = null;
    if (Get.isRegistered<ParticipantRegistrationFormController>(
      tag: kParticipantRegistrationFormControllerTag,
    )) {
      Get.delete<ParticipantRegistrationFormController>(
        tag: kParticipantRegistrationFormControllerTag,
        force: true,
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Public registration screen can be opened after logout.
    // Ensure ParticipantController exists even if it was deleted on signOut().
    final participantController = Get.isRegistered<ParticipantController>()
        ? Get.find<ParticipantController>()
        : Get.put(ParticipantController());
    // Initialize CompetitionController if not already initialized
    final competitionController = Get.isRegistered<CompetitionController>()
        ? Get.find<CompetitionController>()
        : Get.put(CompetitionController());

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1024;
    final formPadding = widget.embeddedInLandingPage
        ? EdgeInsets.zero
        : EdgeInsets.all(isMobile ? 12 : (isTablet ? 20 : 24));

    final formBody = Padding(
      padding: formPadding,
      child: KeyedSubtree(
        // Remount form after save/cancel so per-field validators do not linger
        // on cleared fields (AutovalidateMode.onUserInteraction).
        key: ValueKey('participant-reg-form-$_formResetToken'),
        child: Form(
          key: participantController.formKey,
          // Per-field `autovalidateMode: onUserInteraction` — Form-level
          // `onUserInteraction` validates *all* fields after any field is touched
          // (Flutter behavior; see flutter/flutter#107350).
          autovalidateMode: AutovalidateMode.disabled,
          // When embedded in the public landing page, avoid nested
          // PinnedVerticalScrollView/LayoutBuilder — it remounts Form
          // GlobalKeys mid-layout on Flutter web (Duplicate GlobalKey).
          child: _embeddedOrScroll(
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!widget.embeddedInLandingPage)
                  FormTitle(
                    text: 'REGISTRATION',
                    isMobile: isMobile,
                    isTablet: isTablet,
                  ),

                    // Main content: Left side (fields in columns) and Right side (Photo & Certificate)
                    isMobile
                        ? Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (widget.showCompetitionDropdown) ...[
                                _buildCompetitionField(
                                  context,
                                  participantController,
                                  competitionController,
                                  isMobile,
                                  isTablet,
                                ),
                                SizedBox(height: isMobile ? 20 : 24),
                              ],
                              _buildNameAndPhoneFields(
                                context,
                                participantController,
                                isMobile,
                                isTablet,
                              ),
                              SizedBox(height: isMobile ? 20 : 24),
                              _buildDateOfBirthField(
                                context,
                                participantController,
                                isMobile,
                                isTablet,
                              ),
                              SizedBox(height: isMobile ? 20 : 24),
                              _buildAgeField(
                                context,
                                participantController,
                                isMobile,
                              ),
                              SizedBox(height: isMobile ? 20 : 24),
                              _buildGenderField(
                                context,
                                participantController,
                                isMobile,
                                isTablet,
                              ),
                              SizedBox(height: isMobile ? 20 : 24),
                              _buildCategoryField(
                                context,
                                participantController,
                                competitionController,
                                isMobile,
                                isTablet,
                              ),
                              SizedBox(height: isMobile ? 20 : 24),
                              _buildGroupField(
                                context,
                                participantController,
                                competitionController,
                                isMobile,
                                isTablet,
                              ),
                              SizedBox(height: isMobile ? 20 : 24),
                              _buildPhotoField(
                                context,
                                participantController,
                                isMobile,
                                isTablet,
                              ),
                              SizedBox(height: isMobile ? 20 : 24),
                              _buildBonafideCertificateField(
                                context,
                                participantController,
                                isMobile,
                                isTablet,
                              ),
                              SizedBox(height: isMobile ? 20 : 24),
                              _buildEcoCertificateOptInField(
                                context,
                                participantController,
                                isMobile,
                              ),
                              SizedBox(height: isMobile ? 20 : 24),
                              _buildSpotRegistrationSection(
                                context,
                                participantController,
                                competitionController,
                                isMobile,
                                isTablet,
                                includeBottomSpacing: true,
                              ),
                            ],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Left side: Fields in two columns
                              Expanded(
                                flex: widget.embeddedInLandingPage ? 4 : 3,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (widget.showCompetitionDropdown) ...[
                                      _buildCompetitionField(
                                        context,
                                        participantController,
                                        competitionController,
                                        isMobile,
                                        isTablet,
                                      ),
                                      SizedBox(height: isMobile ? 20 : 24),
                                    ],
                                    _buildNameAndPhoneFields(
                                      context,
                                      participantController,
                                      isMobile,
                                      isTablet,
                                    ),
                                    SizedBox(height: isMobile ? 20 : 24),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // Column 1
                                        Expanded(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                spacing: 12,
                                                children: [
                                                  Expanded(
                                                    flex: 2,
                                                    child:
                                                        _buildDateOfBirthField(
                                                          context,
                                                          participantController,
                                                          isMobile,
                                                          isTablet,
                                                        ),
                                                  ),
                                                  Expanded(
                                                    child: _buildAgeField(
                                                      context,
                                                      participantController,
                                                      isMobile,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              SizedBox(
                                                height: isMobile ? 20 : 24,
                                              ),
                                              _buildCategoryField(
                                                context,
                                                participantController,
                                                competitionController,
                                                isMobile,
                                                isTablet,
                                              ),
                                              SizedBox(
                                                height: isMobile ? 20 : 24,
                                              ),
                                            ],
                                          ),
                                        ),
                                        SizedBox(width: isTablet ? 12 : 16),
                                        // Column 2
                                        Expanded(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              _buildGenderField(
                                                context,
                                                participantController,
                                                isMobile,
                                                isTablet,
                                              ),
                                              SizedBox(
                                                height: isMobile ? 20 : 24,
                                              ),
                                              _buildGroupField(
                                                context,
                                                participantController,
                                                competitionController,
                                                isMobile,
                                                isTablet,
                                              ),
                                              SizedBox(
                                                height: isMobile ? 20 : 24,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    // SizedBox(height: isMobile ? 20 : 10),
                                    _buildRegistrationCategoryField(
                                      context,
                                      participantController,
                                      isMobile,
                                      isTablet,
                                    ),
                                    Obx(() {
                                      final institutional =
                                          participantController
                                              .isInstitutionalRegistrationCategory;
                                      return Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(height: isMobile ? 20 : 24),
                                          if (institutional) ...[
                                            _buildInstitutionSection(
                                              context,
                                              participantController,
                                              isMobile,
                                              isTablet,
                                            ),
                                            SizedBox(
                                              height: isMobile ? 20 : 24,
                                            ),
                                          ],
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Expanded(
                                                child: _buildYogaTeacherNameField(
                                                  context,
                                                  participantController,
                                                  isMobile,
                                                  isTablet,
                                                ),
                                              ),
                                              SizedBox(
                                                width: isTablet ? 12 : 16,
                                              ),
                                              Expanded(
                                                child: _buildYogaTeacherCellField(
                                                  context,
                                                  participantController,
                                                  isMobile,
                                                  isTablet,
                                                ),
                                              ),
                                            ],
                                          ),
                                          _buildPostalAddressField(
                                            participantController,
                                            isMobile,
                                          ),
                                        ],
                                      );
                                    }),
                                    Obx(() {
                                      if (participantController
                                          .isInstitutionalRegistrationCategory) {
                                        return const SizedBox.shrink();
                                      }
                                      if (participantController
                                          .isViewMode
                                          .value) {
                                        return const SizedBox.shrink();
                                      }
                                      return Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          SizedBox(height: isMobile ? 20 : 24),
                                          _buildRegistrationTermsAndPaymentSection(
                                            context,
                                            participantController,
                                            competitionController,
                                            isMobile,
                                          ),
                                        ],
                                      );
                                    }),
                                  ],
                                ),
                              ),
                              SizedBox(width: isTablet ? 16 : 24),
                              // Right side: Photo and Bonafide Certificate
                              Expanded(
                                flex: 1,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildPhotoField(
                                      context,
                                      participantController,
                                      isMobile,
                                      isTablet,
                                    ),
                                    SizedBox(height: isMobile ? 20 : 24),
                                    _buildBonafideCertificateField(
                                      context,
                                      participantController,
                                      isMobile,
                                      isTablet,
                                    ),
                                    SizedBox(height: isMobile ? 20 : 24),
                                    _buildEcoCertificateOptInField(
                                      context,
                                      participantController,
                                      isMobile,
                                    ),
                                    SizedBox(height: isMobile ? 20 : 24),
                                    _buildSpotRegistrationSection(
                                      context,
                                      participantController,
                                      competitionController,
                                      isMobile,
                                      isTablet,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                    if (isMobile) ...[
                      SizedBox(height: isMobile ? 20 : 24),
                      _buildRegistrationCategoryField(
                        context,
                        participantController,
                        isMobile,
                        isTablet,
                      ),
                      Obx(() {
                        final institutional = participantController
                            .isInstitutionalRegistrationCategory;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(height: isMobile ? 20 : 24),
                            if (institutional) ...[
                              _buildInstitutionSection(
                                context,
                                participantController,
                                isMobile,
                                isTablet,
                              ),
                              SizedBox(height: isMobile ? 20 : 24),
                            ],
                            _buildYogaTeacherNameField(
                              context,
                              participantController,
                              isMobile,
                              isTablet,
                            ),
                            SizedBox(height: isMobile ? 20 : 24),
                            _buildYogaTeacherCellField(
                              context,
                              participantController,
                              isMobile,
                              isTablet,
                            ),
                            _buildPostalAddressField(
                              participantController,
                              isMobile,
                            ),
                          ],
                        );
                      }),
                    ],
                    Obx(() {
                      if (!isMobile &&
                          !participantController
                              .isInstitutionalRegistrationCategory) {
                        return const SizedBox.shrink();
                      }
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: isMobile ? 24 : 32),
                          _buildRegistrationTermsAndPaymentSection(
                            context,
                            participantController,
                            competitionController,
                            isMobile,
                          ),
                        ],
                      );
                    }),

                    // Error Message (only show when not in list view)
                    Obx(() {
                      if (participantController.isListView.value) {
                        return const SizedBox.shrink();
                      }
                      if (participantController.errorMessage.value.isNotEmpty) {
                        return Container(
                          padding: const EdgeInsets.all(12),
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.red.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.error_outline, color: Colors.red),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  participantController.errorMessage.value,
                                  style: TextStyle(color: Colors.red[700]),
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    }),

                    // Action Buttons (Save and Cancel)
                    Obx(() {
                      // Show cancel button in view mode, hide save button
                      if (participantController.isViewMode.value) {
                        if (!widget.showViewCancelButton) {
                          return const SizedBox.shrink();
                        }
                        return Center(
                          child: cancelButton(
                            onPressed: () {
                              participantController.errorMessage.value = '';
                              if (widget.onViewBack != null) {
                                widget.onViewBack!();
                                return;
                              }
                              participantController.resetForm();
                              participantController.toggleViewMode(true);
                            },
                            width: isMobile ? null : 200,
                            isFullWidth: isMobile,
                          ),
                        );
                      }

                      // Hide buttons if not in edit mode (create mode shows buttons)
                      if (!participantController.isEditMode) {
                        final _ = competitionController.isOnDemandOrg.value;
                        final eventIdForLabel =
                            _eventIdForRegistrationSave(
                              participantController,
                              competitionController,
                            ) ??
                            '';
                        final submitLabel = participantController
                            .registrationSubmitButtonLabel(
                              competitionController,
                              eventIdForLabel,
                            );
                        return isMobile
                            ? Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  saveButton(
                                    onPressed: () async {
                                      // Clear any previous error messages
                                      participantController.errorMessage.value =
                                          '';

                                      final eventId =
                                          _eventIdForRegistrationSave(
                                            participantController,
                                            competitionController,
                                          );
                                      if (eventId == null || eventId.isEmpty) {
                                        participantController
                                                .errorMessage
                                                .value =
                                            'Please select a competition';
                                        return;
                                      }

                                      final success =
                                          await participantController
                                              .submitRegistrationForm(
                                                eventId: eventId,
                                                competitionController:
                                                    competitionController,
                                              );

                                      if (success && context.mounted) {
                                        participantController
                                                .errorMessage
                                                .value =
                                            '';
                                      }
                                    },
                                    isLoading: participantController
                                        .registrationSubmitBusy,
                                    text: submitLabel,
                                    isFullWidth: true,
                                  ),
                                  const SizedBox(height: 12),
                                  cancelButton(
                                    onPressed: () {
                                      // Clear error message and reset form
                                      participantController.errorMessage.value =
                                          '';
                                      participantController.resetForm();
                                    },
                                    isFullWidth: true,
                                  ),
                                ],
                              )
                            : Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    saveButton(
                                      onPressed: () async {
                                        // Clear any previous error messages
                                        participantController
                                                .errorMessage
                                                .value =
                                            '';

                                        final eventId =
                                            _eventIdForRegistrationSave(
                                              participantController,
                                              competitionController,
                                            );
                                        if (eventId == null ||
                                            eventId.isEmpty) {
                                          participantController
                                                  .errorMessage
                                                  .value =
                                              'Please select a competition';
                                          return;
                                        }

                                        final success =
                                            await participantController
                                                .submitRegistrationForm(
                                                  eventId: eventId,
                                                  competitionController:
                                                      competitionController,
                                                );

                                        if (success && context.mounted) {
                                          participantController
                                                  .errorMessage
                                                  .value =
                                              '';
                                        }
                                      },
                                      isLoading: participantController
                                          .registrationSubmitBusy,
                                      text: submitLabel,
                                      width: 280,
                                    ),
                                    const SizedBox(width: 16),
                                    cancelButton(
                                      onPressed: () {
                                        // Clear error message and reset form
                                        participantController
                                                .errorMessage
                                                .value =
                                            '';
                                        participantController.resetForm();
                                      },
                                      width: 200,
                                    ),
                                  ],
                                ),
                              );
                      }

                      // Edit mode: show both save and cancel buttons
                      return isMobile
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                saveButton(
                                  onPressed: () async {
                                    // Clear any previous error messages
                                    participantController.errorMessage.value =
                                        '';

                                    final eventId = _eventIdForRegistrationSave(
                                      participantController,
                                      competitionController,
                                    );
                                    if (eventId == null || eventId.isEmpty) {
                                      participantController.errorMessage.value =
                                          'Please select a competition';
                                      return;
                                    }

                                    final success = await participantController
                                        .submitRegistrationForm(
                                          eventId: eventId,
                                          competitionController:
                                              competitionController,
                                        );

                                    if (success && context.mounted) {
                                      // Clear error message on success
                                      participantController.errorMessage.value =
                                          '';
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: const Text(
                                            'Participant updated successfully',
                                          ),
                                          backgroundColor: Colors.green,
                                        ),
                                      );
                                      // Redirect to list view after successful update
                                      participantController.resetForm();
                                      participantController.toggleViewMode(
                                        true,
                                      );
                                    }
                                  },
                                  isLoading: participantController.isLoading,
                                  text: 'UPDATE',
                                  isFullWidth: true,
                                ),
                                const SizedBox(height: 12),
                                cancelButton(
                                  onPressed: () {
                                    // Clear error message, reset form and redirect to list view
                                    participantController.errorMessage.value =
                                        '';
                                    participantController.resetForm();
                                    participantController.toggleViewMode(true);
                                  },
                                  isFullWidth: true,
                                ),
                              ],
                            )
                          : Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  saveButton(
                                    onPressed: () async {
                                      // Clear any previous error messages
                                      participantController.errorMessage.value =
                                          '';

                                      final eventId =
                                          _eventIdForRegistrationSave(
                                            participantController,
                                            competitionController,
                                          );
                                      if (eventId == null || eventId.isEmpty) {
                                        participantController
                                                .errorMessage
                                                .value =
                                            'Please select a competition';
                                        return;
                                      }

                                      final success =
                                          await participantController
                                              .submitRegistrationForm(
                                                eventId: eventId,
                                                competitionController:
                                                    competitionController,
                                              );

                                      if (success && context.mounted) {
                                        // Clear error message on success
                                        participantController
                                                .errorMessage
                                                .value =
                                            '';
                                        SnackbarHelper.showSuccess(
                                          context,
                                          'Participant updated successfully',
                                        );
                                        // Redirect to list view after successful update
                                        participantController.resetForm();
                                        participantController.toggleViewMode(
                                          true,
                                        );
                                      }
                                    },
                                    isLoading: participantController.isLoading,
                                    text: 'UPDATE',
                                    width: 200,
                                  ),
                                  const SizedBox(width: 16),
                                  cancelButton(
                                    onPressed: () {
                                      // Clear error message, reset form and redirect to list view
                                      participantController.errorMessage.value =
                                          '';
                                      participantController.resetForm();
                                      participantController.toggleViewMode(
                                        true,
                                      );
                                    },
                                    width: 200,
                                  ),
                                ],
                              ),
                            );
                    }),
                  ],
                ),
              ),
            ),
          ),
      );

    if (widget.embeddedInLandingPage) {
      return formBody;
    }

    return Card(
      elevation: 4,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: formBody,
    );
  }

  Widget _embeddedOrScroll(Widget child) {
    if (widget.embeddedInLandingPage) return child;
    return PinnedVerticalScrollView(child: child);
  }

  Widget _buildCompetitionField(
    BuildContext context,
    ParticipantController controller,
    CompetitionController competitionController,
    bool isMobile,
    bool isTablet,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(label: 'COMPETITION :', bottomSpacing: 12),
        Obx(
          () {
            final _ = competitionController.competitions.length;
            final isLoadingChoices =
                competitionController.isLoadingHomeCompetitions.value ||
                (competitionController.competitions.isEmpty &&
                    competitionController.isLoading.value);
            if (isLoadingChoices) {
              return const LinearProgressIndicator(minHeight: 2);
            }

            return SearchableDropdownField(
              selectedValue: controller.selectedEventId.value.isNotEmpty
                  ? controller.selectedEventId.value
                  : null,
              hintText: 'Select Competition',
              enabled: !controller.isViewMode.value,
              fillColor: controller.isViewMode.value
                  ? Colors.grey[200]
                  : Colors.white,
              contentPadding: EdgeInsets.symmetric(
                horizontal: isMobile ? 12 : 16,
                vertical: 12,
              ),
              isDense: isMobile,
              items: competitionController.competitions
                  .where((c) => c.id != null)
                  .map(
                    (competition) => SearchableDropdownItem(
                      value: competition.id!,
                      label: competition.competitionName,
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                controller.selectedEventId.value = value;
                competitionController.ensureCompetitionLoadedForRegistration(
                  value,
                );
                controller.selectedCategories.clear();
                controller.selectedStage.value = '';
                controller.standard.value = '';
                controller.applySpotRegistrationRulesForSelectedEvent();
                controller.validateRegistrationFormOnFieldChange();
              },
              validator: !controller.isViewMode.value
                  ? (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select a competition';
                      }
                      return null;
                    }
                  : null,
            );
          },
        ),
      ],
    );
  }

  Widget _buildNameAndPhoneFields(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    final nameField = _buildNameField(
      context,
      controller,
      isMobile,
      isTablet,
    );
    final phoneField = _buildParticipantPhoneField(
      context,
      controller,
      isMobile,
      isTablet,
    );
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          nameField,
          SizedBox(height: isMobile ? 20 : 24),
          phoneField,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: nameField),
        SizedBox(width: isTablet ? 12 : 16),
        Expanded(child: phoneField),
      ],
    );
  }

  Widget _buildNameField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    return Column(
      key: controller.nameFieldKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(
          label: "Participant's Name :",
          hintText: '(This will reflect in your E-Certificate)',
          bottomSpacing: 6,
        ),
        Obx(() {
          final locked = controller.isViewMode.value ||
              _areIdentityFieldsLocked(controller);
          return _wrapLockedIdentityField(
            locked: _areIdentityFieldsLocked(controller),
            child: TextFormField(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              controller: controller.nameController,
              focusNode: controller.nameFocusNode,
              readOnly: locked,
              onChanged: locked
                  ? null
                  : (_) => controller.validateRegistrationFormOnFieldChange(),
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                filled: true,
                fillColor: locked ? Colors.grey[200] : Colors.white,
              ),
              validator: !locked
                  ? (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Participant name is required';
                      }
                      // Validate: Only period symbol for separating initial and name
                      final namePattern = RegExp(r'^[A-Za-z\s.]+$');
                      if (!namePattern.hasMatch(value.trim())) {
                        return 'Name can only contain letters, spaces, and periods';
                      }
                      return null;
                    }
                  : null,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildParticipantPhoneField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    return Column(
      key: controller.phoneFieldKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(
          label: 'Participant Phone / WhatsApp No :',
          hintText: '(10-digit mobile without +91 · WhatsApp number preferred)',
          bottomSpacing: 6,
        ),
        Obx(
          () => TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: controller.participantPhoneController,
            focusNode: controller.phoneFocusNode,
            readOnly: controller.isViewMode.value,
            onChanged: controller.isViewMode.value
                ? null
                : (_) => controller.validateRegistrationFormOnFieldChange(),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 10,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              counterText: '',
              filled: true,
              fillColor: controller.isViewMode.value
                  ? Colors.grey[200]
                  : Colors.white,
            ),
            validator: !controller.isViewMode.value
                ? (value) {
                    final cell = value?.trim() ?? '';
                    if (cell.isEmpty) {
                      return 'Participant phone is required';
                    }
                    if (cell.length != 10) {
                      return 'Phone number must be exactly 10 digits';
                    }
                    if (RegExp(r'^(\d)\1{9}$').hasMatch(cell)) {
                      return 'Invalid phone number';
                    }
                    if (cell == '9876543210' || cell == '0123456789') {
                      return 'Invalid phone number';
                    }
                    return null;
                  }
                : null,
          ),
        ),
      ],
    );
  }

  Widget _buildDateOfBirthField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    return Column(
      key: controller.dateOfBirthFieldKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(label: 'Date of Birth :', bottomSpacing: 8),
        Obx(() {
          final identityLocked = _areIdentityFieldsLocked(controller);
          final locked = controller.isViewMode.value || identityLocked;
          return _wrapLockedIdentityField(
            locked: identityLocked,
            child: TextFormField(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              readOnly: true,
              controller: TextEditingController(
                text: controller.dateOfBirth.value != null
                    ? app_date_utils.AppDateUtils.formatDate(
                        controller.dateOfBirth.value!,
                      )
                    : '',
              ),
              decoration: InputDecoration(
                hintText: 'DD/MM/YYYY',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                suffixIcon: const Icon(Icons.calendar_today),
                filled: true,
                fillColor: locked ? Colors.grey[200] : Colors.white,
              ),
              onTap: !locked
                  ? () async {
                      final DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate:
                            controller.dateOfBirth.value ?? DateTime.now(),
                        firstDate: DateTime(1900),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        controller.dateOfBirth.value = picked;
                        controller.validateRegistrationFormOnFieldChange();
                      }
                    }
                  : null,
              validator: !locked
                  ? (value) {
                      if (controller.dateOfBirth.value == null) {
                        return 'Please select date of birth';
                      }
                      return null;
                    }
                  : null,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAgeField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(label: 'Age :', bottomSpacing: 8),
        Obx(
          () => TextFormField(
            readOnly: true,
            controller: TextEditingController(
              text: controller.dateOfBirth.value != null
                  ? app_date_utils.AppDateUtils.calculateAge(
                      controller.dateOfBirth.value!,
                    ).toString()
                  : '',
            ),
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPhotoField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    return Column(
      key: controller.photoFieldKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(
          label: "Participant's Photo :",
          hintText: '(Required)',
          bottomSpacing: 8,
        ),
        Center(
          child: Obx(
            () => _buildImagePreview(
              controller.photoFile.value,
              controller.selectedImage.value,
              controller.existingPhotoUrl.value,
              isMobile ? 150 : 200,
              isMobile ? 150 : 200,
              defaultIcon: Icons.person,
              defaultText: 'No Photo',
              showError: controller.showPhotoError.value,
            ),
          ),
        ),
        Obx(() {
          if (!controller.showPhotoError.value) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              "Participant's photo is required",
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: isMobile ? 12 : 13,
              ),
              textAlign: TextAlign.center,
            ),
          );
        }),
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Center(
            child: Obx(
              () => PhotoSourceButtons(
                enabled: !controller.isViewMode.value,
                onPick: (source, ctx) =>
                    controller.pickParticipantPhoto(source, context: ctx),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            ParticipantController.participantPhotoUploadNotes,
            style: TextStyle(
              fontSize: isMobile ? 11 : 12,
              color: Colors.grey[600],
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildRegistrationTermsAndPaymentSection(
    BuildContext context,
    ParticipantController participantController,
    CompetitionController competitionController,
    bool isMobile,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!participantController.isViewMode.value &&
            !participantController.isEditMode) ...[
          RegistrationTermsSection(
            key: participantController.termsFieldKey,
            controller: participantController,
            isMobile: isMobile,
          ),
          SizedBox(height: isMobile ? 20 : 24),
        ],
        if (!participantController.isViewMode.value &&
            !participantController.isEditMode) ...[
          Obx(
            () => RegistrationPaymentSection(
              participantController: participantController,
              homeCompetition: _homeCompetitionForRegistration(
                participantController,
                competitionController,
              ),
              competitionController: competitionController,
              categoryId: participantController.selectedCategories.isNotEmpty
                  ? competitionController.getCategoryIdByName(
                      participantController.selectedCategories.first,
                    )
                  : null,
              isMobile: isMobile,
            ),
          ),
          SizedBox(height: isMobile ? 24 : 32),
        ],
      ],
    );
  }

  Widget _buildRegistrationCategoryField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(label: 'Registration Type :', bottomSpacing: 8),
        Obx(
          () => Row(
            children: [
              Expanded(
                child: RadioListTile<String>(
                  title: Text(
                    'Institutional Category',
                    style: TextStyle(fontSize: isMobile ? 13 : 14),
                  ),
                  value: 'INSTITUTIONAL',
                  groupValue: controller.registrationCategory.value,
                  onChanged: !controller.isViewMode.value
                      ? (value) {
                          if (value != null) {
                            controller.setRegistrationCategory(value);
                          }
                        }
                      : null,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ),
              Expanded(
                child: RadioListTile<String>(
                  title: Text(
                    'Open Category',
                    style: TextStyle(fontSize: isMobile ? 13 : 14),
                  ),
                  value: 'OPEN',
                  groupValue: controller.registrationCategory.value,
                  onChanged: !controller.isViewMode.value
                      ? (value) {
                          if (value != null) {
                            controller.setRegistrationCategory(value);
                          }
                        }
                      : null,
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGenderField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    return Column(
      key: controller.genderFieldKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(label: 'Sex :', bottomSpacing: 8),
        Obx(
          () => Row(
            children: [
              Expanded(
                child: RadioListTile<String>(
                  title: const Text('MALE'),
                  value: 'MALE',
                  groupValue: controller.gender.value,
                  onChanged: !controller.isViewMode.value
                      ? (value) {
                          if (value != null) {
                            controller.gender.value = value;
                            controller.validateRegistrationFormOnFieldChange();
                          }
                        }
                      : null,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              Expanded(
                child: RadioListTile<String>(
                  title: const Text('FEMALE'),
                  value: 'FEMALE',
                  groupValue: controller.gender.value,
                  onChanged: !controller.isViewMode.value
                      ? (value) {
                          if (value != null) {
                            controller.gender.value = value;
                            controller.validateRegistrationFormOnFieldChange();
                          }
                        }
                      : null,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  bool _isSpotRegistrationOptionVisible(
    PermissionStore permissionStore,
    ParticipantController participantController,
    CompetitionController competitionController,
  ) {
    if (!permissionStore.has('SHOW_SPOT_REGISTRATION_OPTION')) {
      return false;
    }
    if (competitionController.competitions.isEmpty) {
      return false;
    }
    return participantController.isSpotRegistrationOptionVisible;
  }

  Widget _buildSpotRegistrationSection(
    BuildContext context,
    ParticipantController participantController,
    CompetitionController competitionController,
    bool isMobile,
    bool isTablet, {
    bool includeBottomSpacing = false,
  }) {
    return Obx(() {
      final permissionStore = Get.isRegistered<PermissionStore>()
          ? Get.find<PermissionStore>()
          : Get.put(PermissionStore());
      final _ = competitionController.competitions.length;
      final visible = _isSpotRegistrationOptionVisible(
        permissionStore,
        participantController,
        competitionController,
      );
      if (!visible) {
        return const SizedBox.shrink();
      }
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSpotRegistrationField(
            context,
            participantController,
            isMobile,
            isTablet,
          ),
          if (includeBottomSpacing) SizedBox(height: isMobile ? 20 : 24),
        ],
      );
    });
  }

  Widget _buildSpotRegistrationField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(label: 'Spot Registration :', bottomSpacing: 8),
        Obx(
          () => Row(
            children: [
              Expanded(
                child: RadioListTile<bool>(
                  title: const Text('No'),
                  value: false,
                  groupValue: controller.isSpotRegistration.value,
                  onChanged: !controller.isViewMode.value
                      ? (value) {
                          if (value != null) {
                            controller.isSpotRegistration.value = value;
                            controller.validateRegistrationFormOnFieldChange();
                          }
                        }
                      : null,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              Expanded(
                child: RadioListTile<bool>(
                  title: const Text('Yes'),
                  value: true,
                  groupValue: controller.isSpotRegistration.value,
                  onChanged: !controller.isViewMode.value
                      ? (value) {
                          if (value != null) {
                            controller.isSpotRegistration.value = value;
                            controller.validateRegistrationFormOnFieldChange();
                          }
                        }
                      : null,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEcoCertificateOptInField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(label: 'E-Certificate :', bottomSpacing: 8),
        CheckboxListTile(
          value: true,
          onChanged: null,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          activeColor: Colors.green,
          title: Text(
            'Save Trees. Go Green. Opt for a Downloadable E-Certificate',
            style: TextStyle(fontSize: isMobile ? 12 : 13),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryField(
    BuildContext context,
    ParticipantController controller,
    CompetitionController competitionController,
    bool isMobile,
    bool isTablet,
  ) {
    return Column(
      key: controller.categoryFieldKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(label: 'Category :', bottomSpacing: 12),
        Obx(() {
          final _ = competitionController.competitions.length;
          if (competitionController.isLoadingRegistrationCompetition.value) {
            return const LinearProgressIndicator(minHeight: 2);
          }

          final availableCategories = _categoryOptionsForRegistration(
            controller,
            competitionController,
          );
          final selectedValue = _selectedCategoryValueKey(
            controller,
            availableCategories,
          );
          final identityLocked = _areIdentityFieldsLocked(controller);
          final locked = controller.isViewMode.value || identityLocked;

          return _wrapLockedIdentityField(
            locked: identityLocked,
            child: DropdownButtonFormField<String>(
              autovalidateMode: AutovalidateMode.onUserInteraction,
              value: selectedValue,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                filled: true,
                fillColor: locked ? Colors.grey[200] : Colors.white,
              ),
              hint: const Text('Select Category'),
              items: availableCategories.map((option) {
                return DropdownMenuItem<String>(
                  value: option.valueKey,
                  child: Text(
                    option.displayLabel,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: !locked
                  ? (value) {
                      final option = RegistrationCategoryOption.tryParse(value);
                      if (option != null) {
                        _applyRegistrationCategorySelection(controller, option);
                      }
                    }
                  : null,
              validator: !locked
                  ? (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select a category';
                      }
                      return null;
                    }
                  : null,
              isExpanded: true,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildGroupField(
    BuildContext context,
    ParticipantController controller,
    CompetitionController competitionController,
    bool isMobile,
    bool isTablet,
  ) {
    return Column(
      key: controller.groupFieldKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(label: 'Select Group :', bottomSpacing: 8),
        Obx(() {
          final _ = competitionController.competitions.length;
          // Rebuild when category changes so groups reload from that config.
          final selectedCategory = controller.selectedCategories.isNotEmpty
              ? controller.selectedCategories.first
              : '';
          final selectedCategoryMode = controller.selectedCategoryMode.value;
          if (competitionController.isLoadingRegistrationCompetition.value) {
            return const LinearProgressIndicator(minHeight: 2);
          }

          final selectedCompetition = _competitionForRegistration(
            controller,
            competitionController,
          );

          final groupStageEntries = _groupStageEntriesForRegistration(
            selectedCompetition,
            competitionController,
            categoryName: selectedCategory,
            categoryMode: selectedCategoryMode,
          );

          final allGroupsWithStage = groupStageEntries
              .map((e) => '${e.groupName} (GROUP ${e.stageName})')
              .toList();

          // Find current value - match by formatted string or group name
          String? currentValue;
          if (controller.standard.value.isNotEmpty) {
            // Compare ignoring case: the category config may hold "ALL" while
            // the saved registration returns the group master name "All".
            final savedGroup = controller.standard.value.trim().toLowerCase();
            final savedStage =
                controller.selectedStage.value.trim().toLowerCase();
            final sameGroup = groupStageEntries
                .where(
                  (e) => e.groupName.trim().toLowerCase() == savedGroup,
                )
                .toList();
            // The same group (e.g. "V") can exist in several stages — prefer
            // the entry for the registration's own stage.
            final match = sameGroup.firstWhereOrNull(
                  (e) => e.stageName.trim().toLowerCase() == savedStage,
                ) ??
                sameGroup.firstOrNull;
            if (match != null) {
              currentValue = '${match.groupName} (GROUP ${match.stageName})';
            }
          }

          final identityLocked = _areIdentityFieldsLocked(controller);
          final locked =
              controller.isViewMode.value || identityLocked;

          return _wrapLockedIdentityField(
            locked: identityLocked,
            child: DropdownButtonFormField<String>(
              key: ValueKey(
                'group-for-category-$selectedCategory-$selectedCategoryMode',
              ),
              autovalidateMode: AutovalidateMode.onUserInteraction,
              value: currentValue,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                filled: true,
                fillColor: locked ? Colors.grey[200] : Colors.white,
              ),
              hint: Text(
                selectedCategory.isEmpty
                    ? 'Select category first'
                    : (allGroupsWithStage.isEmpty
                        ? 'No groups for this category'
                        : 'Select Group'),
              ),
              items: allGroupsWithStage.map((formattedGroup) {
                // Online challenges have no physical stage — show group only.
                final isOnline =
                    selectedCategoryMode.trim().toUpperCase() == 'ONLINE';
                return DropdownMenuItem<String>(
                  value: formattedGroup,
                  child: Text(
                    isOnline
                        ? formattedGroup.split(' (GROUP').first.trim()
                        : formattedGroup,
                  ),
                );
              }).toList(),
              onChanged: locked || allGroupsWithStage.isEmpty
                  ? null
                  : (value) {
                      if (value != null) {
                        final groupName = value.split(' (GROUP').first.trim();
                        final stagePart = value
                            .split('GROUP ')
                            .last
                            .replaceAll(')', '');
                        controller.standard.value = groupName;
                        controller.selectedStage.value = stagePart;
                        controller.validateRegistrationFormOnFieldChange();
                      }
                    },
              validator: locked
                  ? null
                  : (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please select a group';
                      }
                      return null;
                    },
              isExpanded: true,
            ),
          );
        }),
      ],
    );
  }

  /// OPEN category only, when the category posts certificates
  /// (category setup → Gifts → "Send certificate by post").
  Widget _buildPostalAddressField(
    ParticipantController controller,
    bool isMobile,
  ) {
    return Obx(() {
      if (!controller.requiresPostalAddress) {
        return const SizedBox.shrink();
      }
      final viewMode = controller.isViewMode.value;
      return Column(
        key: controller.postalAddressFieldKey,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(height: isMobile ? 20 : 24),
          const FormLabelWithHint(
            label: 'Postal Address for Certificate :',
            hintText: '(Door no, street, area, city, PIN code)',
            bottomSpacing: 5,
          ),
          TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: controller.addressController,
            focusNode: controller.postalAddressFocusNode,
            readOnly: viewMode,
            minLines: 3,
            maxLines: 4,
            maxLength: 500,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            textCapitalization: TextCapitalization.words,
            onChanged: viewMode
                ? null
                : (_) => controller.validateRegistrationFormOnFieldChange(),
            decoration: InputDecoration(
              helperText:
                  'Your certificate will be posted to this address.',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              filled: true,
              fillColor: viewMode ? Colors.grey[200] : Colors.white,
            ),
            validator: viewMode
                ? null
                : (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Postal address is required';
                    }
                    if (value.trim().length < 10) {
                      return 'Please enter the full address with PIN code';
                    }
                    return null;
                  },
          ),
        ],
      );
    });
  }

  Widget _buildYogaTeacherNameField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    return Obx(() {
      final requiredField = controller.isInstitutionalRegistrationCategory;
      return Column(
        key: controller.yogaTeacherNameFieldKey,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FormLabelWithHint(
            label: requiredField
                ? 'Yoga Teacher Name :'
                : 'Yoga Teacher Name (optional) :',
            bottomSpacing: 10,
          ),
          TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: controller.yogaMasterNameController,
            focusNode: controller.yogaTeacherNameFocusNode,
            readOnly: controller.isViewMode.value,
            onChanged: controller.isViewMode.value
                ? null
                : (_) => controller.validateRegistrationFormOnFieldChange(),
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              filled: true,
              fillColor: controller.isViewMode.value
                  ? Colors.grey[200]
                  : Colors.white,
            ),
            validator: !controller.isViewMode.value
                ? (value) {
                    if (requiredField &&
                        (value == null || value.trim().isEmpty)) {
                      return 'Yoga teacher name is required';
                    }
                    return null;
                  }
                : null,
          ),
        ],
      );
    });
  }

  Widget _buildYogaTeacherCellField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    return Obx(() {
      final requiredField = controller.isInstitutionalRegistrationCategory;
      return Column(
        key: controller.yogaTeacherCellFieldKey,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FormLabelWithHint(
            label: requiredField
                ? 'Yoga Teacher Cell :'
                : 'Yoga Teacher Cell (optional) :',
            hintText: '(Without +91)',
            bottomSpacing: 5,
          ),
          TextFormField(
            autovalidateMode: AutovalidateMode.onUserInteraction,
            controller: controller.yogaMasterContactController,
            focusNode: controller.yogaTeacherCellFocusNode,
            readOnly: controller.isViewMode.value,
            onChanged: controller.isViewMode.value
                ? null
                : (_) => controller.validateRegistrationFormOnFieldChange(),
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            maxLength: 10,
            decoration: InputDecoration(
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              counterText: '',
              filled: true,
              fillColor: controller.isViewMode.value
                  ? Colors.grey[200]
                  : Colors.white,
            ),
            validator: !controller.isViewMode.value
                ? (value) {
                    final cell = value?.trim() ?? '';
                    if (cell.isEmpty) {
                      return requiredField
                          ? 'Yoga teacher cell is required'
                          : null;
                    }
                    if (cell.length != 10) {
                      return 'Cell number must be exactly 10 digits';
                    }
                    if (RegExp(r'^(\d)\1{9}$').hasMatch(cell)) {
                      return 'Invalid cell number';
                    }
                    if (cell == '9876543210' || cell == '0123456789') {
                      return 'Invalid cell number';
                    }
                    return null;
                  }
                : null,
          ),
        ],
      );
    });
  }

  Widget _buildInstitutionSection(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    final theme = Theme.of(context);
    final headingStyle = theme.textTheme.titleMedium?.copyWith(
      fontWeight: FontWeight.bold,
      letterSpacing: 0.6,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('INSTITUTION', style: headingStyle),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(isMobile ? 12 : 16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey[300]!),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildInstitutionSearchFilters(
                context,
                controller,
                isMobile,
                isTablet,
              ),
              SizedBox(height: isMobile ? 12 : 16),
              _buildInstitutionNameField(
                context,
                controller,
                isMobile,
                isTablet,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildInstitutionSearchFilters(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    return Obx(() {
      if (controller.isViewMode.value) {
        return const SizedBox.shrink();
      }
      controller.ensureInstitutionSearchFiltersLoaded();

      InputDecoration filterDecoration({Widget? suffixIcon}) {
        return InputDecoration(
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          filled: true,
          fillColor: Colors.white,
          suffixIcon: suffixIcon,
        );
      }

      final loadingLocations =
          controller.isLoadingInstitutionSearchLocations.value;
      final stateId = controller.institutionSearchFilterStateId.value;
      final loadingDistricts =
          controller.isLoadingInstitutionSearchDistricts.value;
      // Rebuild when cities for the state load (district list is derived).
      final districtListVersion = controller.institutionSearchDistricts.length;
      if (controller.institutionSearchFilterTypeId.value > 0) {
        controller.setInstitutionSearchFilterType(0);
      }

      final stateField = loadingLocations
          ? TextFormField(
              readOnly: true,
              style: TextStyle(fontSize: isMobile ? 14 : 15),
              decoration: filterDecoration(
                suffixIcon: const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ).copyWith(hintText: 'Loading states...'),
            )
          : StateSearchField(
              textEditingController:
                  controller.institutionFilterStateTextController,
              focusNode: controller.institutionFilterStateFocusNode,
              states: List.from(controller.institutionSearchStates),
              decorationBuilder: filterDecoration,
              isMobile: isMobile,
              onStateId: controller.setInstitutionSearchFilterState,
            );

      final districtField = loadingDistricts
          ? TextFormField(
              readOnly: true,
              style: TextStyle(fontSize: isMobile ? 14 : 15),
              decoration: filterDecoration(
                suffixIcon: const Padding(
                  padding: EdgeInsets.all(12),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ).copyWith(hintText: 'Loading districts...'),
            )
          : (stateId <= 0
                ? TextFormField(
                    readOnly: true,
                    style: TextStyle(fontSize: isMobile ? 14 : 15),
                    decoration: filterDecoration().copyWith(
                      hintText: 'Select state first',
                    ),
                  )
                : DistrictSearchField(
                    key: ValueKey(
                      'inst_search_district_${stateId}_$districtListVersion',
                    ),
                    textEditingController:
                        controller.institutionFilterDistrictTextController,
                    focusNode: controller.institutionFilterDistrictFocusNode,
                    districts: List<DistrictModel>.from(
                      controller.institutionSearchDistricts,
                    ),
                    decorationBuilder: filterDecoration,
                    isMobile: isMobile,
                  ));

      final filterChildren = isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [stateField, const SizedBox(height: 12), districtField],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: stateField),
                SizedBox(width: isTablet ? 10 : 12),
                Expanded(child: districtField),
              ],
            );

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FormLabelWithHint(
            label: 'Narrow search (optional)',
            hintText: 'Search state & district by typing',
            bottomSpacing: 8,
          ),
          filterChildren,
        ],
      );
    });
  }

  Widget _buildInstitutionNameField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    return Column(
      key: controller.institutionFieldKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FormLabelWithHint(label: 'Institution Name :', bottomSpacing: 8),
        Obx(() {
          final resetTrigger = controller.formResetTrigger.value;
          final institutionRevision = controller.institutionFieldRevision.value;
          final isEdit = controller.isEditMode;
          final participantId = controller.participantToEdit.value?.id ?? '';
          final institutionName = controller.schoolNameController.text.trim();
          final institutionKey = isEdit && participantId.isNotEmpty
              ? 'institution-edit-$participantId-$institutionRevision-$institutionName'
              : 'institution-new-$resetTrigger-$institutionRevision';

          return InstitutionNameAutocompleteField(
            autocompleteKey: institutionKey,
            formTextController: controller.schoolNameController,
            onSearch: (q) => controller.searchInstitutions(q),
            suggestions: controller.institutionSuggestions,
            isLoading: controller.isLoadingInstitutions,
            onInstitutionSelected: controller.selectInstitution,
            onClear: () {
              controller.selectedInstitutionId.value = null;
              controller.participantInstitutionId.value = null;
              controller.validateRegistrationFormOnFieldChange();
            },
            onValueChanged: controller.validateRegistrationFormOnFieldChange,
            isViewMode: controller.isViewMode,
            validator: !controller.isViewMode.value
                ? (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Institution name is required';
                    }
                    return null;
                  }
                : null,
            onAddNewInstitution: (ctx, searchText) =>
                _showAddInstitutionDialog(ctx, controller, searchText),
          );
        }),
      ],
    );
  }

  Widget _buildBonafideCertificateField(
    BuildContext context,
    ParticipantController controller,
    bool isMobile,
    bool isTablet,
  ) {
    return Obx(() {
      if (!controller.isBonafideCertificateApplicable) {
        return const SizedBox.shrink();
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FormLabelWithHint(
            label: 'Bonafide Certificate / ID Card:',
            hintText: '(Applicable only for Govt / Govt Aided School)',
            bottomSpacing: 8,
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              return Obx(
                () => _buildBonafideCertificatePreview(
                  controller,
                  constraints.maxWidth,
                  isMobile ? 150 : 200,
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Obx(() {
              final hasCertificate = controller.hasBonafideCertificateSelected;

              if (controller.isViewMode.value) {
                return const SizedBox.shrink();
              }

              return Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () =>
                          _pickBonafideCertificate(controller, context),
                      icon: const Icon(Icons.upload_file, size: 16),
                      label: const Text(
                        'BROWSE',
                        style: TextStyle(fontSize: 12),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 36),
                      ),
                    ),
                    if (hasCertificate) ...[
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => _removeBonafideCertificate(controller),
                        icon: const Icon(Icons.delete_outline, size: 16),
                        label: const Text(
                          'REMOVE',
                          style: TextStyle(fontSize: 12),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          minimumSize: const Size(0, 36),
                          foregroundColor: Colors.red,
                          side: BorderSide(color: Colors.red),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              ParticipantController.bonafideUploadNotes,
              style: TextStyle(
                fontSize: isMobile ? 11 : 12,
                color: Colors.grey[600],
                height: 1.4,
              ),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildBonafideCertificatePreview(
    ParticipantController controller,
    double width,
    double height,
  ) {
    if (controller.isBonafidePdf) {
      final displayName = controller.bonafideFileName.value.trim().isNotEmpty
          ? controller.bonafideFileName.value.trim()
          : 'PDF certificate';
      final fileSize = controller.bonafideBytes.value?.length;
      return _buildBonafidePdfCard(
        fileName: displayName,
        fileSizeBytes: fileSize,
        width: width,
        height: height,
      );
    }

    return _buildImagePreview(
      controller.bonafideFile.value,
      controller.bonafideImage.value,
      controller.existingCertificateUrl.value,
      width,
      height,
      defaultIcon: Icons.description,
      defaultText: 'No Certificate or ID Card',
      memoryBytes: controller.bonafideBytes.value,
      previewKey:
          controller.bonafideImage.value?.path ??
          controller.bonafideFileName.value,
    );
  }

  Widget _buildBonafidePdfCard({
    required String fileName,
    int? fileSizeBytes,
    required double width,
    required double height,
  }) {
    String formatSize(int bytes) {
      if (bytes < 1024) return '$bytes B';
      if (bytes < 1024 * 1024) {
        return '${(bytes / 1024).toStringAsFixed(bytes < 10 * 1024 ? 1 : 0)} KB';
      }
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    final subtitle = [
      if (fileSizeBytes != null) formatSize(fileSizeBytes),
      'PDF',
    ].join(' • ');

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
        color: const Color(0xFFE7E7E7),
      ),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(6),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(height: 4, color: const Color(0xFFE53935)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 50,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBEE),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.picture_as_pdf,
                      color: Color(0xFFE53935),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          fileName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickBonafideCertificate(
    ParticipantController controller,
    BuildContext context,
  ) async {
    final picked = await controller.pickBonafideCertificate();
    if (!context.mounted) return;

    if (picked) {
      SnackbarHelper.showSuccess(
        context,
        'Bonafide certificate or ID card selected',
      );
    } else if (controller.errorMessage.value.isNotEmpty) {
      SnackbarHelper.showError(context, controller.errorMessage.value);
    }
  }

  void _removeBonafideCertificate(ParticipantController controller) {
    controller.bonafideFile.value = null;
    controller.bonafideImage.value = null;
    controller.bonafideBytes.value = null;
    controller.bonafideFileName.value = '';
    controller.existingCertificateUrl.value = '';
    controller.errorMessage.value = '';
  }

  Widget _buildImagePreview(
    File? file,
    XFile? xFile,
    String? imageUrl,
    double width,
    double height, {
    IconData defaultIcon = Icons.image,
    String defaultText = 'No Image',
    Uint8List? memoryBytes,
    Object? previewKey,
    bool showError = false,
  }) {
    final hasMemoryImage = memoryBytes != null && memoryBytes.isNotEmpty;
    final hasLocalImage =
        hasMemoryImage ||
        (xFile != null) ||
        (file != null && file.existsSync());
    final hasUrlImage = imageUrl != null && imageUrl.isNotEmpty;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: showError ? Colors.red : Colors.grey[300]!,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: hasLocalImage
            ? (hasMemoryImage
                  ? Image.memory(
                      memoryBytes,
                      key: ValueKey(previewKey ?? memoryBytes.hashCode),
                      fit: BoxFit.cover,
                      width: width,
                      height: height,
                    )
                  : _buildLocalImagePreview(
                      file: file,
                      xFile: xFile,
                      defaultIcon: defaultIcon,
                      defaultText: defaultText,
                      previewKey: previewKey,
                    ))
            : hasUrlImage
            ? _buildNetworkImage(imageUrl, defaultIcon, defaultText)
            : _buildDefaultPreview(defaultIcon, defaultText),
      ),
    );
  }

  Widget _buildLocalImagePreview({
    required File? file,
    required XFile? xFile,
    required IconData defaultIcon,
    required String defaultText,
    Object? previewKey,
  }) {
    if (file != null && file.existsSync()) {
      return Image.file(
        file,
        key: ValueKey(previewKey ?? file.path),
        fit: BoxFit.cover,
      );
    }

    if (xFile != null) {
      return FutureBuilder<Uint8List>(
        key: ValueKey(previewKey ?? xFile.path),
        future: xFile.readAsBytes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(strokeWidth: 2),
            );
          }
          if (snapshot.hasData && snapshot.data!.isNotEmpty) {
            return Image.memory(snapshot.data!, fit: BoxFit.cover);
          }
          return _buildDefaultPreview(defaultIcon, defaultText);
        },
      );
    }

    return _buildDefaultPreview(defaultIcon, defaultText);
  }

  Widget _buildDefaultPreview(IconData icon, String text) {
    return Container(
      color: Colors.grey[200],
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.grey[400], size: 40),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600], fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkImage(
    String imageUrl,
    IconData defaultIcon,
    String defaultText,
  ) {
    // Create headers with authentication token
    final headers = <String, String>{};
    try {
      final token = StorageService.getString(AppConstants.tokenKey);
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    } catch (e) {
      // If token retrieval fails, continue without auth header
    }

    // Use imageUrl as key to force reload when URL changes (including cache-busting parameter)
    return Image.network(
      imageUrl,
      key: ValueKey(imageUrl), // Force rebuild when URL changes
      fit: BoxFit.cover,
      headers: headers,
      cacheWidth: null, // Don't cache width
      cacheHeight: null, // Don't cache height
      errorBuilder: (context, error, stackTrace) {
        return _buildDefaultPreview(defaultIcon, defaultText);
      },
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Center(
          child: CircularProgressIndicator(
            value: loadingProgress.expectedTotalBytes != null
                ? loadingProgress.cumulativeBytesLoaded /
                      loadingProgress.expectedTotalBytes!
                : null,
          ),
        );
      },
    );
  }

  void _showAddInstitutionDialog(
    BuildContext context,
    ParticipantController participantController,
    String institutionName,
  ) {
    final schoolController = Get.put(SchoolController());

    // Pre-fill the institution name
    schoolController.institutionNameController.text = institutionName;
    schoolController.isListView.value = false; // Show create form

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        // Use Builder to ensure we have access to MediaQuery from the dialog's context
        return Builder(
          builder: (builderContext) {
            // Safely get MediaQuery - use dialogContext if available, otherwise use builderContext
            final mediaQuery =
                MediaQuery.maybeOf(dialogContext) ??
                MediaQuery.maybeOf(builderContext) ??
                MediaQuery.of(context);

            final screenWidth = mediaQuery.size.width;
            final screenHeight = mediaQuery.size.height;
            final isMobile = screenWidth < 600;
            final isTablet = screenWidth >= 600 && screenWidth < 1024;

            // Calculate responsive width
            double dialogWidth;
            if (isMobile) {
              dialogWidth = screenWidth - 32; // Full width minus padding
            } else if (isTablet) {
              dialogWidth = screenWidth * 0.85; // 85% of screen width
            } else {
              dialogWidth =
                  1200; // Fixed width for desktop (increased from 800)
            }

            return Dialog(
              insetPadding: EdgeInsets.all(16),
              child: Container(
                width: dialogWidth,
                constraints: BoxConstraints(
                  maxHeight: screenHeight * (isMobile ? 0.95 : 0.9),
                  maxWidth: screenWidth - (isMobile ? 32 : 48),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Header
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.green[700],
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(8),
                          topRight: Radius.circular(8),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Add New Institution',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.white),
                            onPressed: () {
                              Navigator.pop(dialogContext);
                              // Clear the pre-filled name when dialog is closed
                              schoolController.institutionNameController
                                  .clear();
                            },
                          ),
                        ],
                      ),
                    ),
                    // Form content
                    Expanded(
                      child: PinnedVerticalScrollView(
                        child: const SchoolCreateScreen(hideButtons: true),
                      ),
                    ),
                    // Action buttons
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(color: Colors.grey[300]!),
                        ),
                      ),
                      child: Obx(
                        () => Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () {
                                Navigator.pop(dialogContext);
                                // Clear the pre-filled name when dialog is closed
                                schoolController.institutionNameController
                                    .clear();
                              },
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton(
                              onPressed: schoolController.isLoading.value
                                  ? null
                                  : () async {
                                      await schoolController.submitSchool();
                                      if (schoolController
                                              .errorMessage
                                              .value
                                              .isEmpty &&
                                          !schoolController.isLoading.value) {
                                        // Success - close dialog and refresh institution search
                                        Navigator.pop(dialogContext);

                                        // Refresh the institution search with the new institution
                                        await participantController
                                            .searchInstitutions(
                                              institutionName,
                                              useInstitutionSearchFilters:
                                                  false,
                                            );

                                        // Select the newly created institution if found
                                        final newInstitution =
                                            participantController
                                                .institutionSuggestions
                                                .firstWhereOrNull(
                                                  (inst) =>
                                                      inst.institutionName
                                                          .toLowerCase()
                                                          .trim() ==
                                                      institutionName
                                                          .toLowerCase()
                                                          .trim(),
                                                );
                                        if (newInstitution != null) {
                                          participantController
                                              .selectInstitution(
                                                newInstitution,
                                              );
                                        }

                                        // Clear the school controller form
                                        schoolController.resetForm();
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green[700],
                                foregroundColor: Colors.white,
                              ),
                              child: schoolController.isLoading.value
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    )
                                  : const Text('Save'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}






