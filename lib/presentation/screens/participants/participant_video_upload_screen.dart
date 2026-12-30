import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/layout/home_layout.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/online_participant_login_url.dart';
import '../../../data/models/participant_video_model.dart';
import '../../../routes/app_routes.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/participant_video_controller.dart';
import '../../controllers/user_management_controller.dart';
import '../../widgets/app_dialog.dart';
import '../../widgets/custom_loader.dart';
import '../../widgets/footer_section.dart';
import '../../widgets/pinned_scroll_views.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/saved_video_preview_dialog.dart';
import '../home/home_landing_sections.dart';

part 'participant_video_logged_in_view.dart';

/// Daylight palette for the participant pages. Greens follow the app's theme
/// colour, darkened so text and buttons stay readable. Marigold is reserved for
/// prizes and certificates.
class _Palette {
  static const Color ground = Color(0xFFEDF2ED);
  static const Color surface = Colors.white;
  static const Color line = Color(0xFFD3DDD4);
  static const Color text = Color(0xFF1A2B20);
  static const Color muted = Color(0xFF56665B);
  static const Color marigold = Color(0xFFF2A81D);
  static const Color marigoldSoft = Color(0xFFFFF3D9);
  static const Color marigoldText = Color(0xFF6B4700);

  static Color get leaf =>
      Color.lerp(AppTheme.primaryColor, const Color(0xFF0B2414), 0.42)!;
  static Color get leafDeep =>
      Color.lerp(AppTheme.primaryColor, const Color(0xFF0B2414), 0.72)!;
  static Color get leafSoft =>
      Color.alphaBlend(AppTheme.primaryColor.withValues(alpha: 0.14), surface);
}

const TextStyle _sectionTitle = TextStyle(
  fontSize: 18,
  fontWeight: FontWeight.w600,
  height: 1.3,
  color: _Palette.text,
);

const TextStyle _supportingText = TextStyle(
  fontSize: 14,
  height: 1.5,
  color: _Palette.muted,
);

class ParticipantVideoUploadScreen extends StatefulWidget {
  final String? registrationNo;

  const ParticipantVideoUploadScreen({super.key, this.registrationNo});

  @override
  State<ParticipantVideoUploadScreen> createState() =>
      _ParticipantVideoUploadScreenState();
}

