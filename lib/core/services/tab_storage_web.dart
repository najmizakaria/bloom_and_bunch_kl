import 'dart:js_interop';

@JS('sessionStorage.getItem')
external JSString? _getItem(JSString key);

@JS('sessionStorage.setItem')
external void _setItem(JSString key, JSString value);

@JS('sessionStorage.removeItem')
external void _removeItem(JSString key);

String? readTabValue(String key) => _getItem(key.toJS)?.toDart;

void writeTabValue(String key, String? value) {
  if (value == null) {
    _removeItem(key.toJS);
  } else {
    _setItem(key.toJS, value.toJS);
  }
}
