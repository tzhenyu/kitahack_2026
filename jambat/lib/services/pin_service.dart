import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class PinService {
  static const _key = 'parent_pin';
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  String createHash(String pin) {
    return _hash(pin);
  }

  String _hash(String pin) {
    final bytes = utf8.encode(pin);
    return sha256.convert(bytes).toString();
  }

  Future<void> setPin(String pin) async {
    final hashed = _hash(pin);
    await _storage.write(key: _key, value: hashed);
  }

  Future<bool> validatePin(String pin) async {
    final stored = await _storage.read(key: _key);
    if (stored == null) return false;
    return stored == _hash(pin);
  }

  Future<bool> hasPin() async {
    final stored = await _storage.read(key: _key);
    return stored != null;
  }

  Future<String?> getStoredHash() async {
    return await _storage.read(key: _key);
  }

  Future<void> deletePin() async {
    await _storage.delete(key: _key);
  }
}
