import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_socket/models/user_model.dart';

class AuthService {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'user_data';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<void> saveAuthData(String token, User user) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userKey, value: user.username);
  }

  Future<String?> getToken() async {
    return await _storage.read(key: _tokenKey);
  }

  Future<String?> getSavedUsername() async {
    return await _storage.read(key: _userKey);
  }

  Future<void> logout() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
  }

  Future<bool> isAuth() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }
}
