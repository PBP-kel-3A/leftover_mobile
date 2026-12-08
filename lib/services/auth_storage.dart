import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthStorage {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _tokenKey = 'auth_token';
  static const String _usernameKey = 'auth_username';
  static const String _userIdKey = 'auth_user_id';
  static const String _superuserKey = 'auth_is_superuser';
  static const String _staffKey = 'auth_is_staff';

  // Menyimpan data autentikasi setelah login
  static Future<void> saveAuth({
    required String token,
    required String username,
    required bool isSuperuser,
    required bool isStaff,
    int? userId,
  }) async {
    if (token.trim().isEmpty) {
      throw ArgumentError('Token tidak boleh kosong.');
    }

    // Hapus token lama sebelum memperbarui identitas.
    await _storage.delete(key: _tokenKey);

    await _storage.write(key: _usernameKey, value: username);

    if (userId != null) {
      await _storage.write(key: _userIdKey, value: userId.toString());
    } else {
      await _storage.delete(key: _userIdKey);
    }

    await _storage.write(key: _superuserKey, value: isSuperuser.toString());

    await _storage.write(key: _staffKey, value: isStaff.toString());

    // Token disimpan terakhir setelah data identitas siap.
    await _storage.write(key: _tokenKey, value: token);
  }

  // Mengambil token
  static Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  // Mengambil username
  static Future<String?> getUsername() async {
    return await _storage.read(key: _usernameKey);
  }

  // Mengambil user ID
  static Future<int?> getUserId() async {
    final value = await _storage.read(key: _userIdKey);

    return value == null ? null : int.tryParse(value);
  }

  // Memeriksa apakah token tersedia secara lokal
  static Future<bool> hasToken() async {
    final token = await getToken();

    return token != null && token.trim().isNotEmpty;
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
    await _storage.delete(key: _userIdKey);
    await _storage.delete(key: _superuserKey);
    await _storage.delete(key: _staffKey);
  }
}
