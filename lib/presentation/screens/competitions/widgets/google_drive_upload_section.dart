import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../data/models/google_drive_models.dart';
import '../../../../data/repositories/google_drive_repository.dart';
import '../../../controllers/competition_controller.dart';
import '../../../widgets/form_label_with_hint.dart';
import '../../help/google_drive_guide/google_drive_guide_screen.dart';
import 'google_drive_connect_dialog.dart';

/// "Google Drive for video uploads" in the competition form: shows the
/// backend-confirmed connection and opens the Connect Google Drive dialog.
class GoogleDriveUploadSection extends StatelessWidget {
  const GoogleDriveUploadSection({
    super.key,
    required this.controller,
    required this.isMobile,
  });

  final CompetitionController controller;
  final bool isMobile;

  static const _green = Color(0xFF16A34A);
  static const _red = Color(0xFFB91C1C);

  Future<void> _openDialog(
    BuildContext context, {
    GoogleDriveDialogEntry entry = GoogleDriveDialogEntry.connect,
    int? reconnectConnectionId,
  }) async {
    final result = await showGoogleDriveConnectDialog(
      context,
      repository: GoogleDriveRepository(),
      competitionId: controller.googleDriveCompetitionId,
      entry: entry,
      reconnectConnectionId: reconnectConnectionId,
    );
    await controller.applyGoogleDriveFlowResult(result);
  }

