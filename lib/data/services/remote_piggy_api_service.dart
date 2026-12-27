import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/auth_user.dart';
import '../../domain/models/money_item.dart';
import '../../domain/models/piggy_bank_jar.dart';
import '../local/pocket_pig_database.dart';

/// Payload returned by `GET /api/jars`.
class RemoteJarsPayload {
  const RemoteJarsPayload({
    required this.jars,
    required this.deletedCarryOver,
  });

  final List<PiggyBankJar> jars;
  final int deletedCarryOver;
}

/// REST API client performing full CRUD operations for piggy bank jars,
/// transactions, and online notifications against the Pocket Pig Server.
class RemotePiggyApiService {
  RemotePiggyApiService({http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  Map<String, String> _headers(String token) => <String, String>{
    'Content-Type': 'application/json',
    'Authorization': 'Bearer $token',
  };

  /// READ all jars & transactions for the authenticated user.
  Future<RemoteJarsPayload?> fetchJars({
    required String baseUrl,
    required String token,
  }) async {
    try {
      final res = await _httpClient
          .get(Uri.parse('$baseUrl/api/jars'), headers: _headers(token))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return null;

      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final rawJars = (json['jars'] as List<dynamic>? ?? const <dynamic>[]);
      final jars = rawJars.map((dynamic entry) {
        final map = entry as Map<String, dynamic>;
        final rawRecs = (map['records'] as List<dynamic>? ?? const <dynamic>[]);
        final recs = rawRecs
            .map(
              (dynamic r) => depositRecordFromRow(
                (r as Map<String, dynamic>).map(
                  (String k, dynamic v) => MapEntry<String, Object?>(k, v),
                ),
              ),
            )
            .toList(growable: false);
        return piggyBankJarFromRow(
          map.map((String k, dynamic v) => MapEntry<String, Object?>(k, v)),
          records: recs,
        );
      }).toList(growable: false);

      return RemoteJarsPayload(
        jars: jars,
        deletedCarryOver:
            int.tryParse(json['deletedCarryOver']?.toString() ?? '0') ?? 0,
      );
    } catch (_) {
      return null;
    }
  }

  /// CREATE (or upsert) a jar on the server.
  Future<bool> createJar({
    required String baseUrl,
    required String token,
    required PiggyBankJar jar,
    int sortOrder = 0,
  }) async {
    try {
      final res = await _httpClient
          .post(
            Uri.parse('$baseUrl/api/jars'),
            headers: _headers(token),
            body: jsonEncode(<String, dynamic>{
              'id': jar.id,
              'name': jar.name,
              'goalAmount': jar.goalAmount,
              'category': jar.category,
              'skinId': jar.customization.skin.id,
              'headwearId': jar.customization.headwear.id,
              'eyewearId': jar.customization.eyewear.id,
              'createdAt': jar.createdAt.toIso8601String(),
              'targetDate': jar.targetDate?.toIso8601String(),
              'completedAt': jar.completedAt?.toIso8601String(),
              'isActive': jar.isActive,
              'sortOrder': sortOrder,
              'notificationsEnabled': jar.notificationsEnabled,
              'deadlineReminderEnabled': jar.deadlineReminderEnabled,
            }),
          )
          .timeout(const Duration(seconds: 8));
      return res.statusCode == 201 || res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// UPDATE jar metadata / customization / archive status on the server.
  Future<bool> updateJar({
    required String baseUrl,
    required String token,
    required PiggyBankJar jar,
  }) async {
    try {
      final res = await _httpClient
          .put(
            Uri.parse('$baseUrl/api/jars/${jar.id}'),
            headers: _headers(token),
            body: jsonEncode(<String, dynamic>{
              'name': jar.name,
              'goalAmount': jar.goalAmount,
              'category': jar.category,
              'skinId': jar.customization.skin.id,
              'headwearId': jar.customization.headwear.id,
              'eyewearId': jar.customization.eyewear.id,
              'targetDate': jar.targetDate?.toIso8601String(),
              'clearTargetDate': jar.targetDate == null,
              'completedAt': jar.completedAt?.toIso8601String(),
              'isActive': jar.isActive,
              'notificationsEnabled': jar.notificationsEnabled,
              'deadlineReminderEnabled': jar.deadlineReminderEnabled,
            }),
          )
          .timeout(const Duration(seconds: 8));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// DELETE a jar on the server.
  Future<bool> deleteJar({
    required String baseUrl,
    required String token,
    required String jarId,
  }) async {
    try {
      final res = await _httpClient
          .delete(
            Uri.parse('$baseUrl/api/jars/$jarId'),
            headers: _headers(token),
          )
          .timeout(const Duration(seconds: 8));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// CREATE a deposit (+) or withdrawal (-) transaction on the server.
  Future<bool> createTransaction({
    required String baseUrl,
    required String token,
    required String jarId,
    required DepositRecord record,
  }) async {
    try {
      final res = await _httpClient
          .post(
            Uri.parse('$baseUrl/api/jars/$jarId/transactions'),
            headers: _headers(token),
            body: jsonEncode(<String, dynamic>{
              'id': record.id,
              'type': record.isWithdrawal ? 'withdrawal' : 'deposit',
              'amount': record.amount,
              'moneyKind': record.item.kind.name,
              'moneyLabel': record.item.label,
              'reasonTag': record.reasonTag,
              'note': record.note,
              'timestamp': record.timestamp.toIso8601String(),
            }),
          )
          .timeout(const Duration(seconds: 8));
      return res.statusCode == 201 || res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// DELETE a transaction (undo) on the server.
  Future<bool> deleteTransaction({
    required String baseUrl,
    required String token,
    required String transactionId,
  }) async {
    try {
      final res = await _httpClient
          .delete(
            Uri.parse('$baseUrl/api/transactions/$transactionId'),
            headers: _headers(token),
          )
          .timeout(const Duration(seconds: 8));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// CLEAR all jars for this user on the server.
  Future<bool> clearAllJars({
    required String baseUrl,
    required String token,
  }) async {
    try {
      final res = await _httpClient
          .delete(Uri.parse('$baseUrl/api/jars'), headers: _headers(token))
          .timeout(const Duration(seconds: 8));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Registers a device FCM push token on the server.
  Future<bool> registerDeviceToken({
    required String baseUrl,
    required String token,
    required String fcmToken,
    String platform = 'android',
  }) async {
    try {
      final res = await _httpClient
          .post(
            Uri.parse('$baseUrl/api/notifications/device-token'),
            headers: _headers(token),
            body: jsonEncode(<String, dynamic>{
              'token': fcmToken,
              'platform': platform,
            }),
          )
          .timeout(const Duration(seconds: 8));
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Fetches Online Notifications from the server inbox.
  Future<List<AppNotificationItem>> fetchOnlineNotifications({
    required String baseUrl,
    required String token,
  }) async {
    try {
      final res = await _httpClient
          .get(
            Uri.parse('$baseUrl/api/notifications'),
            headers: _headers(token),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return const <AppNotificationItem>[];
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final raw = json['notifications'] as List<dynamic>? ?? const <dynamic>[];
      return raw
          .map((dynamic e) => AppNotificationItem.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
    } catch (_) {
      return const <AppNotificationItem>[];
    }
  }

  /// Triggers an Online Notification from the server (great for live demo!).
  Future<AppNotificationItem?> sendOnlineNotification({
    required String baseUrl,
    required String token,
    required String title,
    required String body,
  }) async {
    try {
      final res = await _httpClient
          .post(
            Uri.parse('$baseUrl/api/notifications/send'),
            headers: _headers(token),
            body: jsonEncode(<String, dynamic>{'title': title, 'body': body}),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 201 && res.statusCode != 200) return null;
      final json = jsonDecode(res.body) as Map<String, dynamic>;
      final noti = json['notification'] as Map<String, dynamic>?;
      if (noti == null) return null;
      return AppNotificationItem.fromJson(noti);
    } catch (_) {
      return null;
    }
  }
}
