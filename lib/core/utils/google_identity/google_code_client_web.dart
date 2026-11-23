import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'google_code_client.dart';

const _gsiSrc = 'https://accounts.google.com/gsi/client';

GoogleCodeClientFactory createFactory() => _WebFactory();

Future<void>? _loading;

JSObject? _oauth2() {
  final google = globalContext.getProperty<JSAny?>('google'.toJS);
  if (google == null || google.isUndefinedOrNull) return null;
  final accounts = (google as JSObject).getProperty<JSAny?>('accounts'.toJS);
  if (accounts == null || accounts.isUndefinedOrNull) return null;
  final oauth2 = (accounts as JSObject).getProperty<JSAny?>('oauth2'.toJS);
  if (oauth2 == null || oauth2.isUndefinedOrNull) return null;
  return oauth2 as JSObject;
}

String? _string(JSObject object, String name) {
  final value = object.getProperty<JSAny?>(name.toJS);
  if (value == null || value.isUndefinedOrNull) return null;
  final text = (value as JSString).toDart.trim();
  return text.isEmpty ? null : text;
}

class _WebFactory implements GoogleCodeClientFactory {
  @override
  bool get isSupported => true;

  @override
  Future<void> load() {
    if (_oauth2() != null) return Future.value();
    return _loading ??= _inject().catchError((Object e) {
      _loading = null; // allow a retry after a network failure
      throw e;
    });
  }

  Future<void> _inject() async {
    final completer = Completer<void>();
    final document = globalContext.getProperty<JSObject>('document'.toJS);
    final script = document.callMethod<JSObject>('createElement'.toJS, 'script'.toJS);
    script.setProperty('src'.toJS, _gsiSrc.toJS);
    script.setProperty('async'.toJS, true.toJS);
    script.setProperty('defer'.toJS, true.toJS);
    script.setProperty(
      'onload'.toJS,
      (() {
        if (!completer.isCompleted) completer.complete();
      }).toJS,
    );
    script.setProperty(
      'onerror'.toJS,
      (() {
        if (!completer.isCompleted) {
          completer.completeError(StateError('Google sign-in could not be loaded.'));
        }
      }).toJS,
    );
    document.getProperty<JSObject>('head'.toJS).callMethod('appendChild'.toJS, script);
    await completer.future.timeout(const Duration(seconds: 20));
    if (_oauth2() == null) {
      throw StateError('Google sign-in is unavailable.');
    }
  }

  @override
  GoogleCodePopup create({
    required String clientId,
    required String scope,
    required String state,
    String? loginHint,
    required void Function(GoogleCodeResponse response) onResponse,
    required void Function(GoogleCodeErrorKind kind) onError,
  }) {
    final oauth2 = _oauth2();
    if (oauth2 == null) {
      return _FailedPopup(onError);
    }
    final config = JSObject();
    config.setProperty('client_id'.toJS, clientId.toJS);
    config.setProperty('scope'.toJS, scope.toJS);
    config.setProperty('ux_mode'.toJS, 'popup'.toJS);
    config.setProperty('select_account'.toJS, true.toJS);
    config.setProperty('state'.toJS, state.toJS);
    if (loginHint != null && loginHint.isNotEmpty) {
      config.setProperty('login_hint'.toJS, loginHint.toJS);
    }
    config.setProperty(
      'callback'.toJS,
      ((JSObject response) {
        onResponse(GoogleCodeResponse(
          code: _string(response, 'code'),
          scope: _string(response, 'scope'),
          state: _string(response, 'state'),
          error: _string(response, 'error'),
        ));
      }).toJS,
    );
    config.setProperty(
      'error_callback'.toJS,
      ((JSObject error) {
        switch (_string(error, 'type')) {
          case 'popup_failed_to_open':
            onError(GoogleCodeErrorKind.popupBlocked);
          case 'popup_closed':
            onError(GoogleCodeErrorKind.popupClosed);
          default:
            onError(GoogleCodeErrorKind.unknown);
        }
      }).toJS,
    );
    final client = oauth2.callMethod<JSObject>('initCodeClient'.toJS, config);
    return _WebPopup(client);
  }
}

class _WebPopup implements GoogleCodePopup {
  _WebPopup(this._client);

  final JSObject _client;

  @override
  void requestCode() {
    _client.callMethod('requestCode'.toJS);
  }
}

class _FailedPopup implements GoogleCodePopup {
  _FailedPopup(this._onError);

  final void Function(GoogleCodeErrorKind kind) _onError;

  @override
  void requestCode() => _onError(GoogleCodeErrorKind.loadFailed);
}
