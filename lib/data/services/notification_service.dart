import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/auth_user.dart';
import '../../domain/models/piggy_bank_jar.dart';
import '../local/pocket_pig_database.dart';
import 'remote_piggy_api_service.dart';

/// Unified Offline (Local) + Online (FCM & Server Push) Notification service.
///
/// - **Offline Notifications:** Uses `flutter_local_notifications` + `timezone`
///   for daily saving reminders, target-date deadline reminders, and instant
///   goal celebration notifications even with zero internet connection.
/// - **Online Notifications:** Safely initializes `FirebaseMessaging` (FCM)
///   when Firebase is configured on the device, AND connects to the Pocket Pig
///   Server Notification API (`/api/notifications` + `/api/notifications/send`)
///   so online server-pushed alerts display immediately as OS notifications and
///   in the app's Notification Center.
class NotificationService extends ChangeNotifier {
  NotificationService({
    required this._localStore,
    required this._remoteApi,
    this._enablePlatformPlugins = true,
  });

  static const String _dailyEnabledKey = 'pocket_pig_daily_noti_enabled';
  static const String _dailyHourKey = 'pocket_pig_daily_noti_hour';
  static const String _dailyMinuteKey = 'pocket_pig_daily_noti_minute';

  static const int _dailyReminderId = 1001;
  static const int _deadlineBaseId = 2000;
  static const String _offlineChannelId = 'pocket_pig_offline';
  static const String _onlineChannelId = 'pocket_pig_online';

  final LocalPiggyStore _localStore;
  final RemotePiggyApiService _remoteApi;
  final bool _enablePlatformPlugins;

  final FlutterLocalNotificationsPlugin _localPlugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _fcmAvailable = false;
  String? _fcmToken;
  bool _dailyReminderEnabled = false;
  TimeOfDay _dailyReminderTime = const TimeOfDay(hour: 20, minute: 0);
  final List<AppNotificationItem> _inbox = <AppNotificationItem>[];
  final Set<String> _seenOnlineIds = <String>{};
  Timer? _onlinePollTimer;
  StreamSubscription<RemoteMessage>? _fcmSub;

  bool get fcmAvailable => _fcmAvailable;
  String? get fcmToken => _fcmToken;
  bool get dailyReminderEnabled => _dailyReminderEnabled;
  TimeOfDay get dailyReminderTime => _dailyReminderTime;
  List<AppNotificationItem> get inbox =>
      List<AppNotificationItem>.unmodifiable(_inbox);
  int get unreadCount =>
      _inbox.where((AppNotificationItem n) => !n.isRead).length;