class _ParticipantVideoUploadScreenState
    extends State<ParticipantVideoUploadScreen> {
  String? _lastAppliedRegistrationNo;
  bool _registrationApplyScheduled = false;

  ParticipantVideoController get _videoController {
    if (!Get.isRegistered<ParticipantVideoController>()) {
      Get.put(ParticipantVideoController(), permanent: true);
    }
    return Get.find<ParticipantVideoController>();
  }

  @override
  void initState() {
    super.initState();
    final controller = _videoController;
    controller.restoreLoginDraft();
    _scheduleApplyResolvedRegistrationNo();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleApplyResolvedRegistrationNo();
  }

  @override
  void didUpdateWidget(covariant ParticipantVideoUploadScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _scheduleApplyResolvedRegistrationNo();
  }

  /// Applying QR/login Rx updates during build/update triggers Flutter web
  /// window assertions. Always run after the current frame.
  void _scheduleApplyResolvedRegistrationNo() {
    if (_registrationApplyScheduled) return;
    _registrationApplyScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _registrationApplyScheduled = false;
      if (!mounted) return;
      _applyResolvedRegistrationNo();
    });
  }

  void _applyResolvedRegistrationNo() {
    if (!Get.isRegistered<ParticipantVideoController>()) return;
    final controller = Get.find<ParticipantVideoController>();
    controller.restoreLoginDraft();
    final regNo = _resolveRegistrationNo();
    final normalized = regNo?.trim();
    if (controller.preferFullLoginForm.value) {
      final current = controller.registrationNoController.text.trim();
      final sameAsCurrent =
          normalized != null &&
          normalized.isNotEmpty &&
          current.isNotEmpty &&
          normalized.toUpperCase() == current.toUpperCase();
      if (normalized == null || normalized.isEmpty || sameAsCurrent) {
        controller.loginFromQr.value = false;
        return;
      }
      controller.preferFullLoginForm.value = false;
    }
    if (normalized != null && normalized.isNotEmpty) {
      final sameAsLast =
          _lastAppliedRegistrationNo?.toUpperCase() == normalized.toUpperCase();
      final alreadyQr =
          controller.loginFromQr.value &&
          controller.registrationNoController.text.trim().toUpperCase() ==
              normalized.toUpperCase();
      if (sameAsLast && alreadyQr) return;
      _lastAppliedRegistrationNo = normalized;
      controller.applyQrRegistrationNo(normalized);
    } else if (controller.loginFromQr.value) {
      // Left a QR deep-link (Home / another tab). Keep saved DOB + ID.
      _lastAppliedRegistrationNo = null;
      controller.applyQrRegistrationNo(null);
    }
  }

  String? _resolveRegistrationNo() {
    if (widget.registrationNo != null &&
        widget.registrationNo!.trim().isNotEmpty) {
      return widget.registrationNo!.trim();
    }
    try {
      return registrationNoFromGoRouterState(GoRouterState.of(context));
    } catch (_) {
      return registrationNoFromBrowserUri(Uri.base);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _videoController;
    final userController = Get.put(UserManagementController());
    final authController = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>()
        : Get.put(AuthController());

    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < HomeLayout.mobile;
    final padH = HomeLayout.sectionHorizontalPadding(width);

    return Scaffold(
      backgroundColor: _Palette.ground,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(72),
        child: Obx(() {
          return HomeLandingNavBar(
            isAuthenticated: userController.isAuthenticated,
            onLogin: () => context.go(AppRoutes.login),
            onLogout: userController.isAuthenticated
                ? () async {
                    await authController.signOut();
                    if (context.mounted) {
                      context.go(AppRoutes.login);
                    }
                  }
                : null,
          );
        }),
      ),
      body: Obx(() {
        if (controller.isRestoringSession.value &&
            controller.session.value == null) {
          return const Center(child: CustomLoader(message: 'Loading...'));
        }
        return PinnedVerticalScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(color: _Palette.ground),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        isMobile ? 16 : padH,
                        isMobile ? 24 : 40,
                        isMobile ? 16 : padH,
                        isMobile ? 32 : 56,
                      ),
                      child: Theme(
                        data: _participantTheme(context),
                        child: _ParticipantLayout(
                          controller: controller,
                          isMobile: isMobile,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const FooterSection(),
            ],
          ),
        );
      }),
    );
  }
}

class _LoginPanel extends StatelessWidget {
  final ParticipantVideoController controller;

  const _LoginPanel({required this.controller});

