import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:focus/utils/constants.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  static const _userKey = 'focus_user';
  static const _tokenKey = 'focus_token';
  static const _quickLoginPinKey = 'focus_quick_login_pin';
  static const _quickLoginBiometricKey = 'focus_quick_login_biometric';

  String? _userId;
  String? _username;
  String? _userRole;

  Future<void> init() async {
    final userStr = await _storage.read(key: _userKey);
    if (userStr != null) {
      _userId = '1';
      _username = 'current';
      _userRole = AppConstants.roleCashier;
    }
  }

  Future<void> login(String username, String role) async {
    final userData = {
      'id': '1',
      'username': username,
      'name': '$username User',
      'role': role,
    };
    await _storage.write(key: _userKey, value: userData.toString());
    await _storage.write(key: _tokenKey, value: 'dummy_token_$username');
    _userId = '1';
    _username = username;
    _userRole = role;
  }

  Future<void> logout() async {
    await _storage.deleteAll();
    _userId = null;
    _username = null;
    _userRole = null;
  }

  String? getUserId() => _userId;
  String? getUserName() => _username;
  String? getUserRole() => _userRole;
  FlutterSecureStorage getSecureStorage() => _storage;
}
