import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../controllers/reports_pending_payments_tab_controller.dart';

/// Reports → "Pending payments": registrations and competitions that were
/// saved but whose payment did not complete (network drop, refresh, closed
/// tab). Admin can re-check the gateway or enable manually with proof.
class ReportsPendingPaymentsTab extends StatelessWidget {
  const ReportsPendingPaymentsTab({
    super.key,
    this.filterBySelectedOrganization = false,
  });

  /// Application Admin: filter by the Organization dropdown as well as the
  /// Competition dropdown of the Reports scope selector.
  final bool filterBySelectedOrganization;

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(
      ReportsPendingPaymentsTabController(),
      permanent: false,
    );
    controller.filterBySelectedOrganization = filterBySelectedOrganization;
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Obx(() {
      final loading = controller.isLoading.value;
      final error = controller.error.value;
      final regs = controller.registrations.toList();
      final comps = controller.competitions.toList();
      controller.busyKeys.length; // rebuild row buttons on busy changes

      return RefreshIndicator(
        onRefresh: controller.load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(isMobile ? 12 : 16),
          children: [
            _intro(context, controller, loading),
            const SizedBox(height: 12),
            if (loading && regs.isEmpty && comps.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (error.isNotEmpty)
              _message(error, Icons.error_outline, Colors.red.shade700)
            else ...[
              _sectionTitle('Competitions awaiting fee', comps.length),
              if (comps.isEmpty)
                _message(
                  'No competitions waiting for payment.',
                  Icons.check_circle_outline,
                  Colors.green.shade700,
                )
              else
                ...comps.map(
                  (row) => _competitionCard(context, controller, row),
                ),
              const SizedBox(height: 16),
              _sectionTitle('Participants awaiting payment', regs.length),
              if (regs.isEmpty)
                _message(
                  'No participants waiting for payment.',
                  Icons.check_circle_outline,
                  Colors.green.shade700,
                )
              else
                ...regs.map(
                  (row) => _registrationCard(context, controller, row),
                ),
            ],
          ],
        ),
      );
    });
  }

  Widget _intro(
    BuildContext context,
    ReportsPendingPaymentsTabController controller,
    bool loading,
  ) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: AppTheme.primaryColor),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'These were saved but the payment was not confirmed. Use '
                '"Check gateway" first: if the money reached Razorpay it is '
                'applied automatically. If the participant or organizer shows '
                'other payment proof, use "Enable" and enter the reference.',
              ),
            ),
            IconButton(
              tooltip: 'Refresh',
              onPressed: loading ? null : controller.load,
              icon: Icon(Icons.refresh, color: AppTheme.primaryColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, int count) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        '$title ($count)',
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryColor,
        ),
      ),
    );
  }

  Widget _message(String text, IconData icon, Color color) {
    return Card(
      elevation: 0,
      color: color.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: color),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: TextStyle(color: color))),
          ],
        ),
      ),
    );
  }

  Widget _registrationCard(
    BuildContext context,
    ReportsPendingPaymentsTabController controller,
    Map<String, dynamic> row,
  ) {
    final id = _int(row['registrationId']);
    if (id == null) return const SizedBox.shrink();
    final busy = controller.busyKeys.contains(
      ReportsPendingPaymentsTabController.rowKey(competition: false, id: id),
    );
    final started = row['paymentStarted'] == true;
    final orderCount = _int(row['orderParticipantCount']) ?? 1;
    final details = <String>[
      if (_text(row['registrationNo']).isNotEmpty)
        'Reg no: ${_text(row['registrationNo'])}',
      if (_text(row['participantPhone']).isNotEmpty)
        'Phone: ${_text(row['participantPhone'])}',
      if (_text(row['competitionName']).isNotEmpty)
        _text(row['competitionName']),
      if (_text(row['categoryName']).isNotEmpty) _text(row['categoryName']),
      'Fee: ${_money(row['amount'])}',
      if (_text(row['paymentMode']).isNotEmpty) 'Mode: ${_text(row['paymentMode'])}',
      if (_text(row['createdDate']).isNotEmpty) 'Saved: ${_date(row['createdDate'])}',
    ];
    return _rowCard(
      title: _text(row['participantName']).isEmpty
          ? 'Registration #$id'
          : _text(row['participantName']),
      details: details,
      status: started
          ? 'Online payment started, not confirmed'
              '${_text(row['orderId']).isNotEmpty ? ' · Order ${_text(row['orderId'])}' : ''}'
              '${orderCount > 1 ? ' · covers $orderCount participants' : ''}'
          : 'Payment not started',
      busy: busy,
      canCheck: started,
      canEnable: true,
      onCheck: () => controller.checkGateway(competition: false, id: id),
      onEnable: () => _showEnableDialog(
        context,
        controller,
        competition: false,
        id: id,
        title: _text(row['participantName']),
        amount: _money(row['amount']),
        groupNote: orderCount > 1
            ? 'This payment covers $orderCount participants; all of them will '
                'be enabled together.'
            : null,
      ),
    );
  }

  Widget _competitionCard(
    BuildContext context,
    ReportsPendingPaymentsTabController controller,
    Map<String, dynamic> row,
  ) {
    final id = _int(row['competitionId']);
    if (id == null) return const SizedBox.shrink();
    final busy = controller.busyKeys.contains(
      ReportsPendingPaymentsTabController.rowKey(competition: true, id: id),
    );
    final started = row['paymentStarted'] == true;
    final details = <String>[
      if (_text(row['organizationName']).isNotEmpty)
        _text(row['organizationName']),
      'Fee due: ${_money(row['amount'])}',
      if (_text(row['createdDate']).isNotEmpty) 'Saved: ${_date(row['createdDate'])}',
      'Registration closed until paid',
    ];
    return _rowCard(
      title: _text(row['competitionName']).isEmpty
          ? 'Competition #$id'
          : _text(row['competitionName']),
      details: details,
      status: started
          ? 'Online payment started, not confirmed'
              '${_text(row['orderId']).isNotEmpty ? ' · Order ${_text(row['orderId'])}' : ''}'
          : 'Payment not started',
      busy: busy,
      canCheck: started,
      canEnable: row['canEnable'] == true,
      enableHint: row['canEnable'] == true
          ? null
          : 'Only Application Admin can enable a competition',
      onCheck: () => controller.checkGateway(competition: true, id: id),
      onEnable: () => _showEnableDialog(
        context,
        controller,
        competition: true,
        id: id,
        title: _text(row['competitionName']),
        amount: _money(row['amount']),
      ),
    );
  }

  Widget _rowCard({
    required String title,
    required List<String> details,
    required String status,
    required bool busy,
    required bool canCheck,
    required bool canEnable,
    String? enableHint,
    required VoidCallback onCheck,
    required VoidCallback onEnable,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
            ),
            const SizedBox(height: 4),
            Text(
              details.join('  ·  '),
              style: TextStyle(color: Colors.grey[700], fontSize: 12),
            ),
            const SizedBox(height: 6),
            Text(
              status,
              style: TextStyle(
                color: Colors.orange.shade800,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.end,
              children: [
                if (canCheck)
                  OutlinedButton.icon(
                    onPressed: busy ? null : onCheck,
                    icon: const Icon(Icons.travel_explore, size: 18),
                    label: const Text('Check gateway'),
                  ),
                Tooltip(
                  message: enableHint ?? '',
                  child: ElevatedButton.icon(
                    onPressed: busy || !canEnable ? null : onEnable,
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
                        : const Icon(Icons.verified_outlined, size: 18),
                    label: const Text('Enable'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEnableDialog(
    BuildContext context,
    ReportsPendingPaymentsTabController controller, {
    required bool competition,
    required int id,
    required String title,
    required String amount,
    String? groupNote,
  }) async {
    final referenceController = TextEditingController();
    final noteController = TextEditingController();
    Uint8List? proofBytes;
    String? proofName;
    String? validation;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            Future<void> pickProof() async {
              final result = await FilePicker.pickFiles(
                type: FileType.custom,
                allowedExtensions: const ['jpg', 'jpeg', 'png', 'pdf'],
                allowMultiple: false,
                withData: true,
              );
              if (result == null || result.files.isEmpty) return;
              final file = result.files.first;
              if (file.bytes == null) return;
              setState(() {
                proofBytes = file.bytes;
                proofName = file.name;
                validation = null;
              });
            }

            return AlertDialog(
              title: Text(
                competition ? 'Enable competition' : 'Enable participant',
              ),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$title · $amount',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        competition
                            ? 'Registration opens for this competition once enabled.'
                            : 'The participant is marked as paid once enabled.',
                        style: TextStyle(color: Colors.grey[700], fontSize: 12),
                      ),
                      if (groupNote != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          groupNote,
                          style: TextStyle(
                            color: Colors.orange.shade800,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      TextField(
                        controller: referenceController,
                        decoration: const InputDecoration(
                          labelText: 'Payment reference',
                          hintText: 'UTR / transaction id / Razorpay payment id',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: noteController,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Note (optional)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: pickProof,
                        icon: const Icon(Icons.attach_file),
                        label: Text(
                          proofName == null
                              ? 'Attach payment proof (JPG, PNG, PDF)'
                              : proofName!,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (validation != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          validation!,
                          style: TextStyle(color: Colors.red.shade700),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    if (referenceController.text.trim().isEmpty &&
                        proofBytes == null) {
                      setState(() {
                        validation =
                            'Enter the payment reference or attach the proof.';
                      });
                      return;
                    }
                    final ok = await controller.enableManually(
                      competition: competition,
                      id: id,
                      reference: referenceController.text,
                      note: noteController.text,
                      proofBytes: proofBytes,
                      proofFileName: proofName,
                    );
                    if (ok && dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: const Text('Enable'),
                ),
              ],
            );
          },
        );
      },
    );
    referenceController.dispose();
    noteController.dispose();
  }

  static int? _int(dynamic v) => v is int ? v : int.tryParse('${v ?? ''}');

  static String _text(dynamic v) => v == null ? '' : v.toString().trim();

  static String _money(dynamic v) {
    final n = v is num ? v.toDouble() : double.tryParse('${v ?? ''}');
    if (n == null) return '-';
    return NumberFormat.currency(locale: 'en_IN', symbol: '₹').format(n);
  }

  static String _date(dynamic v) {
    if (v is List && v.length >= 3) {
      // Jackson LocalDateTime array: [y, m, d, h, min, ...]
      final parts = v.map((e) => int.tryParse('$e') ?? 0).toList();
      final dt = DateTime(
        parts[0],
        parts[1],
        parts[2],
        parts.length > 3 ? parts[3] : 0,
        parts.length > 4 ? parts[4] : 0,
      );
      return DateFormat('dd-MM-yyyy HH:mm').format(dt);
    }
    final parsed = DateTime.tryParse(_text(v));
    return parsed == null ? _text(v) : DateFormat('dd-MM-yyyy HH:mm').format(parsed);
  }
}