  @override
  Widget build(BuildContext context) {
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Obx(() {
            final fromQr = controller.loginFromQr.value;
            final preview = controller.loginPreview.value;
            final loadingPreview = controller.isLoadingLoginPreview.value;
            final previewError = controller.loginPreviewError.value;
            final name = (preview?.participantName ?? '').trim();
            final participantNo =
                (preview?.registrationNo ??
                        controller.registrationNoController.text)
                    .trim();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stackVertically = constraints.maxWidth < 420;
                    final title = Text(
                      'Online Participant login',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: _Palette.leaf,
                            letterSpacing: 0.2,
                          ),
                    );
                    final identity = fromQr
                        ? Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: stackVertically
                                ? WrapAlignment.start
                                : WrapAlignment.end,
                            children: [
                              if (loadingPreview)
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: _Palette.leaf,
                                  ),
                                )
                              else ...[
                                if (name.isNotEmpty)
                                  _InfoChip(
                                    icon: Icons.person_outline,
                                    label: name,
                                  ),
                                if (participantNo.isNotEmpty)
                                  _InfoChip(
                                    icon: Icons.badge_outlined,
                                    label: participantNo,
                                  ),
                              ],
                            ],
                          )
                        : const SizedBox.shrink();

                    if (stackVertically) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          title,
                          if (fromQr) ...[
                            const SizedBox(height: 10),
                            identity,
                          ],
                        ],
                      );
                    }

                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: title),
                        if (fromQr) ...[
                          const SizedBox(width: 12),
                          Flexible(child: identity),
                        ],
                      ],
                    );
                  },
                ),
                if (fromQr && previewError.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    previewError,
                    style: const TextStyle(
                      color: Color(0xFFB3261E),
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  fromQr
                      ? 'Confirm your date of birth to continue. '
                            'Only participants registered in an Online category can continue.'
                      : 'Sign in with your Participant number and date of birth. '
                            'Only participants registered in an Online category can continue.',
                  style: const TextStyle(
                    color: _Palette.muted,
                    height: 1.4,
                  ),
                ),
              ],
            );
          }),
          const SizedBox(height: 24),
          Obx(() {
            if (controller.loginFromQr.value) {
              return const SizedBox.shrink();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _FormLabel(label: 'Participant number'),
                TextFormField(
                  controller: controller.registrationNoController,
                  style: const TextStyle(color: _Palette.text),
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration('e.g. CGA001'),
                  onChanged: (_) {
                    controller.loginPreview.value = null;
                    controller.loginPreviewError.value = '';
                    controller.toppers.value = null;
                    controller.toppersError.value = '';
                  },
                  onFieldSubmitted: (value) {
                    controller.loadLoginPreview(value);
                  },
                ),
                const SizedBox(height: 16),
              ],
            );
          }),
          const _FormLabel(label: 'Date of birth'),
          Obx(() {
            final dob = controller.dateOfBirth.value;
            return InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: dob ?? DateTime.now(),
                  firstDate: DateTime(1950),
                  lastDate: DateTime.now(),
                );
                if (picked != null) {
                  await controller.setDateOfBirth(picked);
                }
              },
              child: InputDecorator(
                decoration: _inputDecoration('Select date of birth'),
                child: Text(
                  dob == null
                      ? 'Select date of birth'
                      : DateFormat('dd MMM yyyy').format(dob),
                  style: TextStyle(
                    color: dob == null
                        ? _Palette.muted
                        : _Palette.text,
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 24),
          Obx(
            () => PrimaryButton(
              text: 'Continue',
              isLoading: controller.isLoading.value,
              onPressedAsync: controller.isLoading.value
                  ? null
                  : () async {
                      if (!controller.loginFromQr.value) {
                        await controller.loadLoginPreview(
                          controller.registrationNoController.text,
                        );
                      }
                      await controller.login();
                    },
            ),
          ),
        ],
      ),
    );
  }
}

class _CountOrVideoChoice extends StatelessWidget {
  final ParticipantVideoController controller;

  const _CountOrVideoChoice({required this.controller});