  bool get _supportsLocalPlugin {
    if (!_enablePlatformPlugins || kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  /// Initializes timezone, local notifications plugin, saved preferences,
  /// SQLite notification inbox, and optional Firebase Cloud Messaging.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    // 1. Load saved offline reminder preferences
    try {
      final prefs = await SharedPreferences.getInstance();
      _dailyReminderEnabled = prefs.getBool(_dailyEnabledKey) ?? false;
      final h = prefs.getInt(_dailyHourKey) ?? 20;
      final m = prefs.getInt(_dailyMinuteKey) ?? 0;
      _dailyReminderTime = TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
    } catch (_) {}

    // 2. Restore notification inbox from SQLite
    try {
      final saved = await _localStore.loadNotifications();
      _inbox
        ..clear()
        ..addAll(saved);
      for (final n in saved) {
        if (n.isOnline) _seenOnlineIds.add(n.id);
      }
    } catch (_) {}

    // 3. Initialize Local Notifications + Timezone on supported mobile platforms
    if (_supportsLocalPlugin) {
      try {
        tz_data.initializeTimeZones();
        tz.setLocalLocation(tz.getLocation('Asia/Bangkok'));
      } catch (_) {}

      try {
        const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
        const darwinInit = DarwinInitializationSettings();
        const settings = InitializationSettings(
          android: androidInit,
          iOS: darwinInit,
          macOS: darwinInit,
        );
        await _localPlugin.initialize(settings);

        final androidPlugin = _localPlugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        await androidPlugin?.requestNotificationsPermission();
      } catch (_) {}
    }

    // 4. Safely attempt Firebase Cloud Messaging init (never fails if google-services.json absent)
    if (_supportsLocalPlugin) {
      try {
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp();
        }
        final messaging = FirebaseMessaging.instance;
        await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        _fcmToken = await messaging.getToken();
        _fcmAvailable = true;
        _fcmSub = FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
          final title =
              msg.notification?.title ?? 'แจ้งเตือนออนไลน์จาก Pocket Pig 🐷';
          final body = msg.notification?.body ?? '';
          unawaited(
            recordIncomingNotification(
              id: msg.messageId ?? 'fcm_${DateTime.now().microsecondsSinceEpoch}',
              title: title,
              body: body,
              channel: 'online',
              showOsBanner: true,
            ),
          );
        });
      } catch (_) {
        _fcmAvailable = false;
      }
    }

    notifyListeners();
  }

  /// Starts polling the Server Online Notification API & registers FCM token
  /// whenever a member signs in.
  Future<void> bindAuthenticatedSession({
    required String baseUrl,
    required String token,
  }) async {
    _onlinePollTimer?.cancel();

    if (_fcmAvailable && _fcmToken != null && _fcmToken!.isNotEmpty) {
      unawaited(
        _remoteApi.registerDeviceToken(
          baseUrl: baseUrl,
          token: token,
          fcmToken: _fcmToken!,
        ),
      );
    }

    await syncOnlineNotifications(
      baseUrl: baseUrl,
      token: token,
      showBannerForNew: false,
    );

    if (_enablePlatformPlugins) {
      _onlinePollTimer = Timer.periodic(const Duration(seconds: 20), (_) {
        unawaited(
          syncOnlineNotifications(
            baseUrl: baseUrl,
            token: token,
            showBannerForNew: true,
          ),
        );
      });
    }
  }

  /// Stops online notification polling on logout or guest mode.
  void unbindSession() {
    _onlinePollTimer?.cancel();
    _onlinePollTimer = null;
  }

  /// Fetches Online Notifications from the server and shows OS alerts for newly
  /// arrived server push messages.
  Future<void> syncOnlineNotifications({
    required String baseUrl,
    required String token,
    bool showBannerForNew = true,
  }) async {
    final remoteList = await _remoteApi.fetchOnlineNotifications(
      baseUrl: baseUrl,
      token: token,
    );
    var changed = false;
    for (final item in remoteList.reversed) {
      final isNew = !_seenOnlineIds.contains(item.id);
      if (isNew) {
        _seenOnlineIds.add(item.id);
        await _saveToInbox(item);
        changed = true;
        if (showBannerForNew) {
          await _showOsNotification(
            id: item.id.hashCode & 0x7fffffff,
            title: item.title,
            body: item.body,
            isOnline: true,
          );
        }
      }
    }
    if (changed) {
      notifyListeners();
    }
  }

  /// Sends a real Online Notification through the Server API (`POST /api/notifications/send`)
  /// and immediately displays it as an Online Notification banner.
  Future<bool> sendTestOnlineNotification({
    required String baseUrl,
    required String token,
    String? title,
    String? body,
  }) async {
    final created = await _remoteApi.sendOnlineNotification(
      baseUrl: baseUrl,
      token: token,
      title: title ?? 'แจ้งเตือนออนไลน์จาก Server 🐷☁️',
      body:
          body ??
          'ซิงก์กระปุกเรียบร้อย! วันนี้อย่าลืมออมเงินเพิ่มให้น้องหมูนะ 💗',
    );
    if (created == null) {
      return false;
    }
    _seenOnlineIds.add(created.id);
    await _saveToInbox(created);
    await _showOsNotification(
      id: created.id.hashCode & 0x7fffffff,
      title: created.title,
      body: created.body,
      isOnline: true,
    );
    notifyListeners();
    return true;
  }

  /// Enables or disables the Offline Daily Saving Reminder at [time].
  Future<void> setDailyOfflineReminder({
    required bool enabled,
    TimeOfDay? time,
  }) async {
    _dailyReminderEnabled = enabled;
    if (time != null) {
      _dailyReminderTime = time;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_dailyEnabledKey, _dailyReminderEnabled);
      await prefs.setInt(_dailyHourKey, _dailyReminderTime.hour);
      await prefs.setInt(_dailyMinuteKey, _dailyReminderTime.minute);
    } catch (_) {}

    if (_supportsLocalPlugin) {
      try {
        if (!_dailyReminderEnabled) {
          await _localPlugin.cancel(_dailyReminderId);
        } else {
          final now = tz.TZDateTime.now(tz.local);
          var scheduled = tz.TZDateTime(
            tz.local,
            now.year,
            now.month,
            now.day,
            _dailyReminderTime.hour,
            _dailyReminderTime.minute,
          );
          if (scheduled.isBefore(now)) {
            scheduled = scheduled.add(const Duration(days: 1));
          }

          await _localPlugin.zonedSchedule(
            _dailyReminderId,
            'ได้เวลาหยอดกระปุกหมูแล้ว! 🐷💰',
            'ออมวันละนิดสะสมพลัง ปลดล็อกของแต่งตัวให้น้องหมูกันเถอะ ✨',
            scheduled,
            const NotificationDetails(
              android: AndroidNotificationDetails(
                _offlineChannelId,
                'Offline Saving Reminders',
                channelDescription: 'แจ้งเตือนออมเงินแบบออฟไลน์ในเครื่อง',
                importance: Importance.high,
                priority: Priority.high,
              ),
              iOS: DarwinNotificationDetails(),
            ),
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        }
      } catch (_) {}
    }

    notifyListeners();
  }

  /// Schedules an Offline deadline reminder 1 day before [jar.targetDate].
  Future<void> scheduleJarDeadlineReminder(PiggyBankJar jar) async {
    final deadline = jar.targetDate;
    if (deadline == null || !_supportsLocalPlugin) return;
    try {
      final reminderDate = deadline.subtract(const Duration(days: 1));
      final scheduled = tz.TZDateTime(
        tz.local,
        reminderDate.year,
        reminderDate.month,
        reminderDate.day,
        9,
        0,
      );
      if (scheduled.isBefore(tz.TZDateTime.now(tz.local))) return;

      final notiId = _deadlineBaseId + (jar.id.hashCode.abs() % 500);
      await _localPlugin.zonedSchedule(
        notiId,
        'ใกล้ถึงวันเส้นตายกระปุก "${jar.name}" แล้ว! 🎯',
        'เหลือเวลาอีก 1 วัน รีบมาเติมเป้าหมายให้ครบกันนะ 🐷✨',
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _offlineChannelId,
            'Offline Saving Reminders',
            channelDescription: 'แจ้งเตือนวันเส้นตายกระปุกแบบออฟไลน์',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
  }

  /// Triggers an immediate Offline (Local) notification and logs it to SQLite inbox.
  Future<void> showOfflineNotification({
    required String title,
    required String body,
  }) async {
    await recordIncomingNotification(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      body: body,
      channel: 'offline',
      showOsBanner: true,
    );
  }

  Future<void> recordIncomingNotification({
    required String id,
    required String title,
    required String body,
    required String channel,
    bool showOsBanner = true,
  }) async {
    final item = AppNotificationItem(
      id: id,
      title: title,
      body: body,
      channel: channel,
      createdAt: DateTime.now(),
      isRead: false,
    );
    await _saveToInbox(item);
    if (showOsBanner) {
      await _showOsNotification(
        id: id.hashCode & 0x7fffffff,
        title: title,
        body: body,
        isOnline: channel == 'online',
      );
    }
    notifyListeners();
  }

  Future<void> markAllRead() async {
    for (var i = 0; i < _inbox.length; i++) {
      if (!_inbox[i].isRead) {
        _inbox[i] = _inbox[i].copyWith(isRead: true);
        await _localStore.markNotificationRead(_inbox[i].id);
      }
    }
    notifyListeners();
  }

  Future<void> _saveToInbox(AppNotificationItem item) async {
    _inbox.removeWhere((AppNotificationItem e) => e.id == item.id);
    _inbox.insert(0, item);
    if (_inbox.length > 50) {
      _inbox.removeRange(50, _inbox.length);
    }
    await _localStore.saveNotification(item);
  }

  Future<void> _showOsNotification({
    required int id,
    required String title,
    required String body,
    required bool isOnline,
  }) async {
    if (!_supportsLocalPlugin) return;
    try {
      await _localPlugin.show(
        id,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            isOnline ? _onlineChannelId : _offlineChannelId,
            isOnline ? 'Online Push Notifications' : 'Offline Saving Reminders',
            channelDescription: isOnline
                ? 'แจ้งเตือนออนไลน์จากเซิร์ฟเวอร์ Pocket Pig'
                : 'แจ้งเตือนออมเงินออฟไลน์ในเครื่อง',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _onlinePollTimer?.cancel();
    _fcmSub?.cancel();
    super.dispose();
  }
}