  Future<void> _confirmDisconnect(BuildContext context) async {
    final creating = controller.googleDriveCompetitionId == null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disconnect Google Drive?'),
        content: Text(creating
            ? 'The selected Google Drive will not be used for this competition.'
            : 'New videos will no longer be uploaded to Google Drive for this competition. '
                'Videos already uploaded stay in Google Drive and can still be played.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _red),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Disconnect'),
          ),
        ],
      ),
    );
    if (ok == true) await controller.disconnectGoogleDrive();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Touch the drafts so the "required" label follows Video categories.
      controller.categoryConfigDrafts.length;
      final readOnly = controller.isViewMode.value;
      final status = controller.googleDriveStatus.value;
      final loading = controller.isLoadingGoogleDriveStatus.value;
      final loadError = controller.googleDriveStatusError.value;
      final pending = controller.pendingGoogleDriveConnection.value;
      final disconnecting = controller.isDisconnectingGoogleDrive.value;
      final ok = controller.googleDriveConnectionOk.value;
      final message = controller.googleDriveConnectionMessage.value.trim();
      final requiredForVideo = controller.requiresGoogleDriveFolder;
      final driveError = !readOnly && controller.hasAttemptedSubmit.value
          ? controller.validateGoogleDriveFolderFieldForSubmit()
          : null;

      if (status == null && !loading && loadError.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) => controller.loadGoogleDriveStatus());
      }

      final assignment = status?.assignment;
      final legacy = status?.scenario == GoogleDriveScenario.legacy;
      final creating = controller.googleDriveCompetitionId == null;

      Widget content;
      List<Widget> actions = [];
      if (status == null && loadError.isEmpty) {
        content = _row(
          const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
          'Checking Google Drive…',
          null,
        );
      } else if (status == null) {
        content = _row(const Icon(Icons.cloud_off_rounded, color: _red, size: 20), 'Google Drive status unavailable',
            loadError);
        actions = [
          TextButton.icon(
            onPressed: controller.loadGoogleDriveStatus,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Retry'),
          ),
        ];
      } else if (assignment != null) {
        final needsReconnect = assignment.needsReconnect;
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _chip(needsReconnect ? 'Reconnect needed' : 'Connected', needsReconnect ? _red : _green),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    assignment.accountEmail ?? 'Google account',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: isMobile ? 13 : 14),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _detail(Icons.folder_rounded, const Color(0xFFF59E0B), assignment.folderName ?? 'Competition folder',
                link: assignment.folderUrl == null ? null : ('Open Google Drive', controller.openGoogleDriveFolder)),
            if (assignment.lastVerifiedAt != null)
              _detail(Icons.verified_outlined, AppColors.textMuted,
                  'Last verified ${DateFormat('d MMM yyyy, h:mm a').format(assignment.lastVerifiedAt!.toLocal())}'),
            if (needsReconnect)
              _detail(Icons.error_outline_rounded, _red,
                  assignment.statusMessage ?? 'Google no longer accepts this connection. Reconnect to keep uploads working.'),
          ],
        );
        if (!readOnly) {
          actions = [
            _primaryButton(
              needsReconnect ? 'Reconnect' : 'Manage',
              needsReconnect ? Icons.sync_rounded : Icons.tune_rounded,
              () => _openDialog(context,
                  entry: needsReconnect ? GoogleDriveDialogEntry.reconnect : GoogleDriveDialogEntry.manage,
                  reconnectConnectionId: assignment.connectionId),
            ),
            if (!needsReconnect)
              _outlinedButton('Reconnect', Icons.sync_rounded,
                  () => _openDialog(context,
                      entry: GoogleDriveDialogEntry.reconnect, reconnectConnectionId: assignment.connectionId)),
            _disconnectButton(context, disconnecting),
          ];
        }
      } else if (legacy) {
        final needsReconnect = status.legacyNeedsReconnect;
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _chip(needsReconnect ? 'Reconnect needed' : 'Connected', needsReconnect ? _red : _green),
              const SizedBox(width: 10),
              Expanded(
                child: Text(status.legacyAccountEmail ?? 'Google account',
                    style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
              ),
            ]),
            const SizedBox(height: 10),
            _detail(Icons.folder_rounded, const Color(0xFFF59E0B), 'Competition folder',
                link: status.legacyFolderUrl == null ? null : ('Open Google Drive', controller.openGoogleDriveFolder)),
            if (needsReconnect)
              _detail(Icons.error_outline_rounded, _red,
                  'Google no longer accepts this connection, so participants cannot upload files. Reconnect to turn uploads back on.')
            else
              _detail(Icons.info_outline_rounded, AppColors.textMuted,
                  'Connected with the earlier setup. Reconnect to switch to one-click Google Drive.'),
          ],
        );
        if (!readOnly) {
          actions = [
            _primaryButton('Reconnect', Icons.sync_rounded, () => _openDialog(context)),
            _disconnectButton(context, disconnecting),
          ];
        }
      } else if (creating && pending != null) {
        final folder = status.competitionFolderName;
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              _chip('Ready', _green),
              const SizedBox(width: 10),
              Expanded(
                child: Text(pending.accountEmail,
                    style: const TextStyle(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
              ),
            ]),
            const SizedBox(height: 10),
            _detail(Icons.create_new_folder_outlined, const Color(0xFFF59E0B),
                folder == null
                    ? 'The competition folder is created in "${status.rootFolderName}" when you save.'
                    : '"$folder" is created when you save.'),
          ],
        );
        if (!readOnly) {
          actions = [
            _outlinedButton('Change', Icons.swap_horiz_rounded, () => _openDialog(context)),
            _disconnectButton(context, disconnecting, label: 'Remove'),
          ];
        }
      } else {
        content = _row(
          const Icon(Icons.add_to_drive_outlined, color: AppColors.textMuted, size: 20),
          'Google Drive is not connected',
          'Connect your Google account to store this competition\'s videos in your Google Drive.',
        );
        if (!readOnly) {
          actions = [
            FilledButton.icon(
              key: const ValueKey('connect-google-drive'),
              onPressed: () => _openDialog(context),
              icon: const Icon(Icons.add_to_drive_outlined, size: 18),
              label: const Text('Connect Google Drive'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: isMobile ? 11 : 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ];
        }
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FormLabelWithHint(
            label: requiredForVideo ? 'Google Drive for video uploads *' : 'Google Drive for video uploads',
            labelStyle: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: isMobile ? 13 : 13.5,
              height: 1.2,
              color: AppColors.textSecondary,
            ),
            bottomSpacing: 8,
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            padding: EdgeInsets.all(isMobile ? 12 : 16),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: driveError != null ? const Color(0xFFDC2626) : AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                content,
                if (actions.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: actions),
                ],
              ],
            ),
          ),
          TextButton.icon(
            key: const ValueKey('google-drive-setup-guide'),
            onPressed: () => openGoogleDriveGuide(context),
            icon: const Icon(Icons.help_outline_rounded, size: 18),
            label: const Text('Setup guide'),
          ),
          if (driveError != null) _inlineMessage(driveError, _red),
          if (driveError == null && !readOnly && ok != null && message.isNotEmpty)
            _inlineMessage(message, ok ? const Color(0xFF166534) : _red),
        ],
      );
    });
  }

  Widget _row(Widget leading, String title, String? subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 1), child: leading),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: isMobile ? 13 : 14)),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(subtitle,
                    style: TextStyle(fontSize: isMobile ? 12 : 13, height: 1.4, color: AppColors.textSecondary)),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _detail(IconData icon, Color color, String text, {(String, VoidCallback)? link}) {
    final style = TextStyle(fontSize: isMobile ? 12 : 13, height: 1.4, color: AppColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(text, style: style),
                if (link != null)
                  InkWell(
                    onTap: link.$2,
                    child: Text(link.$1,
                        style: style.copyWith(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.underline)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(color == _red ? Icons.error_rounded : Icons.check_circle_rounded, size: 14, color: color),
          const SizedBox(width: 4),
          Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _primaryButton(String label, IconData icon, VoidCallback onPressed) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: AppTheme.primaryColor,
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: isMobile ? 10 : 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _outlinedButton(String label, IconData icon, VoidCallback onPressed) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.primaryColor,
        side: BorderSide(color: AppTheme.primaryColor),
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: isMobile ? 10 : 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _disconnectButton(BuildContext context, bool busy, {String label = 'Disconnect'}) {
    return TextButton.icon(
      onPressed: busy ? null : () => _confirmDisconnect(context),
      icon: busy
          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.link_off_rounded, size: 18),
      label: Text(label),
      style: TextButton.styleFrom(foregroundColor: _red),
    );
  }

  Widget _inlineMessage(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(text, style: TextStyle(fontSize: 12.5, color: color, fontWeight: FontWeight.w600)),
    );
  }
}
