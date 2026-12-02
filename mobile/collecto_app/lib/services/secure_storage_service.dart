import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureStorageService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _tokenKey = 'access_token';
  static const String _userIdKey = 'user_id';
  static const String _userNameKey = 'user_name';
  static const String _phoneNumberKey = 'phone_number';
  static const String _userRoleKey = 'user_role';

  Future<void> saveUserData({
    required String accessToken,
    required int userId,
    required String fullName,
    required String phoneNumber,
    required String role,
  }) async {
    await _storage.write(key: _tokenKey, value: accessToken);

    await _storage.write(key: _userIdKey, value: userId.toString());

    await _storage.write(key: _userNameKey, value: fullName);

    await _storage.write(key: _phoneNumberKey, value: phoneNumber);

    await _storage.write(key: _userRoleKey, value: role);
  }

  Future<String?> getAccessToken() async {
    return await _storage.read(key: _tokenKey);
  }

  Future<Map<String, dynamic>?> getUserData() async {
    final token = await _storage.read(key: _tokenKey);

    if (token == null || token.isEmpty) {
      return null;
    }

    final userId = await _storage.read(key: _userIdKey);
    final fullName = await _storage.read(key: _userNameKey);
    final phoneNumber = await _storage.read(key: _phoneNumberKey);
    final role = await _storage.read(key: _userRoleKey);

    if (userId == null) {
      return null;
    }

    return {
      'id': int.tryParse(userId),
      'full_name': fullName ?? '',
      'phone_number': phoneNumber ?? '',
      'role': role ?? 'customer',
      'access_token': token,
    };
  }

  Future<void> clearUserData() async {
    await _storage.deleteAll();
  }
}
