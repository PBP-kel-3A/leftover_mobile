import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthStorage {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _tokenKey = 'auth_token';
  static const String _usernameKey = 'auth_username';
  static const String _superuserKey = 'auth_is_superuser';
  static const String _staffKey = 'auth_is_staff';

  // Menyimpan data autentikasi setelah login
  static Future<void> saveAuth({
    required String token,
    required String username,
    required bool isSuperuser,
    required bool isStaff,
  }) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _usernameKey, value: username);
    await _storage.write(key: _superuserKey, value: isSuperuser.toString());
    await _storage.write(key: _staffKey, value: isStaff.toString());
  }

  // Mengambil token
  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  // Mengambil username
  static Future<String?> getUsername() async {
    return await _storage.read(key: _usernameKey);
  }

  // Memeriksa apakah user adalah superuser
  static Future<bool> isSuperuser() async {
    final value = await _storage.read(key: _superuserKey);
    return value == 'true';
  }

  // Memeriksa apakah user adalah staff
  static Future<bool> isStaff() async {
    final value = await _storage.read(key: _staffKey);
    return value == 'true';
  }

  // Menghapus seluruh data autentikasi saat logout
  static Future<void> clearAuth() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _usernameKey);
    await _storage.delete(key: _superuserKey);
    await _storage.delete(key: _staffKey);
  }
}
