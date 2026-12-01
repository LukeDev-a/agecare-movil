/// Sustituto en memoria para plataformas que usan Keychain/Keystore.
class TabStorage {
  final _values = <String, String>{};
  String? read(String key) => _values[key];
  void write(String key, String value) => _values[key] = value;
  void remove(String key) => _values.remove(key);
}
