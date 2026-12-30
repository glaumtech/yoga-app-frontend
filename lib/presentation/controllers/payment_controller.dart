import 'package:get/get.dart';

import '../../data/models/payment_order_model.dart';
import '../../data/repositories/payment_repository.dart';
import '../../services/razorpay_checkout_service.dart';

enum RegistrationPaymentUiStatus {
  notStarted,
  processing,
  paid,
  failed,
  cancelled,
}

class PaymentController extends GetxController {
  final PaymentRepository _paymentRepository = PaymentRepository();
  final RazorpayCheckoutService _checkout = RazorpayCheckoutService();

  final RxBool isPaymentInProgress = false.obs;
  final RxString paymentError = ''.obs;
  final Rx<RegistrationPaymentUiStatus> paymentStatus =
      RegistrationPaymentUiStatus.notStarted.obs;
  final RxnInt lastRegistrationId = RxnInt();

  /// Order opened for saved registrations that has not been confirmed yet.
  final RxnString lastPendingOrderId = RxnString();

  void resetPaymentState() {
    isPaymentInProgress.value = false;
    paymentError.value = '';
    paymentStatus.value = RegistrationPaymentUiStatus.notStarted;
    lastRegistrationId.value = null;
    lastPendingOrderId.value = null;
  }

  /// Collect Razorpay payment before registration is saved (Model 3).
  Future<Map<String, String>?> collectRegistrationPayment({
    required int competitionId,
    required int categoryId,
    required String description,
    bool spotRegistration = false,
    int? bulkCategoryCount,
    String? categoryMode,
    int? participantCount,
    List<Map<String, dynamic>>? lines,
  }) async {
    isPaymentInProgress.value = true;
    paymentError.value = '';
    paymentStatus.value = RegistrationPaymentUiStatus.processing;

    PaymentOrderModel? order;
    try {
      order = lines != null && lines.isNotEmpty
          ? await _paymentRepository.createBulkRegistrationCheckoutOrder(
              competitionId: competitionId,
              lines: lines,
              spotRegistration: spotRegistration,
            )
          : await _paymentRepository.createRegistrationCheckoutOrder(
              competitionId: competitionId,
              categoryId: categoryId,
              spotRegistration: spotRegistration,
              bulkCategoryCount: bulkCategoryCount,
              categoryMode: categoryMode,
              participantCount: participantCount,
            );

      if (order.orderId.isEmpty || order.amount < 100) {
        throw Exception('Invalid payment order details');
      }
      if (!order.mockMode && order.key.isEmpty) {
        throw Exception('Payment gateway is not configured. Contact support.');
      }

      final checkout = await _checkout.openCheckout(
        keyId: order.key,
        orderId: order.orderId,
        amountPaise: order.amount,
        description: description,
        mockMode: order.mockMode,
      );

      final orderId =
          checkout['razorpay_order_id']?.toString() ?? order.orderId;
      final paymentId = checkout['razorpay_payment_id']?.toString() ?? '';
      final signature = checkout['razorpay_signature']?.toString() ?? '';

      await _paymentRepository.verifyStandardPayment(
        orderId: orderId,
        paymentId: paymentId,
        signature: signature,
      );

      paymentStatus.value = RegistrationPaymentUiStatus.paid;
      return {
        'razorpay_order_id': orderId,
        'razorpay_payment_id': paymentId,
        'razorpay_signature': signature,
      };
    } catch (e) {
      final message = _normalizePaymentError(
        e.toString().replaceFirst('Exception: ', ''),
      );
      final cancelled = message.toLowerCase().contains('cancelled');
      final orderId = order?.orderId;
      if (orderId != null && orderId.isNotEmpty) {
        await _paymentRepository.markPaymentFailed(
          orderId: orderId,
          reason: cancelled ? 'cancelled' : message,
        );
      }
      paymentError.value = cancelled ? 'Payment cancelled' : message;
      paymentStatus.value = cancelled
          ? RegistrationPaymentUiStatus.cancelled
          : RegistrationPaymentUiStatus.failed;
      return null;
    } finally {
      isPaymentInProgress.value = false;
      _checkout.dispose();
    }
  }