  @override
  Widget build(BuildContext context) {
    final date = controller.selectedDate.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          date == null
              ? 'Choose Count or Video'
              : 'Choose for the start date (${DateFormat('dd MMM yyyy').format(date)})',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: _Palette.text,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'This choice will be used for all later dates.',
          style: TextStyle(color: _Palette.muted, height: 1.4),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _ChoiceButton(
                icon: Icons.numbers,
                label: 'Count',
                onTap: controller.chooseCount,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ChoiceButton(
                icon: Icons.videocam_outlined,
                label: 'Video',
                onTap: controller.chooseVideo,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ChoiceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ChoiceButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _Palette.leaf.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _Palette.leaf.withValues(alpha: 0.4),
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 12),
          child: Column(
            children: [
              Icon(icon, color: _Palette.leaf, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _Palette.leaf,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CountForm extends StatelessWidget {
  final ParticipantVideoController controller;
  final DateTime selectedDate;

  const _CountForm({required this.controller, required this.selectedDate});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Count for ${DateFormat('dd MMM yyyy').format(selectedDate)}',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: _Palette.text,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Enter the count for this date.',
          style: TextStyle(color: _Palette.muted, height: 1.4),
        ),
        const SizedBox(height: 16),
        const _FormLabel(label: 'Count'),
        TextFormField(
          controller: controller.countController,
          style: const TextStyle(color: _Palette.text),
          keyboardType: TextInputType.number,
          decoration: _inputDecoration('e.g. 12'),
        ),
        const SizedBox(height: 14),
        Obx(
          () => PrimaryButton(
            text: controller.selectedEntry?.isCount == true
                ? 'Update count'
                : 'Save count',
            icon: Icons.save_outlined,
            isLoading: controller.isSavingCount.value,
            onPressed: controller.isSavingCount.value
                ? null
                : () async {
                    final saved = await controller.saveCount();
                    if (saved && context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
          ),
        ),
      ],
    );
  }
}

Future<void> _openDateLogDialog(
  BuildContext context, {
  required ParticipantVideoController controller,
  required DateTime date,
  required bool isMobile,
}) async {
  controller.selectDate(date);
  // File upload needs Drive; default participants to URL paste when Drive is down.
  if (controller.activeMode == ParticipantVideoController.modeVideo &&
      !controller.canUploadFile) {
    controller.preferUrlWhenFileUploadBlocked();
  }
  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (context) =>
        _DateLogDialog(controller: controller, isMobile: isMobile),
  );
  controller.clearSelectedDate();
}

class _DateLogDialog extends StatelessWidget {
  final ParticipantVideoController controller;
  final bool isMobile;

  const _DateLogDialog({required this.controller, required this.isMobile});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: _Palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: _Palette.leaf.withValues(alpha: 0.4),
        ),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480, maxHeight: 640),
        child: Obx(() {
          final selectedDate = controller.selectedDate.value;
          final selectedEntry = controller.selectedEntry;
          final mode = controller.activeMode;
          final hasUrl = selectedEntry?.hasUrl == true;
          final showFile = controller.useFileUpload.value;
          final error = controller.errorMessage.value;
          final success = controller.successMessage.value;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 4, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        selectedDate == null
                            ? 'Daily log'
                            : DateFormat('dd MMM yyyy').format(selectedDate),
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 18,
                          color: _Palette.text,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.of(context).pop(),
                      color: _Palette.muted,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (success.isNotEmpty) ...[
                        _Banner(
                          color: const Color(0xFFE4F2E6),
                          border: _Palette.leaf.withValues(alpha: 0.55),
                          icon: Icons.check_circle_outline,
                          iconColor: _Palette.leaf,
                          text: success,
                          textColor: _Palette.text,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (error.isNotEmpty) ...[
                        _Banner(
                          color: const Color(0xFFFDEDEB),
                          border: const Color(0xFFF0B8B2),
                          icon: Icons.error_outline,
                          iconColor: const Color(0xFFB3261E),
                          text: error,
                          textColor: const Color(0xFF7A1B15),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (controller.canChangeMode && mode != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: controller.resetChosenMode,
                            style: TextButton.styleFrom(
                              foregroundColor: _Palette.leaf,
                            ),
                            child: const Text('Change Count / Video'),
                          ),
                        ),
                      if (controller.showSavedEntryBanner &&
                          selectedEntry != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _Banner(
                            color: const Color(0xFFF4F7F4),
                            border: _Palette.leaf.withValues(alpha: 0.45),
                            icon: selectedEntry.isCount
                                ? Icons.numbers
                                : Icons.videocam_outlined,
                            iconColor: _Palette.leaf,
                            text: selectedEntry.isCount
                                ? 'Saved count: ${selectedEntry.countValue ?? 0}'
                                : hasUrl
                                ? 'Saved URL: ${selectedEntry.videoUrl ?? ''}'
                                : 'Uploaded file: ${selectedEntry.originalFileName ?? 'video'}'
                                      '${selectedEntry.resolution != null ? ' (${selectedEntry.resolution})' : ''}',
                            textColor: _Palette.text,
                          ),
                        ),
                      if (controller.showSavedEntryBanner &&
                          selectedEntry != null &&
                          !selectedEntry.isCount &&
                          !hasUrl &&
                          selectedEntry.hasFile)
                        _SavedVideoActions(
                          controller: controller,
                          entry: selectedEntry,
                        ),
                      if (mode == null && controller.isStartDateSelected)
                        _CountOrVideoChoice(controller: controller)
                      else if (mode == null)
                        Text(
                          'Choose Count or Video on ${DateFormat('dd MMM yyyy').format(controller.startedOn!)} first.',
                          style: const TextStyle(
                            color: _Palette.muted,
                            height: 1.4,
                          ),
                        )
                      else if (mode == ParticipantVideoController.modeCount &&
                          selectedDate != null)
                        _CountForm(
                          controller: controller,
                          selectedDate: selectedDate,
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              selectedDate == null
                                  ? 'Video'
                                  : 'Video for ${DateFormat('dd MMM yyyy').format(selectedDate)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                                color: _Palette.text,
                              ),
                            ),
                            const SizedBox(height: 12),
                            _VideoUploadRuleBanner(controller: controller),
                            if (!controller.videoUploadLimitReached) ...[
                              const SizedBox(height: 16),
                              _ModeToggle(
                                useFileUpload: showFile,
                                isMobile: isMobile,
                                onSelectUrl: controller.showUrlOption,
                                onSelectFile: controller.showFileOption,
                              ),
                              const SizedBox(height: 20),
                              if (showFile)
                                _FileForm(controller: controller)
                              else
                                _UrlForm(
                                  controller: controller,
                                  hasSavedUrl: hasUrl,
                                ),
                            ],
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

/// Daily / Single video rule for the participant; turns into a warning once the
/// Single-video upload limit is used up.
class _VideoUploadRuleBanner extends StatelessWidget {
  final ParticipantVideoController controller;

  const _VideoUploadRuleBanner({required this.controller});

  @override
  Widget build(BuildContext context) {
    final message = controller.videoUploadRuleMessage;
    if (message.isEmpty) return const SizedBox.shrink();
    if (controller.videoUploadLimitReached) {
      return _Banner(
        color: const Color(0xFFFFF3D9),
        border: const Color(0xFFB87800),
        icon: Icons.block_outlined,
        iconColor: const Color(0xFFB87800),
        text: message,
        textColor: const Color(0xFF6B4700),
      );
    }
    return _Banner(
      color: const Color(0xFFF4F7F4),
      border: _Palette.leaf.withValues(alpha: 0.45),
      icon: controller.isSingleVideo
          ? Icons.video_file_outlined
          : Icons.calendar_month_outlined,
      iconColor: _Palette.leaf,
      text: message,
      textColor: _Palette.text,
    );
  }
}

class _ModeToggle extends StatelessWidget {
  final bool useFileUpload;
  final bool isMobile;
  final VoidCallback onSelectUrl;
  final VoidCallback onSelectFile;

  const _ModeToggle({
    required this.useFileUpload,
    required this.isMobile,
    required this.onSelectUrl,
    required this.onSelectFile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF4F7F4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _Palette.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeButton(
              selected: !useFileUpload,
              icon: Icons.link,
              label: isMobile ? 'Video URL' : 'Paste video URL',
              onTap: onSelectUrl,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _ModeButton(
              selected: useFileUpload,
              icon: Icons.upload_file_rounded,
              label: isMobile ? 'Upload file' : 'Upload MP4 file',
              onTap: onSelectFile,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ModeButton({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _Palette.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? _Palette.leaf : _Palette.muted,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? _Palette.leaf
                        : _Palette.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UrlForm extends StatelessWidget {
  final ParticipantVideoController controller;
  final bool hasSavedUrl;

  /// Inline use (no dialog to close). When null, saves and pops the dialog.
  final Future<bool> Function()? onSubmit;

  const _UrlForm({
    required this.controller,
    required this.hasSavedUrl,
    this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Paste a video link',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
            color: _Palette.text,
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'YouTube, Google Drive, Vimeo, or any public video URL.',
          style: TextStyle(color: _Palette.muted, height: 1.4),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: controller.videoUrlController,
          style: const TextStyle(color: _Palette.text),
          decoration: _inputDecoration('https://...'),
        ),
        const SizedBox(height: 14),
        Obx(
          () => PrimaryButton(
            text: hasSavedUrl ? 'Update URL' : 'Save URL',
            icon: Icons.link,
            isLoading:
                controller.isSavingUrl.value || controller.isStarting.value,
            onPressed:
                controller.isSavingUrl.value || controller.isStarting.value
                ? null
                : () async {
                    if (onSubmit != null) {
                      await onSubmit!();
                      return;
                    }
                    final saved = await controller.saveUrl();
                    if (saved && context.mounted) {
                      Navigator.of(context).pop();
                    }
                  },
          ),
        ),
      ],
    );
  }
}

class _FileForm extends StatelessWidget {
  final ParticipantVideoController controller;

  /// Inline use (no dialog to close). When null, uploads and pops the dialog.
  final Future<bool> Function()? onSubmit;

  const _FileForm({required this.controller, this.onSubmit});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final blockedReason = controller.uploadBlockedReason;
      final canUpload = blockedReason.isEmpty;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Upload an MP4 file',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 16,
              color: _Palette.text,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '720p or 1080p MP4 only. Maximum 500 MB.',
            style: TextStyle(color: _Palette.muted, height: 1.4),
          ),
          if (!canUpload) ...[
            const SizedBox(height: 16),
            _Banner(
              color: const Color(0xFFFFF3D9),
              border: const Color(0xFFB87800),
              icon: Icons.info_outline,
              iconColor: const Color(0xFFB87800),
              text: blockedReason,
              textColor: const Color(0xFF6B4700),
            ),
          ],
          const SizedBox(height: 16),
          Opacity(
            opacity: controller.isUploading.value ? 0.7 : 1,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: controller.isUploading.value
                    ? null
                    : () async {
                        if (!canUpload) {
                          controller.preferUrlWhenFileUploadBlocked();
                          return;
                        }
                        await controller.pickVideo();
                      },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    vertical: 36,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: _Palette.leaf.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _Palette.leaf.withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        canUpload
                            ? Icons.cloud_upload_outlined
                            : Icons.link_rounded,
                        size: 48,
                        color: _Palette.leaf,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        controller.isUploading.value
                            ? 'Uploading video...'
                            : !canUpload
                            ? 'Tap to paste a video URL instead'
                            : controller.pickedFileBytes.value != null
                            ? 'Tap to choose a different MP4'
                            : 'Tap to choose MP4 file',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: _Palette.leaf,
                        ),
                      ),
                      if (controller.pickedFileName.value.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          controller.pickedFileName.value,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: _Palette.muted),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (!canUpload) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: controller.preferUrlWhenFileUploadBlocked,
              icon: const Icon(Icons.link),
              label: const Text('Use Paste video URL'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _Palette.leaf,
                side: BorderSide(
                  color: _Palette.leaf.withValues(alpha: 0.55),
                ),
              ),
            ),
          ],
          if (controller.pickedFileBytes.value != null) ...[
            const SizedBox(height: 14),
            PrimaryButton(
              text: controller.isSavingToDrive.value
                  ? 'Saving to Drive...'
                  : controller.isUploading.value
                  ? 'Uploading...'
                  : 'Upload Video',
              icon: Icons.cloud_upload_rounded,
              isLoading:
                  controller.isUploading.value || controller.isStarting.value,
              onPressed:
                  controller.isUploading.value || controller.isStarting.value
                  ? null
                  : () async {
                      if (onSubmit != null) {
                        await onSubmit!();
                        return;
                      }
                      final saved = await controller.uploadSelectedVideo();
                      if (saved && context.mounted) {
                        Navigator.of(context).pop();
                      }
                    },
            ),
          ],
          if (controller.isUploading.value) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                if (controller.isSavingToDrive.value) ...[
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: _Palette.leaf,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    controller.isSavingToDrive.value
                        ? 'Saving to Google Drive...'
                        : 'Uploading video...',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (!controller.isSavingToDrive.value)
                  Text(
                    '${(controller.uploadProgress.value * 100).round()}%',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: _Palette.leaf,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                // Indeterminate (animated) while waiting for Drive confirmation.
                value: controller.isSavingToDrive.value
                    ? null
                    : controller.uploadProgress.value,
                minHeight: 10,
                backgroundColor: const Color(0xFFE3EAE4),
                color: _Palette.leaf,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              controller.isSavingToDrive.value
                  ? 'Upload complete. Checking video quality and saving to Google Drive. '
                    'This can take up to a minute for large files — please keep this page open.'
                  : 'Do not close this page while the video is uploading.',
              style: const TextStyle(
                color: _Palette.muted,
                fontSize: 12,
                height: 1.35,
              ),
            ),
          ],
        ],
      );
    });
  }
}

/// Preview / Download buttons for a video already saved to Google Drive.
class _SavedVideoActions extends StatelessWidget {
  final ParticipantVideoController controller;
  final ParticipantVideoModel entry;

  const _SavedVideoActions({required this.controller, required this.entry});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final loading = controller.isLoadingSavedVideo.value;
      final action = controller.savedVideoAction.value;
      final busy = loading || controller.isUploading.value;

      Widget button({
        required String label,
        required IconData icon,
        required bool active,
        required VoidCallback onPressed,
      }) {
        return OutlinedButton.icon(
          onPressed: busy ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: _Palette.leaf,
            disabledForegroundColor: _Palette.leaf.withValues(
              alpha: 0.5,
            ),
            padding: const EdgeInsets.symmetric(vertical: 12),
            side: BorderSide(
              color: _Palette.leaf.withValues(alpha: 0.55),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon: active
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _Palette.leaf,
                  ),
                )
              : Icon(icon, size: 20),
          label: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          children: [
            Expanded(
              child: button(
                label: 'Preview',
                icon: Icons.play_circle_outline,
                active: loading && action == 'preview',
                onPressed: () => _previewSavedVideo(context, controller, entry),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: button(
                label: 'Download',
                icon: Icons.download_rounded,
                active: loading && action == 'download',
                onPressed: () => controller.downloadSavedVideo(entry),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _Banner extends StatelessWidget {
  final Color color;
  final Color border;
  final IconData icon;
  final Color iconColor;
  final String text;
  final Color textColor;

  const _Banner({
    required this.color,
    required this.border,
    required this.icon,
    required this.iconColor,
    required this.text,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: textColor, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

/// White surface. [padding] is tighter on phones.
class _Panel extends StatelessWidget {
  final Widget child;

  const _Panel({required this.child});

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < HomeLayout.mobile;
    return Container(
      padding: EdgeInsets.all(compact ? 16 : 24),
      decoration: BoxDecoration(
        color: _Palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _Palette.line),
      ),
      child: child,
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFE3EAE4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _Palette.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: _Palette.leaf),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: _Palette.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _FormLabel extends StatelessWidget {
  final String label;

  const _FormLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        label,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          color: _Palette.muted,
        ),
      ),
    );
  }
}

InputDecoration _inputDecoration(String hint) {
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: _Palette.muted),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: _Palette.line),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: _Palette.leaf, width: 1.5),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    filled: true,
    fillColor: const Color(0xFFF4F7F4),
  );
}
