import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/participant_receipt_image_download.dart';
import '../../data/models/participant_model.dart';
import '../controllers/participant_controller.dart';
import 'online_participant_login_qr_panel.dart';
import 'participant_payment_receipt_view.dart';

/// Post-registration confirmation styled as a payment success screen.
class RegistrationSuccessPanel extends StatefulWidget {
  static const Color _receiptBlue = Color(0xFF3B59F6);

  final ParticipantController participantController;
  final ParticipantModel? participant;
  final VoidCallback? onRegisterAnother;
  final String? registerAnotherLabel;

  const RegistrationSuccessPanel({
    super.key,
    required this.participantController,
    this.participant,
    this.onRegisterAnother,
    this.registerAnotherLabel,
  });

  @override
  State<RegistrationSuccessPanel> createState() =>
      _RegistrationSuccessPanelState();
}

class _RegistrationSuccessPanelState extends State<RegistrationSuccessPanel> {
  final GlobalKey _receiptCaptureKey = GlobalKey();
  bool _autoDownloadStarted = false;

  /// Prefer the controller copy: it is refreshed after a late payment.
  ParticipantModel? get participant =>
      widget.participantController.lastRegisteredParticipant.value ??
      widget.participant;

  @override
  void initState() {
    super.initState();
    _scheduleReceiptAutoDownload();
  }

  @override
  void didUpdateWidget(RegistrationSuccessPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final previousId = oldWidget.participant?.id?.trim();
    final nextId = widget.participant?.id?.trim();
    if (nextId != null && nextId.isNotEmpty && nextId != previousId) {
      _autoDownloadStarted = false;
      _scheduleReceiptAutoDownload();
    }
  }

  void _scheduleReceiptAutoDownload() {
    final current = participant;
    final registrationId = current?.id?.trim();
    if (registrationId == null ||
        registrationId.isEmpty ||
        _autoDownloadStarted ||
        _isPaymentPending(current)) {
      return;
    }
    _autoDownloadStarted = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      downloadParticipantReceiptImage(
        context,
        _receiptCaptureKey,
        registrationId: registrationId,
        registrationNo: current?.registrationNo,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() => _buildPanel(context));
  }

  bool _isPaymentPending(ParticipantModel? p) {
    final controller = widget.participantController;
    if (controller.pendingPaymentRegistrationId.value != null) return true;
    if (p == null) return false;
    final status = (p.paymentStatus ?? '').trim().toUpperCase();
    final mode = (p.paymentMode ?? '').trim().toUpperCase();
    return status == 'PENDING' && mode == 'ONLINE';
  }

  Widget _buildPendingPaymentCard(BuildContext context) {
    final controller = widget.participantController;
    final busy = controller.isRetryingRegistrationPayment.value ||
        controller.registrationPaymentController.isPaymentInProgress.value;
    final notice = controller.registrationPaymentNotice.value.isNotEmpty
        ? controller.registrationPaymentNotice.value
        : 'Registration saved. Payment is pending — complete the payment to '
            'confirm your registration.';
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.hourglass_top, color: Colors.orange.shade800),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  notice,
                  style: TextStyle(
                    color: Colors.orange.shade900,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () => controller.checkPendingRegistrationPayment(),
                icon: const Icon(Icons.refresh),
                label: const Text('Check payment status'),
              ),
              ElevatedButton.icon(
                onPressed: busy
                    ? null
                    : () => controller.retryPendingRegistrationPayment(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                ),
                icon: busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.payment),
                label: const Text('Pay now'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPanel(BuildContext context) {
    final hasParticipant = participant != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RepaintBoundary(
          key: _receiptCaptureKey,
          child: ParticipantPaymentReceiptView(
            participant: participant,
          ),
        ),
        if (_isPaymentPending(participant)) _buildPendingPaymentCard(context),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasParticipant && participant!.isOnlineCategory) ...[
                    OnlineParticipantLoginQrPanel(participant: participant!),
                    const SizedBox(height: 16),
                  ],
                  _actionButton(
                    label: 'Download Receipt',
                    backgroundColor: RegistrationSuccessPanel._receiptBlue,
                    onPressed: hasParticipant
                        ? () => downloadParticipantReceiptImage(
                            context,
                            _receiptCaptureKey,
                            registrationId: participant!.id,
                            registrationNo: participant!.registrationNo,
                          )
                        : null,
                  ),
                  if (widget.onRegisterAnother != null) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: widget.onRegisterAnother,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryColor,
                        side: BorderSide(color: AppTheme.primaryColor),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      icon: const Icon(Icons.person_add_outlined),
                      label: Text(
                        widget.registerAnotherLabel ?? 'Register Another',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionButton({
    required String label,
    required Color backgroundColor,
    required VoidCallback? onPressed,
  }) {
    return Material(
      color: onPressed == null
          ? backgroundColor.withValues(alpha: 0.45)
          : backgroundColor,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          alignment: Alignment.center,
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }
}
