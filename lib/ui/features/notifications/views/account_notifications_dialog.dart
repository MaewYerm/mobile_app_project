import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/services/auth_service.dart';
import '../../../../data/services/notification_service.dart';
import '../../../../domain/models/auth_user.dart';
import '../../../../domain/models/piggy_bank_jar.dart';
import '../../../core/theme/pocket_pig_theme.dart';
import '../../../core/widgets/cozy_dialog_components.dart';
import '../../piggy_bank/view_models/pocket_pig_view_model.dart';

/// Clean, uncluttered 2-tab Notifications Center modal ("แจ้งเตือน"):
/// - Tab 0: **กล่องแจ้งเตือน (Inbox)** showing categorized notification history
/// - Tab 1: **ตั้งค่า (Settings)** thoughtfully grouped into:
///   1. Daily Reminder & Smart Re-engagement (3-day / 7-day non-spamming)
///   2. Weekly & Monthly Savings Summaries (with real live preview)
///   3. Per-Jar Notification & Deadline Reminder toggles
///   4. Online Push toggle + collapsible Demo tester (out of the way!)
class NotificationsDialog extends StatefulWidget {
  const NotificationsDialog({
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
      builder: (BuildContext _) => NotificationsDialog(
        viewModel: viewModel,
        authService: authService,
        notificationService: notificationService,
      ),
    );
  }

  @override
  State<NotificationsDialog> createState() => _NotificationsDialogState();
}

