import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages the Pocket Pig backend REST API base URL with platform-aware
/// defaults (`10.0.2.2:3000` on Android Emulator, `localhost:3000` on Web/Desktop)
/// and user-configurable overrides persisted in [SharedPreferences].
class ApiConfig {
  static const String _baseUrlPrefKey = 'pocket_pig_api_base_url';

  static String get defaultBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  static Future<String> loadBaseUrl() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_baseUrlPrefKey)?.trim();
      if (saved != null && saved.isNotEmpty) {
        return _normalizeUrl(saved);
      }
    } catch (_) {
      // Fallback safely in unit test environments without plugin bindings.
    }
    return defaultBaseUrl;
  }

  static Future<String> saveBaseUrl(String rawUrl) async {
    final normalized = _normalizeUrl(rawUrl);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_baseUrlPrefKey, normalized);
    } catch (_) {}
    return normalized;
  }

  static String _normalizeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return defaultBaseUrl;
    return trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }
}