  /// Save-first flow: registrations are already saved with payment PENDING.
  /// Opens checkout for all of them in one order and confirms with the server.
  ///
  /// Returns the server result (contains `paymentCodes`) on success, or `null`
  /// when payment was cancelled / failed — the registrations stay saved and can
  /// be paid again later or enabled by an admin.
  Future<Map<String, dynamic>?> payForSavedRegistrations({
    required List<int> registrationIds,
    required String description,
  }) async {
    isPaymentInProgress.value = true;
    paymentError.value = '';
    paymentStatus.value = RegistrationPaymentUiStatus.processing;
    if (registrationIds.isNotEmpty) {
      lastRegistrationId.value = registrationIds.first;
    }

    PaymentOrderModel? order;
    Map<String, String>? checkout;
    try {
      order = await _paymentRepository.createPendingRegistrationOrder(
        registrationIds: registrationIds,
      );
      if (order.orderId.isEmpty || order.amount < 100) {
        throw Exception('Invalid payment order details');
      }
      if (!order.mockMode && order.key.isEmpty) {
        throw Exception('Payment gateway is not configured. Contact support.');
      }
      lastPendingOrderId.value = order.orderId;

      checkout = await _checkout.openCheckout(
        keyId: order.key,
        orderId: order.orderId,
        amountPaise: order.amount,
        description: description,
        mockMode: order.mockMode,
      );

      final confirm = await _paymentRepository.confirmPendingRegistrationPayment(
        orderId: checkout['razorpay_order_id']?.toString() ?? order.orderId,
        paymentId: checkout['razorpay_payment_id']?.toString() ?? '',
        signature: checkout['razorpay_signature']?.toString() ?? '',
      );
      if (!confirm.success) {
        // Money may have been captured even though confirm failed (network):
        // ask the server to check Razorpay before reporting failure.
        final recovered = await checkPendingOrder(order.orderId);
        if (recovered != null) return recovered;
        throw Exception(confirm.message ?? 'Payment verification failed');
      }
      paymentStatus.value = RegistrationPaymentUiStatus.paid;
      lastPendingOrderId.value = null;
      return confirm.data ?? const {};
    } catch (e) {
      final message = _normalizePaymentError(
        e.toString().replaceFirst('Exception: ', ''),
      );
      final cancelled = message.toLowerCase().contains('cancelled');
      final orderId = order?.orderId;
      // Do not mark the order failed if checkout returned a payment: the
      // server-side reconcile / webhook will still apply it.
      if (orderId != null && orderId.isNotEmpty && checkout == null) {
        await _paymentRepository.markPaymentFailed(
          orderId: orderId,
          reason: cancelled ? 'cancelled' : message,
        );
      }
      paymentError.value = cancelled ? 'Payment cancelled' : message;
      paymentStatus.value = cancelled
          ? RegistrationPaymentUiStatus.cancelled
          : RegistrationPaymentUiStatus.failed;
      return null;
    } finally {
      isPaymentInProgress.value = false;
      _checkout.dispose();
    }
  }

  /// Asks the server to check Razorpay for [orderId]. Returns the result when
  /// the payment was captured (registrations are now enabled), else `null`.
  Future<Map<String, dynamic>?> checkPendingOrder(String orderId) async {
    try {
      final response = await _paymentRepository.reconcileOrder(orderId);
      if (response.success && response.data?['captured'] == true) {
        paymentStatus.value = RegistrationPaymentUiStatus.paid;
        paymentError.value = '';
        if (lastPendingOrderId.value == orderId) {
          lastPendingOrderId.value = null;
        }
        return response.data;
      }
    } catch (_) {
      // Best effort; the reconcile job and webhook also retry server-side.
    }
    return null;
  }

  Future<void> linkCollectedRegistrationPayment({
    required int registrationId,
    required Map<String, String> checkout,
  }) async {
    lastRegistrationId.value = registrationId;
    final orderId = checkout['razorpay_order_id'] ?? '';
    final paymentId = checkout['razorpay_payment_id'] ?? '';
    final signature = checkout['razorpay_signature'] ?? '';
    await _paymentRepository.linkRegistrationPayment(
      registrationId: registrationId,
      orderId: orderId,
      paymentId: paymentId,
      signature: signature,
    );
    paymentStatus.value = RegistrationPaymentUiStatus.paid;
  }

  @override
  void onClose() {
    _checkout.dispose();
    super.onClose();
  }

  String _normalizePaymentError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('pay-per-participant') ||
        lower.contains('on demand subscription')) {
      return 'You can register for competitions only if the organization '
          'has On Demand subscription type.';
    }
    return message;
  }
}
