import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/auth_user.dart';
import 'api_config.dart';

/// Authentication mode for Pocket Pig.
enum AuthMode { unauthenticated, guest, authenticated }

/// Service managing member Register / Login / Session restoration via REST API,
/// plus an optional offline Guest mode.
class AuthService extends ChangeNotifier {
  AuthService({http.Client? httpClient, String? initialBaseUrl})
    : _httpClient = httpClient ?? http.Client(),
      _baseUrl = initialBaseUrl ?? ApiConfig.defaultBaseUrl;

  static const String _sessionPrefKey = 'pocket_pig_auth_session_v1';

  final http.Client _httpClient;

  String _baseUrl;
  AuthMode _mode = AuthMode.unauthenticated;
  AuthUser? _user;
  bool _isLoading = false;
  String? _errorMessage;

  String get baseUrl => _baseUrl;
  AuthMode get mode => _mode;
  AuthUser? get user => _user;
  bool get isAuthenticated => _mode == AuthMode.authenticated && _user != null;
  bool get isGuest => _mode == AuthMode.guest;
  bool get hasEnteredApp => _mode != AuthMode.unauthenticated;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  /// Restores saved server URL & JWT session on app launch.
  Future<void> initialize() async {
    _baseUrl = await ApiConfig.loadBaseUrl();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_sessionPrefKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        final restored = AuthUser.fromJson(decoded);
        if (restored.token.isNotEmpty) {
          _user = restored;
          _mode = AuthMode.authenticated;
          notifyListeners();
          return;
        }
      }
    } catch (_) {}
    notifyListeners();
  }

  Future<void> updateServerUrl(String url) async {
    _baseUrl = await ApiConfig.saveBaseUrl(url);
    _errorMessage = null;
    notifyListeners();
  }

  /// Registers a new member account via `POST /api/auth/register`.
  Future<bool> register({
    required String username,
    required String email,
    required String password,
    String? displayName,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/api/auth/register'),
            headers: const <String, String>{'Content-Type': 'application/json'},
            body: jsonEncode(<String, dynamic>{
              'username': username.trim(),
              'email': email.trim(),
              'password': password,
              'displayName':
                  (displayName != null && displayName.trim().isNotEmpty)
                      ? displayName.trim()
                      : username.trim(),
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = _decodeJson(response.body);
      if (response.statusCode == 201 && data['token'] != null) {
        final userMap = (data['user'] as Map<String, dynamic>?) ?? <String, dynamic>{};
        _user = AuthUser.fromJson(userMap, token: data['token'].toString());
        _mode = AuthMode.authenticated;
        await _persistSession(_user!);
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _errorMessage =
          data['error']?.toString() ?? 'สมัครสมาชิกไม่สำเร็จ (${response.statusCode})';
    } catch (_) {
      _errorMessage = 'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาตรวจสอบว่าเปิด API Server แล้ว ($_baseUrl)';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Logs in an existing member via `POST /api/auth/login`.
  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _httpClient
          .post(
            Uri.parse('$_baseUrl/api/auth/login'),
            headers: const <String, String>{'Content-Type': 'application/json'},
            body: jsonEncode(<String, dynamic>{
              'identifier': identifier.trim(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 10));

      final data = _decodeJson(response.body);
      if (response.statusCode == 200 && data['token'] != null) {
        final userMap = (data['user'] as Map<String, dynamic>?) ?? <String, dynamic>{};
        _user = AuthUser.fromJson(userMap, token: data['token'].toString());
        _mode = AuthMode.authenticated;
        await _persistSession(_user!);
        _isLoading = false;
        notifyListeners();
        return true;
      }

      _errorMessage =
          data['error']?.toString() ?? 'เข้าสู่ระบบไม่สำเร็จ (${response.statusCode})';
    } catch (_) {
      _errorMessage = 'เชื่อมต่อเซิร์ฟเวอร์ไม่ได้ กรุณาตรวจสอบว่าเปิด API Server แล้ว ($_baseUrl)';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  /// Enters Pocket Pig in offline SQLite-only Guest mode.
  void enterGuestMode() {
    _user = null;
    _mode = AuthMode.guest;
    _errorMessage = null;
    notifyListeners();
  }

  /// Logs out and returns to the authentication screen.
  Future<void> logout() async {
    _user = null;
    _mode = AuthMode.unauthenticated;
    _errorMessage = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_sessionPrefKey);
    } catch (_) {}
    notifyListeners();
  }

  Future<void> _persistSession(AuthUser user) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_sessionPrefKey, jsonEncode(user.toJson()));
    } catch (_) {}
  }

  Map<String, dynamic> _decodeJson(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return <String, dynamic>{};
  }
}
