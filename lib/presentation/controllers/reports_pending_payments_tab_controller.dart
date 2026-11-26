import 'package:get/get.dart';

import '../../core/utils/snackbar_helper.dart';
import '../../data/repositories/payment_repository.dart';
import 'reports_controller.dart';

/// Admin list of registrations / competitions that were saved but whose
/// payment never completed. Admin can re-check Razorpay or enable manually
/// after the participant / organizer shows payment proof.
class ReportsPendingPaymentsTabController extends GetxController {
  final PaymentRepository _repository = PaymentRepository();
  ReportsController? _reportsController;

  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;
  final RxList<Map<String, dynamic>> registrations =
      <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> competitions =
      <Map<String, dynamic>>[].obs;
  final RxBool canEnableCompetitions = false.obs;

  /// Row keys ("r:12" / "c:5") with an action in progress.
  final RxSet<String> busyKeys = <String>{}.obs;

  /// Application Admin also filters by the organization picked in the
  /// Reports scope selector (other admins only see their own organization).
  bool filterBySelectedOrganization = false;

  Worker? _competitionWatcher;
  Worker? _organizationWatcher;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<ReportsController>()) {
      _reportsController = Get.find<ReportsController>();
      _competitionWatcher = ever<String?>(
        _reportsController!.selectedCompetitionId,
        (_) => Future.microtask(load),
      );
      _organizationWatcher = ever<String?>(
        _reportsController!.selectedOrganizationId,
        (_) => Future.microtask(load),
      );
    }
  }

  @override
  void onReady() {
    super.onReady();
    Future.microtask(load);
  }

  @override
  void onClose() {
    _competitionWatcher?.dispose();
    _organizationWatcher?.dispose();
    super.onClose();
  }

  int? get _competitionFilter =>
      int.tryParse(_reportsController?.selectedCompetitionId.value ?? '');

  int? get _organizationFilter {
    if (!filterBySelectedOrganization) return null;
    return int.tryParse(_reportsController?.selectedOrganizationId.value ?? '');
  }

  /// Organization / competition changes fire several loads back to back;
  /// only the latest response may update the list.
  int _loadSeq = 0;

  Future<void> load() async {
    final seq = ++_loadSeq;
    isLoading.value = true;
    error.value = '';
    try {
      final resp = await _repository.listPendingPayments(
        competitionId: _competitionFilter,
        organizationId: _organizationFilter,
      );
      if (seq != _loadSeq) return;
      if (resp.success && resp.data != null) {
        registrations.assignAll(_rows(resp.data!['registrations']));
        competitions.assignAll(_rows(resp.data!['competitions']));
        canEnableCompetitions.value = resp.data!['canEnableCompetitions'] == true;
      } else {
        registrations.clear();
        competitions.clear();
        error.value = resp.message ?? 'Failed to load pending payments';
      }
    } catch (e) {
      if (seq != _loadSeq) return;
      registrations.clear();
      competitions.clear();
      error.value = e.toString();
    } finally {
      if (seq == _loadSeq) isLoading.value = false;
    }
  }

  static List<Map<String, dynamic>> _rows(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static String rowKey({required bool competition, required int id}) =>
      '${competition ? 'c' : 'r'}:$id';

  /// Asks the server to look the order up on Razorpay.
  Future<void> checkGateway({required bool competition, required int id}) async {
    final key = rowKey(competition: competition, id: id);
    if (busyKeys.contains(key)) return;
    busyKeys.add(key);
    try {
      final resp = await _repository.checkPendingPayment(
        competition: competition,
        id: id,
      );
      if (!resp.success) {
        SnackbarHelper.showErrorMessage(
          resp.message ?? 'Unable to check payment status',
        );
        return;
      }
      if (resp.data?['captured'] == true) {
        SnackbarHelper.showSuccessMessage(
          'Payment found on the gateway and applied.',
        );
        await load();
      } else {
        SnackbarHelper.showErrorMessage(
          resp.data?['gatewayChecked'] == false
              ? 'Payment gateway is in mock mode; cannot check online.'
              : 'No captured payment on the gateway for this order.',
        );
      }
    } finally {
      busyKeys.remove(key);
    }
  }

  Future<bool> enableManually({
    required bool competition,
    required int id,
    String? reference,
    String? note,
    List<int>? proofBytes,
    String? proofFileName,
  }) async {
    final key = rowKey(competition: competition, id: id);
    if (busyKeys.contains(key)) return false;
    busyKeys.add(key);
    try {
      final resp = await _repository.enablePendingPayment(
        competition: competition,
        id: id,
        reference: reference,
        note: note,
        proofBytes: proofBytes,
        proofFileName: proofFileName,
      );
      if (!resp.success) {
        SnackbarHelper.showErrorMessage(resp.message ?? 'Unable to enable');
        return false;
      }
      final byGateway = resp.data?['enabledBy'] == 'GATEWAY';
      final count = (resp.data?['registrationIds'] as List?)?.length ?? 0;
      SnackbarHelper.showSuccessMessage(
        byGateway
            ? 'Payment was found on the gateway and applied.'
            : competition
                ? 'Competition enabled. Registration is now open.'
                : count > 1
                    ? '$count participants in this payment were enabled.'
                    : 'Participant enabled.',
      );
      await load();
      return true;
    } finally {
      busyKeys.remove(key);
    }
  }
}
