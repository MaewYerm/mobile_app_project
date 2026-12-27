import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../domain/models/auth_user.dart';
import '../../domain/models/money_item.dart';
import '../../domain/models/piggy_bank_jar.dart';
import '../../ui/core/theme/pocket_pig_theme.dart';
import '../local/pocket_pig_database.dart';
import 'remote_piggy_api_service.dart';

/// Unified Offline (Local) + Online (FCM & Server Push) Notification service.
///
/// Supports:
/// - Daily Offline Saving Reminders (custom time)
/// - Per-Jar Goal & Deadline Reminders (respecting each jar's toggles)
/// - Non-spamming 3-day & 7-day Re-engagement nudges (reset on every app open)
/// - Weekly (Sunday night) & Monthly (end-of-month) Savings Summaries
/// - Online Push Notifications (Firebase FCM + Server Push API)
class NotificationService extends ChangeNotifier {
  NotificationService({
    required this._localStore,
    required this._remoteApi,
    this._enablePlatformPlugins = true,
  });

  static const String _dailyEnabledKey = 'pocket_pig_daily_noti_enabled';
  static const String _dailyHourKey = 'pocket_pig_daily_noti_hour';
  static const String _dailyMinuteKey = 'pocket_pig_daily_noti_minute';
  static const String _reengageEnabledKey = 'pocket_pig_reengage_noti_enabled';
  static const String _weeklySummaryKey = 'pocket_pig_weekly_summary_enabled';
  static const String _monthlySummaryKey = 'pocket_pig_monthly_summary_enabled';
  static const String _onlineEnabledKey = 'pocket_pig_online_noti_enabled';

  static const int _dailyReminderId = 1001;
  static const int _deadlineBaseId = 2000;
  static const int _reengage3DayId = 3003;
  static const int _reengage7DayId = 3007;
  static const int _weeklySummaryId = 4001;
  static const int _monthlySummaryId = 4002;

  static const String _offlineChannelId = 'pocket_pig_offline';
  static const String _onlineChannelId = 'pocket_pig_online';

  /// Warm, friendly re-engagement messages triggered ONLY if the user hasn't
  /// opened Pocket Pig for 3 full days (one-shot, never spammed daily).
  static const List<String> reengagement3DayMessages = <String>[
    'เจ้าหมูคิดถึงแล้วนะ ไม่ได้หยอดเหรียญมา 3 วันแล้ว แวะมาอัปเดตกระปุกกันหน่อย 🐷💗',
    'อู๊ดๆ น้องหมูรอฟังเสียงเหรียญกริ๊งๆ มา 3 วันแล้วน้า แวะมาทักทายกันหน่อย ✨',
    '3 วันแล้วที่กระปุกเหงาๆ แวะมาหยอดเหรียญ 1 บาท 5 บาทให้น้องหมูยิ้มหน่อยไหม 💛',
    'เจ้าหมูแอบชะเง้อมองหาทุกวันเลยนะ หายไป 3 วันแล้ว กลับมาออมต่อกันเถอะ 🐷',
    'เป้าหมายยังรออยู่น้า ไม่ได้เจอกัน 3 วันแล้ว แวะมาหยอดกระปุกกันสักนิดไหม 🎯',
    'น้องหมูท้องว่างมา 3 วันแล้วว แวะมาเติมพลังให้น้องหมูหน่อยเร็ว 🪙✨',
    'คิดถึงเสียงหยอดกระปุกจังเลย 3 วันแล้วนะ แวะมาลูบหัวน้องหมูสักหน่อย 💗',
    'พักไป 3 วันพร้อมลุยต่อหรือยัง? แวะมาอัปเดตกระปุกออมเงินกันเถอะ 🐷🌸',
  ];

