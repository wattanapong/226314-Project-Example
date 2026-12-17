import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// เก็บ JWT token ด้วย flutter_secure_storage (Android Keystore เข้ารหัสให้)
/// ห้ามเก็บ token/รหัสผ่านใน shared_preferences เพราะเป็นไฟล์ข้อความธรรมดา
class TokenStorage {
  static const _key = 'auth_token';
  final _storage = const FlutterSecureStorage();

  Future<String?> read() => _storage.read(key: _key);
  Future<void> write(String token) => _storage.write(key: _key, value: token);
  Future<void> delete() => _storage.delete(key: _key);
}
