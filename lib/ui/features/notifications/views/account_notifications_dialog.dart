import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/services/auth_service.dart';
import '../../../../data/services/notification_service.dart';
import '../../../../domain/models/auth_user.dart';
import '../../../core/theme/pocket_pig_theme.dart';
import '../../../core/widgets/cozy_dialog_components.dart';
import '../../piggy_bank/view_models/pocket_pig_view_model.dart';

/// Cute & Cozy modal combining Member Account / Cloud Sync controls,
/// Offline Notification scheduler, and Online Notification (FCM + Server Push)
/// tester & inbox.
class AccountNotificationsDialog extends StatefulWidget {
  const AccountNotificationsDialog({
    super.key,
    required this.viewModel,
    required this.authService,
    required this.notificationService,
  });

  final PocketPigViewModel viewModel;
  final AuthService authService;
  final NotificationService notificationService;

  static Future<void> show(
    BuildContext context, {
    required PocketPigViewModel viewModel,
    required AuthService authService,
    required NotificationService notificationService,
  }) {
    notificationService.markAllRead();
    return showDialog<void>(
      context: context,
      builder: (BuildContext _) => AccountNotificationsDialog(
        viewModel: viewModel,
        authService: authService,
        notificationService: notificationService,
      ),
    );
  }

  @override
  State<AccountNotificationsDialog> createState() =>
      _AccountNotificationsDialogState();
}