class _NotificationsDialogState extends State<NotificationsDialog> {
  int _selectedTab = 0; // 0 = Inbox, 1 = Settings
  bool _showDemoTools = false;
  bool _sendingOnlineTest = false;
  String? _feedback;

  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m น.';
  }

  String _formatDate(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final mo = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final mi = dt.minute.toString().padLeft(2, '0');
    return '$d/$mo • $h:$mi';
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
          () => _feedback = 'ตั้งเตือนรายวันเวลา ${_formatTime(picked)} แล้ว ✨',
        );
      }
    }
  }

  Future<void> _triggerOnlineTest() async {
    final auth = widget.authService;
    if (!auth.isAuthenticated || auth.user == null) {
      setState(
        () => _feedback = 'กรุณาเข้าสู่ระบบในแท็บ "โปรไฟล์" ก่อนเพื่อทดสอบ Online Push',
      );
      return;
    }

    HapticFeedback.lightImpact();
    setState(() {
      _sendingOnlineTest = true;
      _feedback = null;
    });

    final ok = await widget.notificationService.sendTestOnlineNotification(
      baseUrl: auth.baseUrl,
      token: auth.user!.token,
    );

    if (mounted) {
      setState(() {
        _sendingOnlineTest = false;
        _feedback = ok
            ? 'รับแจ้งเตือน Online จาก Server สำเร็จ! ☁️🔔'
            : 'เชื่อมต่อ Server ไม่ได้ (${auth.baseUrl})';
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
        final noti = widget.notificationService;
        final vm = widget.viewModel;

        return CozyModalShell(
          title: 'การแจ้งเตือน',
          subtitle: _selectedTab == 0
              ? 'ประวัติแจ้งเตือนทั้งหมด ${noti.inbox.length} รายการ'
              : 'เลือกเปิด–ปิดเฉพาะเรื่องที่สำคัญสำหรับคุณ',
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
              // Clean 2-tab pill switcher (Inbox | Settings)
              Row(
                children: <Widget>[
                  Expanded(
                    child: CozySelectPill(
                      pillKey: const Key('noti_tab_inbox'),
                      emoji: '📬',
                      label: 'กล่องแจ้งเตือน',
                      selected: _selectedTab == 0,
                      onTap: () => setState(() => _selectedTab = 0),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: CozySelectPill(
                      pillKey: const Key('noti_tab_settings'),
                      emoji: '⚙️',
                      label: 'ตั้งค่าแจ้งเตือน',
                      selected: _selectedTab == 1,
                      onTap: () => setState(() => _selectedTab = 1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              if (_selectedTab == 0)
                _buildInboxTab(noti)
              else
                _buildSettingsTab(vm, noti),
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

  Widget _buildInboxTab(NotificationService noti) {
    if (noti.inbox.isEmpty) {
      return CozyFormSection(
        title: 'ยังไม่มีแจ้งเตือนใหม่',
        emoji: '🫧',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(
              'เมื่อออมครบเป้าหมาย, ใกล้ถึงเส้นตาย, มีสรุปประจำสัปดาห์ หรือมีแจ้งเตือนจาก Server จะมาแสดงที่นี่อย่างเป็นระเบียบครับ',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: PocketPigColors.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            CozySelectPill(
              emoji: '⚙️',
              label: 'ไปตั้งค่าแจ้งเตือน',
              selected: true,
              onTap: () => setState(() => _selectedTab = 1),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: noti.inbox
          .take(15)
          .map((AppNotificationItem item) {
            final badge = _badgeForChannel(item.channel);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.88),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF6D5E5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badge.bg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            badge.label,
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              color: badge.fg,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          _formatDate(item.createdAt),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: PocketPigColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: PocketPigColors.textPrimary,
                      ),
                    ),
                    if (item.body.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 2),
                      Text(
                        item.body,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          fontWeight: FontWeight.w600,
                          color: PocketPigColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          })
          .toList(growable: false),
    );
  }

  Widget _buildSettingsTab(PocketPigViewModel vm, NotificationService noti) {
    final activeJars = vm.activeJars;
    final weeklyPreview = noti.buildWeeklySummaryText(vm.allJars);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        // 1. Daily Saving & Gentle Re-engagement (3d / 7d)
        CozyFormSection(
          title: 'เตือนออมเงิน & ความคิดถึง',
          emoji: '⏰',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _CozyToggleRow(
                switchKey: const Key('offline_daily_reminder_switch'),
                title: 'เตือนหยอดกระปุกประจำวัน',
                subtitle: noti.dailyReminderEnabled
                    ? 'เตือนทุกวันเวลา ${_formatTime(noti.dailyReminderTime)}'
                    : 'ปิดอยู่ (กดเปิดเพื่อตั้งเวลา)',
                value: noti.dailyReminderEnabled,
                onChanged: (bool v) =>
                    noti.setDailyOfflineReminder(enabled: v),
              ),
              if (noti.dailyReminderEnabled) ...<Widget>[
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerLeft,
                  child: CozySelectPill(
                    pillKey: const Key('offline_reminder_time_button'),
                    emoji: '🕒',
                    label: 'เปลี่ยนเวลา (${_formatTime(noti.dailyReminderTime)})',
                    selected: false,
                    onTap: _pickReminderTime,
                  ),
                ),
              ],
              const Divider(height: 18, color: Color(0xFFFCE2EE)),
              _CozyToggleRow(
                switchKey: const Key('reengagement_switch'),
                title: 'เจ้าหมูคิดถึง (ห่างหาย 3 และ 7 วัน)',
                subtitle: 'ส่งเฉพาะตอนไม่เข้าแอป 3 และ 7 วัน ไม่สแปมทุกวัน',
                value: noti.reengagementEnabled,
                onChanged: (bool v) => noti.setReengagementEnabled(v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 2. Weekly & Monthly Savings Summary
        CozyFormSection(
          title: 'สรุปผลการออม',
          emoji: '📊',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _CozyToggleRow(
                switchKey: const Key('weekly_summary_switch'),
                title: 'สรุปรายสัปดาห์',
                subtitle: 'ทุกคืนวันอาทิตย์ 20:00 น. เทียบกับสัปดาห์ก่อน',
                value: noti.weeklySummaryEnabled,
                onChanged: (bool v) =>
                    noti.setWeeklySummaryEnabled(v, jars: vm.allJars),
              ),
              const Divider(height: 14, color: Color(0xFFFCE2EE)),
              _CozyToggleRow(
                switchKey: const Key('monthly_summary_switch'),
                title: 'สรุปรายเดือน',
                subtitle: 'ส่งคืนวันสิ้นเดือน 20:00 น. รวมยอดออมทั้งเดือน',
                value: noti.monthlySummaryEnabled,
                onChanged: (bool v) =>
                    noti.setMonthlySummaryEnabled(v, jars: vm.allJars),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: PocketPigColors.moneyGreenSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'ตัวอย่างสรุปสัปดาห์นี้: $weeklyPreview',
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: PocketPigColors.moneyGreenDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 3. Per-Jar Notification & Deadline Reminder Toggles
        CozyFormSection(
          title: 'แจ้งเตือนรายกระปุก',
          emoji: '🐷',
          trailing: Text(
            '${activeJars.length} กระปุก',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: PocketPigColors.textMuted,
            ),
          ),
          child: Column(
            children: activeJars
                .map((PiggyBankJar jar) {
                  final hasDeadline = jar.targetDate != null;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(11, 8, 8, 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8FB),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFF6D5E5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Text(
                                jar.categoryEmoji,
                                style: const TextStyle(fontSize: 16),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      jar.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: PocketPigColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      jar.notificationsEnabled
                                          ? 'เปิดแจ้งเตือนกระปุกนี้'
                                          : 'ปิดแจ้งเตือนกระปุกนี้',
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: PocketPigColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch.adaptive(
                                key: Key('jar_noti_switch_${jar.id}'),
                                value: jar.notificationsEnabled,
                                activeTrackColor: PocketPigColors.pinkPrimary,
                                onChanged: (bool val) =>
                                    vm.setJarNotificationsEnabled(jar.id, val),
                              ),
                            ],
                          ),
                          if (hasDeadline && jar.notificationsEnabled) ...<Widget>[
                            const Divider(height: 10, color: Color(0xFFF6D5E5)),
                            Row(
                              children: <Widget>[
                                const SizedBox(width: 24),
                                const Expanded(
                                  child: Text(
                                    '🎯 เตือนก่อนถึงวันเส้นตาย (1 วัน)',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: PocketPigColors.textSecondary,
                                    ),
                                  ),
                                ),
                                Switch.adaptive(
                                  key: Key('jar_deadline_noti_switch_${jar.id}'),
                                  value: jar.deadlineReminderEnabled,
                                  activeTrackColor: PocketPigColors.moneyGreen,
                                  onChanged: (bool val) =>
                                      vm.setJarDeadlineReminderEnabled(
                                        jar.id,
                                        val,
                                      ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                })
                .toList(growable: false),
          ),
        ),
        const SizedBox(height: 10),

        // 4. Online Push Toggle + Collapsible Demo Tester (clean & uncluttered!)
        CozyFormSection(
          title: 'แจ้งเตือนออนไลน์ (Server & FCM)',
          emoji: '☁️',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _CozyToggleRow(
                switchKey: const Key('online_notifications_switch'),
                title: 'รับแจ้งเตือนออนไลน์จาก Server',
                subtitle: noti.fcmAvailable
                    ? 'เชื่อมต่อ Firebase FCM + Server Push'
                    : 'เชื่อมต่อผ่าน Server Push API',
                value: noti.onlineNotificationsEnabled,
                onChanged: (bool v) => noti.setOnlineNotificationsEnabled(v),
              ),
              const SizedBox(height: 8),
              InkWell(
                key: const Key('toggle_demo_noti_tools'),
                borderRadius: BorderRadius.circular(14),
                onTap: () => setState(() => _showDemoTools = !_showDemoTools),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.science_rounded,
                        size: 15,
                        color: PocketPigColors.textMuted,
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'ทดสอบส่งแจ้งเตือน (สำหรับพรีเซนต์ / ทดสอบ)',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: PocketPigColors.textMuted,
                          ),
                        ),
                      ),
                      Icon(
                        _showDemoTools
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        size: 18,
                        color: PocketPigColors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
              if (_showDemoTools) ...<Widget>[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: <Widget>[
                    CozySelectPill(
                      pillKey: const Key('test_offline_notification_button'),
                      emoji: '🔔',
                      label: 'ทดสอบ Offline',
                      selected: false,
                      onTap: () async {
                        await noti.showOfflineNotification(
                          title: 'เตือนออมเงิน (Offline) 🐷💰',
                          body: 'แจ้งเตือนในเครื่องทำงานได้แม้ไม่มีอินเทอร์เน็ต!',
                        );
                        if (mounted) {
                          setState(() => _feedback = 'ส่งแจ้งเตือน Offline แล้ว 🔔');
                        }
                      },
                    ),
                    CozySelectPill(
                      pillKey: const Key('test_reengage_3d_button'),
                      emoji: '💗',
                      label: 'คิดถึง 3 วัน',
                      selected: false,
                      onTap: () async {
                        await noti.sendReengagementPreview(days: 3);
                        if (mounted) {
                          setState(() => _feedback = 'ส่งตัวอย่างข้อความหายไป 3 วันแล้ว 💗');
                        }
                      },
                    ),
                    CozySelectPill(
                      pillKey: const Key('test_reengage_7d_button'),
                      emoji: '✨',
                      label: 'คิดถึง 7 วัน',
                      selected: false,
                      onTap: () async {
                        await noti.sendReengagementPreview(days: 7);
                        if (mounted) {
                          setState(() => _feedback = 'ส่งตัวอย่างข้อความหายไป 7 วันแล้ว ✨');
                        }
                      },
                    ),
                    CozySelectPill(
                      pillKey: const Key('test_weekly_summary_button'),
                      emoji: '📊',
                      label: 'สรุปรายสัปดาห์',
                      selected: false,
                      onTap: () async {
                        await noti.sendSummaryPreview(
                          isMonthly: false,
                          jars: vm.allJars,
                        );
                        if (mounted) {
                          setState(() => _feedback = 'ส่งตัวอย่างสรุปรายสัปดาห์แล้ว 📊');
                        }
                      },
                    ),
                    CozySelectPill(
                      pillKey: const Key('test_online_notification_button'),
                      emoji: '☁️',
                      label: _sendingOnlineTest
                          ? 'กำลังส่ง...'
                          : 'ส่ง Online จาก Server',
                      selected: widget.authService.isAuthenticated,
                      selectedGradient: const <Color>[
                        Color(0xFF7B9CFF),
                        Color(0xFF566CEB),
                      ],
                      onTap: _sendingOnlineTest ? () {} : _triggerOnlineTest,
                    ),
                  ],
                ),
                if (_feedback != null) ...<Widget>[
                  const SizedBox(height: 8),
                  Text(
                    _feedback!,
                    key: const Key('notification_status_feedback'),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: PocketPigColors.pinkDeep,
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  ({String label, Color bg, Color fg}) _badgeForChannel(String channel) {
    return switch (channel) {
      'online' => (
        label: 'ONLINE',
        bg: const Color(0xFFE6EEFF),
        fg: const Color(0xFF2F55C9),
      ),
      'summary' => (
        label: 'สรุปผล',
        bg: const Color(0xFFFFF2DB),
        fg: const Color(0xFF9A6500),
      ),
      'reengagement' => (
        label: 'คิดถึง',
        bg: const Color(0xFFFFE8F3),
        fg: PocketPigColors.pinkDeep,
      ),
      'jar' => (
        label: 'รายกระปุก',
        bg: PocketPigColors.moneyGreenSoft,
        fg: PocketPigColors.moneyGreenDark,
      ),
      _ => (
        label: 'OFFLINE',
        bg: PocketPigColors.moneyGreenSoft,
        fg: PocketPigColors.moneyGreenDark,
      ),
    };
  }
}

class _CozyToggleRow extends StatelessWidget {
  const _CozyToggleRow({
    this.switchKey,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final Key? switchKey;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: PocketPigColors.textPrimary,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: PocketPigColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Switch.adaptive(
          key: switchKey,
          value: value,
          activeTrackColor: PocketPigColors.pinkPrimary,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