  /// Gentle, encouraging re-engagement messages triggered ONLY if the user
  /// hasn't opened Pocket Pig for 7 full days (one-shot, stops afterwards).
  static const List<String> reengagement7DayMessages = <String>[
    'ช่วงนี้ยุ่งอยู่ใช่ไหม? แวะมาออมแค่ 5 บาท 10 บาทก็ยังดีนะ เริ่มใหม่ได้เสมอ 🐷💗',
    'หายไปครบสัปดาห์แล้วนะ ไม่เป็นไรเลยถ้าช่วงนี้เหนื่อย แวะมาหยอดนิดเดียวก็นับว่าเก่งแล้ว ✨',
    '7 วันแล้วที่น้องหมูรออยู่ ค่อยๆ กลับมาออมทีละนิด ไม่ต้องกดดันนะ สู้ๆ 💛',
    'ถึงจะพักไป 1 สัปดาห์ เป้าหมายก็ยังเป็นของเธอเสมอนะ แวะมาเริ่มวันใหม่ด้วยกัน 🐷🌱',
    'เจ้าหมูปัดฝุ่นกระปุกรอไว้ให้แล้วนะ 7 วันแล้ว แวะมาหยอดเหรียญแรกของสัปดาห์กัน 🪙',
    'งานเยอะใช่ไหม? พักหายใจสักแป๊บแล้วแวะมาลูบหัวน้องหมูกับหยอดเหรียญเบาๆ กันนะ 💗',
    'การออมไม่ต้องเป๊ะทุกวัน แค่กลับมาเริ่มใหม่ก็สุดยอดแล้ว น้องหมูรออยู่ตรงนี้นะ 🐷✨',
    'ครบ 7 วันแล้วที่ไม่ได้เจอกัน แวะมาเช็กยอดออมหรือแต่งตัวน้องหมูคลายเครียดกันไหม 🎀',
  ];

  final LocalPiggyStore _localStore;
  final RemotePiggyApiService _remoteApi;
  final bool _enablePlatformPlugins;

  final FlutterLocalNotificationsPlugin _localPlugin =
      FlutterLocalNotificationsPlugin();
  final math.Random _random = math.Random();

  bool _initialized = false;
  bool _fcmAvailable = false;
  String? _fcmToken;
  bool _dailyReminderEnabled = false;
  TimeOfDay _dailyReminderTime = const TimeOfDay(hour: 20, minute: 0);
  bool _reengagementEnabled = true;
  bool _weeklySummaryEnabled = true;
  bool _monthlySummaryEnabled = true;
  bool _onlineNotificationsEnabled = true;

  final List<AppNotificationItem> _inbox = <AppNotificationItem>[];
  final Set<String> _seenOnlineIds = <String>{};
  Timer? _onlinePollTimer;
  StreamSubscription<RemoteMessage>? _fcmSub;

