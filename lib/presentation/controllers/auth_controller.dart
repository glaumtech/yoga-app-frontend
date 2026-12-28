import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:yoga_champ/core/utils/storage_service.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/models/user_model.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/organization_mandatory_gate_service.dart';
import '../../core/services/first_competition_gate_service.dart';
import '../../routes/app_routes.dart';
import 'participant_controller.dart';
import 'participant_registration_form_controller.dart';
import 'user_management_controller.dart';
import 'competition_controller.dart';
import 'competitions_list_controller.dart';
import 'school_controller.dart';
import 'reports_controller.dart';
import 'organization_setup_controller.dart';
import 'settings_controller.dart';
import 'reports_participants_tab_controller.dart';
import 'reports_registered_participants_tab_controller.dart';
import 'reports_users_tab_controller.dart';
import '../../core/utils/organization_mandatory_checker.dart';
import '../../core/utils/permission_store.dart';
import '../../core/theme/role_theme_controller.dart';

class AuthController extends GetxController {
  final AuthRepository _authRepository = AuthRepository();

  final Rx<UserModel?> currentUser = Rx<UserModel?>(null);
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  // Login form controllers
  final nameController =
      TextEditingController(); // Changed from emailController
  final passwordController = TextEditingController();
  final formKey = GlobalKey<FormState>();

  // Login form state
  final selectedRole = AppConstants.roleUser.obs;
  final obscurePassword = true.obs;
  final RxString selectedCompetitionId = ''.obs; // For competition dropdown

  // Signup form controllers
  final signUpNameController = TextEditingController();
  final signUpEmailController = TextEditingController();
  final signUpPasswordController = TextEditingController();
  final signUpConfirmPasswordController = TextEditingController();
  final signUpPhoneController = TextEditingController();
  final signUpFormKey = GlobalKey<FormState>();

  // Signup form state
  final signUpSelectedRole = AppConstants.roleUser.obs;
  final signUpObscurePassword = true.obs;
  final signUpObscureConfirmPassword = true.obs;

  @override
  void onInit() {
    super.onInit();
    checkAuthStatus();
  }

  @override
  void onClose() {
    nameController.dispose(); // Changed from emailController
    passwordController.dispose();
    signUpNameController.dispose();
    signUpEmailController.dispose();
    signUpPasswordController.dispose();
    signUpConfirmPasswordController.dispose();
    signUpPhoneController.dispose();
    super.onClose();
  }

  Future<void> checkAuthStatus() async {
    try {
      print('Checking auth status...');
      final token = StorageService.getString(AppConstants.tokenKey);
      print('Token from storage: ${token != null ? "exists" : "null"}');

      final user = await _authRepository.getCurrentUser();
      if (user != null) {
        print('User found in storage: ${user.username}');
        currentUser.value = user;

        // No additional controller preload required here.
      } else {
        print('No user found in storage');
      }
    } catch (e) {
      print('Error checking auth status: $e');
    }
  }

  Future<bool> signUp({
    required String email,
    required String password,
    required String confirmPassword,
    required String username,
    required String role,
    String? phoneNo,
  }) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await _authRepository.signUp(
        email: email,
        password: password,
        confirmPassword: confirmPassword,
        username: username,
        role: role,
        phoneNo: phoneNo,
      );

