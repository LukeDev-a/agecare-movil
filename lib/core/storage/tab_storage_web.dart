import 'dart:js_interop';

@JS('window.sessionStorage')
external _SessionStorage get _storage;

extension type _SessionStorage(JSObject _) implements JSObject {
  external String? getItem(String key);
  external void setItem(String key, String value);
  external void removeItem(String key);
}

/// Persiste al recargar y se mantiene separado por pestaña/ventana.
class TabStorage {
  String? read(String key) => _storage.getItem(key);
  void write(String key, String value) => _storage.setItem(key, value);
  void remove(String key) => _storage.removeItem(key);
}