  bool get fcmAvailable => _fcmAvailable;
  String? get fcmToken => _fcmToken;
  bool get dailyReminderEnabled => _dailyReminderEnabled;
  TimeOfDay get dailyReminderTime => _dailyReminderTime;
  bool get reengagementEnabled => _reengagementEnabled;
  bool get weeklySummaryEnabled => _weeklySummaryEnabled;
  bool get monthlySummaryEnabled => _monthlySummaryEnabled;
  bool get onlineNotificationsEnabled => _onlineNotificationsEnabled;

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
  /// SQLite inbox, optional FCM, and refreshes 3d/7d re-engagement timers.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      final prefs = await SharedPreferences.getInstance();
      _dailyReminderEnabled = prefs.getBool(_dailyEnabledKey) ?? false;
      final h = prefs.getInt(_dailyHourKey) ?? 20;
      final m = prefs.getInt(_dailyMinuteKey) ?? 0;
      _dailyReminderTime = TimeOfDay(
        hour: h.clamp(0, 23),
        minute: m.clamp(0, 59),
      );
      _reengagementEnabled = prefs.getBool(_reengageEnabledKey) ?? true;
      _weeklySummaryEnabled = prefs.getBool(_weeklySummaryKey) ?? true;
      _monthlySummaryEnabled = prefs.getBool(_monthlySummaryKey) ?? true;
      _onlineNotificationsEnabled = prefs.getBool(_onlineEnabledKey) ?? true;
    } catch (_) {}

    try {
      final saved = await _localStore.loadNotifications();
      _inbox
        ..clear()
        ..addAll(saved);
      for (final n in saved) {
        if (n.isOnline) _seenOnlineIds.add(n.id);
      }
    } catch (_) {}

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
          if (!_onlineNotificationsEnabled) return;
          final title =
              msg.notification?.title ?? 'แจ้งเตือนออนไลน์จาก Pocket Pig 🐷';
          final body = msg.notification?.body ?? '';
          unawaited(
            recordIncomingNotification(
              id: msg.messageId ??
                  'fcm_${DateTime.now().microsecondsSinceEpoch}',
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

    // Reset 3-day & 7-day inactivity timers whenever the user opens the app
    await refreshReengagementSchedules();
    notifyListeners();
  }

  // =========================================================================
  // RE-ENGAGEMENT (3-DAY & 7-DAY NON-SPAMMING ONE-SHOT NUDGES)
  // =========================================================================

  Future<void> setReengagementEnabled(bool enabled) async {
    _reengagementEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_reengageEnabledKey, enabled);
    } catch (_) {}
    await refreshReengagementSchedules();
    notifyListeners();
  }

  /// Cancels any previous 3-day / 7-day inactivity timers and schedules fresh
  /// one-shot nudges starting from *now* so active users are never nagged.
  Future<void> refreshReengagementSchedules() async {
    if (!_supportsLocalPlugin) return;
    try {
      await _localPlugin.cancel(_reengage3DayId);
      await _localPlugin.cancel(_reengage7DayId);
      if (!_reengagementEnabled) return;

      final now = tz.TZDateTime.now(tz.local);
      final day3 = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 3,
        19,
        0,
      );
      final day7 = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day + 7,
        19,
        0,
      );

      final msg3 =
          reengagement3DayMessages[_random.nextInt(
            reengagement3DayMessages.length,
          )];
      final msg7 =
          reengagement7DayMessages[_random.nextInt(
            reengagement7DayMessages.length,
          )];

      await _localPlugin.zonedSchedule(
        _reengage3DayId,
        'เจ้าหมูคิดถึงแล้วนะ 🐷💗',
        msg3,
        day3,
        _offlineDetails('แจ้งเตือนเมื่อห่างหายจากแอป'),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );

      await _localPlugin.zonedSchedule(
        _reengage7DayId,
        'แวะมาเริ่มออมใหม่ด้วยกันนะ ✨',
        msg7,
        day7,
        _offlineDetails('แจ้งเตือนเมื่อห่างหายจากแอป'),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
  }

  /// Triggers a preview of a 3-day or 7-day re-engagement message immediately.
  Future<void> sendReengagementPreview({required int days}) async {
    final pool =
        days >= 7 ? reengagement7DayMessages : reengagement3DayMessages;
    final body = pool[_random.nextInt(pool.length)];
    await recordIncomingNotification(
      id: 'reengage_${days}d_${DateTime.now().microsecondsSinceEpoch}',
      title: days >= 7 ? 'ไม่ได้เจอกัน 7 วันแล้วนะ ✨' : 'เจ้าหมูคิดถึงแล้วนะ 🐷💗',
      body: body,
      channel: 'reengagement',
      showOsBanner: true,
    );
  }

  // =========================================================================
  // WEEKLY & MONTHLY SAVINGS SUMMARY
  // =========================================================================

  /// Computes a real Weekly Summary sentence from the user's actual deposit
  /// history over the last 7 days vs the prior 7 days.
  String buildWeeklySummaryText(List<PiggyBankJar> jars, [DateTime? now]) {
    final ref = now ?? DateTime.now();
    final startThisWeek = ref.subtract(const Duration(days: 7));
    final startPrevWeek = ref.subtract(const Duration(days: 14));

    var thisWeekTotal = 0;
    var prevWeekTotal = 0;

    for (final jar in jars) {
      for (final DepositRecord r in jar.records) {
        if (!r.isDeposit) continue;
        if (!r.timestamp.isBefore(startThisWeek)) {
          thisWeekTotal += r.amount;
        } else if (!r.timestamp.isBefore(startPrevWeek)) {
          prevWeekTotal += r.amount;
        }
      }
    }

    if (thisWeekTotal <= 0) {
      return 'สัปดาห์นี้ยังไม่ได้เริ่มหยอดกระปุกเลย แวะมาหยอดเหรียญแรกของสัปดาห์กันนะ 🐷💛';
    }
    if (prevWeekTotal <= 0) {
      return 'สัปดาห์นี้คุณออมเงินไปได้ทั้งหมด ${formatBaht(thisWeekTotal)} เริ่มต้นได้เยี่ยมมากเลย! 🎉';
    }

    final diffPct = (((thisWeekTotal - prevWeekTotal) / prevWeekTotal) * 100)
        .round();
    if (diffPct > 0) {
      return 'สัปดาห์นี้คุณออมเงินไปได้ทั้งหมด ${formatBaht(thisWeekTotal)} เพิ่มขึ้นจากสัปดาห์ก่อน $diffPct% ยอดเยี่ยมมาก! 🎉';
    }
    if (diffPct == 0) {
      return 'สัปดาห์นี้คุณออมเงินไปได้ทั้งหมด ${formatBaht(thisWeekTotal)} รักษาวินัยได้สม่ำเสมอสุดๆ ✨';
    }
    return 'สัปดาห์นี้คุณออมเงินไปได้ทั้งหมด ${formatBaht(thisWeekTotal)} สัปดาห์หน้ามาเติมพลังออมไปด้วยกันนะ 🐷💗';
  }

  /// Computes a real Monthly Summary sentence from this calendar month's deposits.
  String buildMonthlySummaryText(List<PiggyBankJar> jars, [DateTime? now]) {
    final ref = now ?? DateTime.now();
    var monthDeposits = 0;
    var monthCount = 0;

    for (final jar in jars) {
      for (final DepositRecord r in jar.records) {
        if (!r.isDeposit) continue;
        if (r.timestamp.year == ref.year && r.timestamp.month == ref.month) {
          monthDeposits += r.amount;
          monthCount++;
        }
      }
    }

    if (monthDeposits <= 0) {
      return 'เดือนนี้ยังไม่ได้หยอดกระปุกเลย มาเริ่มออมกันสักนิดก่อนสิ้นเดือนนะ 🐷✨';
    }
    return 'สรุปเดือนนี้: คุณหยอดกระปุกไป $monthCount ครั้ง รวมทั้งหมด ${formatBaht(monthDeposits)} เก่งมากเลย! 🏆';
  }

  Future<void> setWeeklySummaryEnabled(
    bool enabled, {
    required List<PiggyBankJar> jars,
  }) async {
    _weeklySummaryEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_weeklySummaryKey, enabled);
    } catch (_) {}
    await syncSummarySchedules(jars);
    notifyListeners();
  }

  Future<void> setMonthlySummaryEnabled(
    bool enabled, {
    required List<PiggyBankJar> jars,
  }) async {
    _monthlySummaryEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_monthlySummaryKey, enabled);
    } catch (_) {}
    await syncSummarySchedules(jars);
    notifyListeners();
  }

  /// Schedules/cancels Sunday-night Weekly Summary and End-of-Month Summary.
  Future<void> syncSummarySchedules(List<PiggyBankJar> jars) async {
    if (!_supportsLocalPlugin) return;
    try {
      final now = tz.TZDateTime.now(tz.local);

      if (!_weeklySummaryEnabled) {
        await _localPlugin.cancel(_weeklySummaryId);
      } else {
        // Next Sunday at 20:00
        final daysUntilSunday = (DateTime.sunday - now.weekday) % 7;
        var nextSunday = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day + daysUntilSunday,
          20,
          0,
        );
        if (nextSunday.isBefore(now)) {
          nextSunday = nextSunday.add(const Duration(days: 7));
        }

        await _localPlugin.zonedSchedule(
          _weeklySummaryId,
          'สรุปผลการออมประจำสัปดาห์ 📊🐷',
          buildWeeklySummaryText(jars),
          nextSunday,
          _offlineDetails('สรุปผลการออมรายสัปดาห์'),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }

      if (!_monthlySummaryEnabled) {
        await _localPlugin.cancel(_monthlySummaryId);
      } else {
        // Last day of the current month at 20:00
        final lastDay = DateTime(now.year, now.month + 1, 0).day;
        var monthEnd = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          lastDay,
          20,
          0,
        );
        if (monthEnd.isBefore(now)) {
          final nextLastDay = DateTime(now.year, now.month + 2, 0).day;
          monthEnd = tz.TZDateTime(
            tz.local,
            now.year,
            now.month + 1,
            nextLastDay,
            20,
            0,
          );
        }

        await _localPlugin.zonedSchedule(
          _monthlySummaryId,
          'สรุปผลการออมประจำเดือน 🏆🐷',
          buildMonthlySummaryText(jars),
          monthEnd,
          _offlineDetails('สรุปผลการออมรายเดือน'),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (_) {}
  }

  /// Sends an immediate Weekly or Monthly Summary preview notification.
  Future<void> sendSummaryPreview({
    required bool isMonthly,
    required List<PiggyBankJar> jars,
  }) async {
    await recordIncomingNotification(
      id: 'summary_${isMonthly ? 'm' : 'w'}_${DateTime.now().microsecondsSinceEpoch}',
      title: isMonthly
          ? 'สรุปผลการออมประจำเดือน 🏆🐷'
          : 'สรุปผลการออมประจำสัปดาห์ 📊🐷',
      body: isMonthly
          ? buildMonthlySummaryText(jars)
          : buildWeeklySummaryText(jars),
      channel: 'summary',
      showOsBanner: true,
    );
  }

  // =========================================================================
  // DAILY REMINDER & PER-JAR DEADLINE REMINDERS
  // =========================================================================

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
            _offlineDetails('แจ้งเตือนออมเงินประจำวัน'),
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

  /// Schedules or cancels a per-jar deadline reminder respecting both
  /// `jar.notificationsEnabled` and `jar.deadlineReminderEnabled`.
  Future<void> scheduleJarDeadlineReminder(PiggyBankJar jar) async {
    if (!_supportsLocalPlugin) return;
    final notiId = _deadlineBaseId + (jar.id.hashCode.abs() % 500);
    final deadline = jar.targetDate;

    if (!jar.isActive ||
        !jar.notificationsEnabled ||
        !jar.deadlineReminderEnabled ||
        deadline == null) {
      try {
        await _localPlugin.cancel(notiId);
      } catch (_) {}
      return;
    }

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

      await _localPlugin.zonedSchedule(
        notiId,
        'ใกล้ถึงวันเส้นตายกระปุก "${jar.name}" แล้ว! 🎯',
        'เหลือเวลาอีก 1 วัน รีบมาเติมเป้าหมายให้ครบกันนะ 🐷✨',
        scheduled,
        _offlineDetails('แจ้งเตือนวันเส้นตายกระปุก'),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {}
  }

  // =========================================================================
  // ONLINE NOTIFICATIONS (SERVER PUSH + FCM)
  // =========================================================================

  Future<void> setOnlineNotificationsEnabled(bool enabled) async {
    _onlineNotificationsEnabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_onlineEnabledKey, enabled);
    } catch (_) {}
    if (!enabled) {
      _onlinePollTimer?.cancel();
    }
    notifyListeners();
  }

  Future<void> bindAuthenticatedSession({
    required String baseUrl,
    required String token,
  }) async {
    _onlinePollTimer?.cancel();
    if (!_onlineNotificationsEnabled) return;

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
        if (!_onlineNotificationsEnabled) return;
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

  void unbindSession() {
    _onlinePollTimer?.cancel();
    _onlinePollTimer = null;
  }

  Future<void> syncOnlineNotifications({
    required String baseUrl,
    required String token,
    bool showBannerForNew = true,
  }) async {
    if (!_onlineNotificationsEnabled) return;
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

  Future<void> showOfflineNotification({
    required String title,
    required String body,
    String channel = 'offline',
  }) async {
    await recordIncomingNotification(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      body: body,
      channel: channel,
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

  NotificationDetails _offlineDetails(String description) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _offlineChannelId,
        'Offline Saving Reminders',
        channelDescription: description,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    );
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
        isOnline
            ? const NotificationDetails(
                android: AndroidNotificationDetails(
                  _onlineChannelId,
                  'Online Push Notifications',
                  channelDescription: 'แจ้งเตือนออนไลน์จากเซิร์ฟเวอร์ Pocket Pig',
                  importance: Importance.high,
                  priority: Priority.high,
                ),
                iOS: DarwinNotificationDetails(),
              )
            : _offlineDetails('แจ้งเตือนออมเงินออฟไลน์ในเครื่อง'),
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