      if (response.success && response.data != null) {
        currentUser.value = response.data;
        isLoading.value = false;
        return true;
      } else {
        errorMessage.value = response.message ?? 'Sign up failed';
        isLoading.value = false;
        return false;
      }
    } catch (e) {
      errorMessage.value = 'An error occurred: ${e.toString()}';
      isLoading.value = false;
      return false;
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      final response = await _authRepository.signIn(
        email: email,
        password: password,
      );

      if (response.success && response.data != null) {
        currentUser.value = response.data;
        isLoading.value = false;

        return true;
      } else {
        errorMessage.value = response.message ?? 'Sign in failed';
        isLoading.value = false;
        return false;
      }
    } catch (e) {
      errorMessage.value = 'An error occurred: ${e.toString()}';
      isLoading.value = false;
      return false;
    }
  }

  // Login form validation
  String? validateName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your username';
    }
    return null;
  }

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your password';
    }
    if (value.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  void togglePasswordVisibility() {
    obscurePassword.value = !obscurePassword.value;
  }

  void setSelectedRole(String role) {
    selectedRole.value = role;
  }

  // Signup form validation
  String? validateSignUpName(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your name';
    }
    return null;
  }

  String? validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your email';
    }
    if (!GetUtils.isEmail(value)) {
      return 'Please enter a valid email';
    }
    return null;
  }

  String? validatePhone(String? value) {
    if (value != null && value.isNotEmpty) {
      if (!GetUtils.isPhoneNumber(value)) {
        return 'Please enter a valid phone number';
      }
    }
    return null;
  }

  String? validateConfirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }
    if (value != password) {
      return 'Passwords do not match';
    }
    return null;
  }

  void toggleSignUpPasswordVisibility() {
    signUpObscurePassword.value = !signUpObscurePassword.value;
  }

  void toggleSignUpConfirmPasswordVisibility() {
    signUpObscureConfirmPassword.value = !signUpObscureConfirmPassword.value;
  }

  void setSignUpSelectedRole(String role) {
    signUpSelectedRole.value = role;
  }

  Future<void> handleSignUp(BuildContext context) async {
    if (signUpFormKey.currentState!.validate()) {
      final success = await signUp(
        email: signUpEmailController.text.trim(),
        password: signUpPasswordController.text,
        confirmPassword: signUpConfirmPasswordController.text,
        username: signUpNameController.text.trim(),
        role: signUpSelectedRole.value,
        phoneNo: signUpPhoneController.text.trim().isNotEmpty
            ? signUpPhoneController.text.trim()
            : null,
      );

      if (success && context.mounted) {
        // // Small delay to ensure token is saved
        // await Future.delayed(const Duration(milliseconds: 100));

        // final token = StorageService.getString(AppConstants.tokenKey);
        // print('Token before navigation: ${token != null ? "exists" : "null"}');

        // Navigate to home
        if (context.mounted) {
          try {
            context.go(AppRoutes.login);
          } catch (e) {
            print('Navigation error: $e');
            // Fallback: use GetX navigation
            Get.offAllNamed(AppRoutes.login);
          }
        }
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage.value),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> handleLogin(BuildContext context) async {
    print('handleLogin called ${isLoading.value}');
    // Clear previous error message
    errorMessage.value = '';

    // Ensure form key is initialized
    if (formKey.currentState == null) {
      errorMessage.value = 'Form not initialized. Please refresh the page.';
      return;
    }

    if (formKey.currentState!.validate()) {
      try {
        isLoading.value = true;
        errorMessage.value = '';

        // Get UserManagementController
        final userController = Get.put(UserManagementController());

        // Get competition ID if selected
        int? competitionId;
        if (selectedCompetitionId.value.isNotEmpty) {
          competitionId = int.tryParse(selectedCompetitionId.value);
        }

        // Call login using UserManagementController
        final success = await userController.login(
          name: nameController.text.trim(),
          password: passwordController.text,
          competitionId: competitionId,
        );

        if (success && context.mounted) {
          // Small delay to ensure token is saved
          await Future.delayed(const Duration(milliseconds: 100));

          if (Get.isRegistered<CompetitionController>()) {
            final competitionController = Get.find<CompetitionController>();
            competitionController.invalidateHomeCompetitionsScope();
            await competitionController.ensureRegistrationCompetitionChoicesLoaded(
              force: true,
            );
          }

          final token = StorageService.getString(AppConstants.tokenKey);
          print(
            'Token before navigation: ${token != null ? "exists" : "null"}',
          );

          // Check user type and redirect accordingly
          if (context.mounted) {
            try {
              final currentUser = userController.currentUser.value;
              if (currentUser != null) {
                final userTypeName =
                    currentUser.userTypeName ?? currentUser.type;
                final userTypeUpper = userTypeName.toUpperCase();

                // Redirect JURY users to jury scoring screen
                if (userTypeUpper == 'JURY' || userTypeUpper.contains('JURY')) {
                  context.go(AppRoutes.juryScoring);
                } else if (isBranchAdminRole(
                  currentUser.userTypeName,
                  fallbackType: currentUser.type,
                )) {
                  final gate = Get.isRegistered<OrganizationMandatoryGateService>()
                      ? Get.find<OrganizationMandatoryGateService>()
                      : Get.put(OrganizationMandatoryGateService(), permanent: true);
                  final needsOrgUpdate =
                      await gate.evaluateForCurrentUser();
                  if (!context.mounted) return;
                  if (needsOrgUpdate) {
                    context.go(AppRoutes.organizationComplete);
                  } else {
                    final firstCompetitionGate =
                        Get.isRegistered<FirstCompetitionGateService>()
                        ? Get.find<FirstCompetitionGateService>()
                        : Get.put(
                            FirstCompetitionGateService(),
                            permanent: true,
                          );
                    final needsFirstCompetition =
                        await firstCompetitionGate.evaluateForCurrentUser();
                    if (!context.mounted) return;
                    if (needsFirstCompetition) {
                      context.go(AppRoutes.createCompetition);
                    } else {
                      navigateAfterAdminLogin(context);
                    }
                  }
                } else {
                  navigateAfterAdminLogin(context);
                }
              } else {
                navigateAfterAdminLogin(context);
              }
            } catch (e) {
              print('Error checking user type: $e');
              navigateAfterAdminLogin(context);
            }
          }
        } else {
          // Set error message from user controller
          errorMessage.value = userController.errorMessage.value.isNotEmpty
              ? userController.errorMessage.value
              : 'Login failed. Please check your credentials.';
        }
      } catch (e) {
        errorMessage.value = 'An error occurred: ${e.toString()}';
      } finally {
        isLoading.value = false;
      }
    }
  }

  void navigateAfterAdminLogin(BuildContext context) {
    final permissionStore = Get.isRegistered<PermissionStore>()
        ? Get.find<PermissionStore>()
        : Get.put(PermissionStore());
    if (permissionStore.canAccessAdminDashboard()) {
      context.go(AppRoutes.adminDashboard);
    } else if (permissionStore.has('MENU_QUEUE_ADMIN')) {
      context.go(AppRoutes.queueAdmin);
    } else {
      context.go(AppRoutes.home);
    }
  }

  Future<void> clearLoginData() async {
    nameController.clear(); // Changed from emailController
    passwordController.clear();
    selectedCompetitionId.value = '';
    formKey.currentState?.reset();
  }

  Future<void> clearSignUpData() async {
    signUpNameController.clear();
    signUpEmailController.clear();
    signUpPasswordController.clear();
    signUpConfirmPasswordController.clear();
    signUpPhoneController.clear();
    signUpFormKey.currentState?.reset();
  }

  Future<void> signOut() async {
    // Clear current user state first
    currentUser.value = null;
    isLoading.value = false;
    errorMessage.value = '';

    _resetReportsSession();

    // Reset all controllers to clear app data
    // AdminController removed - no longer needed

    try {
      // Reset Participant Controller
      if (Get.isRegistered<ParticipantController>()) {
        Get.find<ParticipantController>().reset();
      }
    } catch (e) {
      // Controller might not be registered, ignore
    }

    // Call repository signOut (calls API and clears storage)
    await _authRepository.signOut();

    if (Get.isRegistered<OrganizationMandatoryGateService>()) {
      await Get.find<OrganizationMandatoryGateService>().clear();
    }
    if (Get.isRegistered<FirstCompetitionGateService>()) {
      await Get.find<FirstCompetitionGateService>().clear();
    }

    // Clear any remaining cached/local app data
    // (some screens store additional keys beyond token/user/role)
    await StorageService.clear();
    if (Get.isRegistered<PermissionStore>()) {
      Get.find<PermissionStore>().setKeys(const []);
    }
    if (Get.isRegistered<RoleThemeController>()) {
      Get.find<RoleThemeController>().resetToDefault();
    }

    // Dispose/reset other feature controllers so lists/forms don't leak
    // into the next login session.
    //
    // Important: do this AFTER the current frame. If we delete controllers
    // synchronously while widgets are still building/unmounting, Flutter can
    // throw `_dependents.isEmpty is not true` assertions (InheritedWidget/Obx).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        if (Get.isRegistered<UserManagementController>()) {
          Get.delete<UserManagementController>(force: true);
        }
      } catch (_) {}
      // Avoid force-deleting CompetitionController during route transition.
      // It owns TextEditingControllers used by create_competition_screen and
      // can trigger "used after being disposed" if the widget tree has not
      // fully unmounted yet.
      try {
        if (Get.isRegistered<CompetitionController>()) {
          final competitionController = Get.find<CompetitionController>();
          competitionController.clearForm();
          competitionController.toggleViewMode(true);
          competitionController.invalidateHomeCompetitionsScope();
          unawaited(competitionController.loadCompetitionsForHome(force: true));
        }
      } catch (_) {}
      try {
        if (Get.isRegistered<ParticipantController>()) {
          Get.delete<ParticipantController>(force: true);
        }
      } catch (_) {}
      try {
        if (Get.isRegistered<ParticipantRegistrationFormController>(
          tag: kParticipantRegistrationFormControllerTag,
        )) {
          Get.delete<ParticipantRegistrationFormController>(
            tag: kParticipantRegistrationFormControllerTag,
            force: true,
          );
        }
      } catch (_) {}
      try {
        if (Get.isRegistered<SchoolController>()) {
          Get.delete<SchoolController>(force: true);
        }
      } catch (_) {}
      try {
        _disposeReportsControllers();
      } catch (_) {}
      try {
        if (Get.isRegistered<OrganizationSetupController>()) {
          Get.delete<OrganizationSetupController>(force: true);
        }
      } catch (_) {}
      try {
        if (Get.isRegistered<SettingsController>()) {
          Get.delete<SettingsController>(force: true);
        }
      } catch (_) {}
    });
    // Delete session controllers after navigation finishes. Immediate deletion
    // disposes TextEditingControllers while admin screens are still unmounting.
    _scheduleSessionControllerCleanup();

    // Clear all login form data
    clearLoginData();
    clearSignUpData();

    // Reset all form states to defaults
    selectedRole.value = AppConstants.roleUser;
    signUpSelectedRole.value = AppConstants.roleUser;
    obscurePassword.value = true;
    signUpObscurePassword.value = true;
    signUpObscureConfirmPassword.value = true;
  }

  void _scheduleSessionControllerCleanup() {
    Future<void>.delayed(const Duration(milliseconds: 600), () {
      void safeDelete<T>() {
        try {
          if (Get.isRegistered<T>()) {
            Get.delete<T>(force: true);
          }
        } catch (_) {}
      }

      safeDelete<UserManagementController>();
      safeDelete<CompetitionsListController>();
      // Keep CompetitionController alive — public home/competitions screens need it.
      safeDelete<ParticipantController>();
      try {
        if (Get.isRegistered<ParticipantRegistrationFormController>(
          tag: kParticipantRegistrationFormControllerTag,
        )) {
          Get.delete<ParticipantRegistrationFormController>(
            tag: kParticipantRegistrationFormControllerTag,
            force: true,
          );
        }
      } catch (_) {}
      safeDelete<SchoolController>();
      _disposeReportsControllers();
      safeDelete<OrganizationSetupController>();
      safeDelete<SettingsController>();
    });
  }

  void _resetReportsSession() {
    try {
      if (Get.isRegistered<ReportsRegisteredParticipantsTabController>()) {
        Get.find<ReportsRegisteredParticipantsTabController>().resetSession();
      }
    } catch (_) {}
    try {
      if (Get.isRegistered<ReportsParticipantsTabController>()) {
        Get.find<ReportsParticipantsTabController>().resetSession();
      }
    } catch (_) {}
    try {
      if (Get.isRegistered<ReportsUsersTabController>()) {
        Get.find<ReportsUsersTabController>().resetSession();
      }
    } catch (_) {}
    try {
      if (Get.isRegistered<ReportsController>()) {
        Get.find<ReportsController>().resetSession();
      }
    } catch (_) {}
  }

  void _disposeReportsControllers() {
    void tryDelete<T>() {
      try {
        if (Get.isRegistered<T>()) {
          Get.delete<T>(force: true);
        }
      } catch (_) {}
    }

    tryDelete<ReportsRegisteredParticipantsTabController>();
    tryDelete<ReportsParticipantsTabController>();
    tryDelete<ReportsUsersTabController>();
    tryDelete<ReportsController>();
  }

  bool get isAuthenticated => currentUser.value != null;
  bool get isAdmin =>
      currentUser.value?.roleName.toUpperCase().contains('ADMIN') ?? false;
  bool get isUser =>
      currentUser.value?.roleName.toUpperCase().contains('USER') ?? false;
}