class _AccountNotificationsDialogState
    extends State<AccountNotificationsDialog> {
  String? _statusFeedback;
  bool _sendingOnlineTest = false;

  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m น.';
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: widget.notificationService.dailyReminderTime,
    );
    if (picked != null) {
      await widget.notificationService.setDailyOfflineReminder(
        enabled: true,
        time: picked,
      );
      if (mounted) {
        setState(
          () => _statusFeedback =
              'ตั้งเตือนออมเงิน Offline ทุกวันเวลา ${_formatTime(picked)} แล้ว ✨',
        );
      }
    }
  }

  Future<void> _triggerOfflineTest() async {
    HapticFeedback.lightImpact();
    await widget.notificationService.showOfflineNotification(
      title: 'เตือนออมเงิน (Offline) 🐷💰',
      body: 'การแจ้งเตือนแบบออฟไลน์ทำงานได้แม้ไม่มีอินเทอร์เน็ต!',
    );
    if (mounted) {
      setState(() => _statusFeedback = 'ส่งแจ้งเตือน Offline สำเร็จ! 🔔');
    }
  }

  Future<void> _triggerOnlineTest() async {
    final auth = widget.authService;
    if (!auth.isAuthenticated || auth.user == null) {
      setState(
        () => _statusFeedback = 'กรุณาเข้าสู่ระบบสมาชิกก่อนเพื่อทดสอบ Online Notification',
      );
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _sendingOnlineTest = true;
      _statusFeedback = null;
    });

    final ok = await widget.notificationService.sendTestOnlineNotification(
      baseUrl: auth.baseUrl,
      token: auth.user!.token,
    );

    if (mounted) {
      setState(() {
        _sendingOnlineTest = false;
        _statusFeedback = ok
            ? 'รับแจ้งเตือน Online จาก Server สำเร็จ! ☁️🔔'
            : 'ส่งไม่สำเร็จ กรุณาตรวจสอบว่าเปิด API Server อยู่ (${auth.baseUrl})';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[
        widget.viewModel,
        widget.authService,
        widget.notificationService,
      ]),
      builder: (BuildContext context, Widget? child) {
        final auth = widget.authService;
        final noti = widget.notificationService;
        final vm = widget.viewModel;
        final user = auth.user;

        return CozyModalShell(
          title: 'บัญชี & การแจ้งเตือน',
          subtitle: user != null
              ? '${user.displayName} (@${user.username})'
              : 'โหมดออฟไลน์ (Guest • SQLite)',
          headerBadge: const CozyHeaderOrb(
            emoji: '🔔',
            colors: <Color>[
              Color(0xFFFFE5F1),
              Color(0xFFFF9BC7),
              PocketPigColors.pinkPrimary,
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // 1. Account & Sync Section
              CozyFormSection(
                title: 'บัญชีสมาชิก & การซิงก์',
                emoji: '👤',
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: user != null
                        ? PocketPigColors.moneyGreenSoft
                        : const Color(0xFFFFF2DB),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    user != null ? 'ออนไลน์ • SQLite' : 'ออฟไลน์ • SQLite',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: user != null
                          ? PocketPigColors.moneyGreenDark
                          : const Color(0xFF9A6500),
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (user != null) ...<Widget>[
                      Text(
                        '${user.displayName} • ${user.email}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: PocketPigColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: CozySelectPill(
                              pillKey: const Key('sync_now_button'),
                              emoji: '☁️',
                              label: vm.isSyncing
                                  ? 'กำลังซิงก์...'
                                  : 'ซิงก์ Server ตอนนี้',
                              selected: true,
                              selectedGradient: const <Color>[
                                Color(0xFF4CD495),
                                PocketPigColors.moneyGreen,
                              ],
                              onTap: () => vm.syncWithServer(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          CozySelectPill(
                            pillKey: const Key('account_logout_button'),
                            emoji: '🚪',
                            label: 'ออกจากระบบ',
                            selected: false,
                            onTap: () async {
                              Navigator.of(context).pop();
                              vm.disconnectRemoteSession();
                              await auth.logout();
                            },
                          ),
                        ],
                      ),
                    ] else ...<Widget>[
                      const Text(
                        'ข้อมูลกระปุกทั้งหมดถูกบันทึกใน SQLite ในเครื่องแล้ว สามารถเข้าสู่ระบบเพื่อซิงก์ขึ้น Server และรับ Online Notification ได้',
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: PocketPigColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      CozySelectPill(
                        pillKey: const Key('account_login_now_button'),
                        emoji: '🔑',
                        label: 'ไปหน้าเข้าสู่ระบบ / สมัครสมาชิก',
                        selected: true,
                        onTap: () async {
                          Navigator.of(context).pop();
                          await auth.logout();
                        },
                      ),
                    ],
                    if (vm.lastSyncMessage != null) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        vm.lastSyncMessage!,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: PocketPigColors.moneyGreenDark,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. Offline Notification Section
              CozyFormSection(
                title: 'Offline Notification (เตือนในเครื่อง)',
                emoji: '⏰',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Expanded(
                          child: Text(
                            'เตือนหยอดกระปุกประจำวัน',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: PocketPigColors.textPrimary,
                            ),
                          ),
                        ),
                        Switch.adaptive(
                          key: const Key('offline_daily_reminder_switch'),
                          value: noti.dailyReminderEnabled,
                          activeTrackColor: PocketPigColors.pinkPrimary,
                          onChanged: (bool val) {
                            noti.setDailyOfflineReminder(enabled: val);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        CozySelectPill(
                          pillKey: const Key('offline_reminder_time_button'),
                          emoji: '🕒',
                          label: 'เวลา ${_formatTime(noti.dailyReminderTime)}',
                          selected: noti.dailyReminderEnabled,
                          onTap: _pickReminderTime,
                        ),
                        CozySelectPill(
                          pillKey: const Key('test_offline_notification_button'),
                          emoji: '🔔',
                          label: 'ทดสอบ Offline',
                          selected: false,
                          onTap: _triggerOfflineTest,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3. Online Notification Section (Server Push + FCM)
              CozyFormSection(
                title: 'Online Notification (Server & FCM)',
                emoji: '☁️',
                trailing: Text(
                  noti.fcmAvailable ? 'FCM + Server' : 'Server Push',
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: PocketPigColors.pinkDeep,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    CozySelectPill(
                      pillKey: const Key('test_online_notification_button'),
                      emoji: '📡',
                      label: _sendingOnlineTest
                          ? 'กำลังส่งจาก Server...'
                          : 'ทดสอบส่งแจ้งเตือน Online จาก Server',
                      selected: user != null,
                      selectedGradient: const <Color>[
                        Color(0xFF7B9CFF),
                        Color(0xFF566CEB),
                      ],
                      onTap: _sendingOnlineTest ? () {} : _triggerOnlineTest,
                    ),
                    if (_statusFeedback != null) ...<Widget>[
                      const SizedBox(height: 8),
                      Text(
                        _statusFeedback!,
                        key: const Key('notification_status_feedback'),
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: PocketPigColors.pinkDeep,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    const Text(
                      'กล่องแจ้งเตือนล่าสุด',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: PocketPigColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (noti.inbox.isEmpty)
                      const Text(
                        'ยังไม่มีประวัติการแจ้งเตือน ลองกดปุ่มทดสอบด้านบนได้เลย ✨',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: PocketPigColors.textMuted,
                        ),
                      )
                    else
                      ...noti.inbox.take(5).map(
                            (AppNotificationItem item) => Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF8FB),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFF6D5E5),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Row(
                                      children: <Widget>[
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: item.isOnline
                                                ? const Color(0xFFE6EEFF)
                                                : const Color(0xFFE8FAF0),
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            item.isOnline ? 'ONLINE' : 'OFFLINE',
                                            style: TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w900,
                                              color: item.isOnline
                                                  ? const Color(0xFF2F55C9)
                                                  : PocketPigColors
                                                      .moneyGreenDark,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            item.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color:
                                                  PocketPigColors.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (item.body.isNotEmpty) ...<Widget>[
                                      const SizedBox(height: 3),
                                      Text(
                                        item.body,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: PocketPigColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                  ],
                ),
              ),
            ],
          ),
          actions: CozyPrimaryButton(
            label: 'ปิดหน้าต่าง',
            onTap: () => Navigator.of(context).pop(),
          ),
        );
      },
    );
  }
}
