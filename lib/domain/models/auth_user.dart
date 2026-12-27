import 'package:material_ui/material_ui.dart';

/// Authenticated member returned by the Pocket Pig REST API.
@immutable
class AuthUser {
  const AuthUser({
    required this.id,
    required this.username,
    required this.email,
    required this.displayName,
    required this.token,
  });

  final String id;
  final String username;
  final String email;
  final String displayName;
  final String token;

  factory AuthUser.fromJson(Map<String, dynamic> json, {String? token}) {
    return AuthUser(
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      displayName:
          json['displayName']?.toString() ?? json['username']?.toString() ?? '',
      token: token ?? json['token']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'username': username,
      'email': email,
      'displayName': displayName,
      'token': token,
    };
  }
}

/// Notification record stored locally (SQLite) or received online from server/FCM.
@immutable
class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.channel,
    required this.createdAt,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String body;

  /// `'offline'` for local scheduled/instant reminders, `'online'` for FCM / server push.
  final String channel;
  final DateTime createdAt;
  final bool isRead;

  bool get isOnline => channel == 'online';

  AppNotificationItem copyWith({bool? isRead}) {
    return AppNotificationItem(
      id: id,
      title: title,
      body: body,
      channel: channel,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
    );
  }

  factory AppNotificationItem.fromJson(Map<String, dynamic> json) {
    return AppNotificationItem(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'แจ้งเตือนจาก Pocket Pig',
      body: json['body']?.toString() ?? '',
      channel: json['channel']?.toString() ?? 'online',
      isRead: json['isRead'] == true || json['is_read'] == 1,
      createdAt:
          DateTime.tryParse(
            json['createdAt']?.toString() ?? json['created_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'title': title,
      'body': body,
      'channel': channel,
      'is_read': isRead ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
