import 'google_code_client_stub.dart'
    if (dart.library.js_interop) 'google_code_client_web.dart' as impl;

/// Why the Google popup did not return a code.
enum GoogleCodeErrorKind {
  /// The browser blocked the popup window.
  popupBlocked,

  /// The user closed the popup before finishing.
  popupClosed,

  /// The user clicked Cancel / Deny on Google's consent screen.
  accessDenied,

  /// Google Identity Services could not be loaded (network / blocker).
  loadFailed,

  /// Not running in a browser.
  unsupported,

  unknown,
}

/// What Google's popup returned to the callback.
class GoogleCodeResponse {
  final String? code;
  final String? scope;
  final String? state;
  final String? error;

  const GoogleCodeResponse({this.code, this.scope, this.state, this.error});
}

/// One prepared `google.accounts.oauth2.initCodeClient` instance.
abstract class GoogleCodePopup {
  /// Opens Google's account chooser / consent popup. Must be called directly
  /// from a click handler (no `await` before it) or browsers block the popup.
  void requestCode();
}

/// Creates Google Identity Services authorization-code clients
/// (`ux_mode: popup`, `select_account: true`).
abstract class GoogleCodeClientFactory {
  bool get isSupported;

  /// Loads https://accounts.google.com/gsi/client once.
  Future<void> load();

  GoogleCodePopup create({
    required String clientId,
    required String scope,
    required String state,
    String? loginHint,
    required void Function(GoogleCodeResponse response) onResponse,
    required void Function(GoogleCodeErrorKind kind) onError,
  });
}

GoogleCodeClientFactory createGoogleCodeClientFactory() => impl.createFactory();
