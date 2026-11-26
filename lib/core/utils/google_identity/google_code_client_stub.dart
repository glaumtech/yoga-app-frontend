import 'google_code_client.dart';

/// Google's popup sign-in runs in a browser only (the web app).
GoogleCodeClientFactory createFactory() => _UnsupportedFactory();

class _UnsupportedFactory implements GoogleCodeClientFactory {
  @override
  bool get isSupported => false;

  @override
  Future<void> load() async {}

  @override
  GoogleCodePopup create({
    required String clientId,
    required String scope,
    required String state,
    String? loginHint,
    required void Function(GoogleCodeResponse response) onResponse,
    required void Function(GoogleCodeErrorKind kind) onError,
  }) {
    return _UnsupportedPopup(onError);
  }
}

class _UnsupportedPopup implements GoogleCodePopup {
  _UnsupportedPopup(this._onError);

  final void Function(GoogleCodeErrorKind kind) _onError;

  @override
  void requestCode() => _onError(GoogleCodeErrorKind.unsupported);
}
