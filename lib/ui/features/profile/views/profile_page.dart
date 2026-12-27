import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/services/auth_service.dart';
import '../../../core/theme/pocket_pig_theme.dart';
import '../../../core/widgets/cozy_dialog_components.dart';
import '../../piggy_bank/view_models/pocket_pig_view_model.dart';

/// Dedicated Profile tab ("โปรไฟล์") living in the floating Liquid Glass
/// bottom navigation bar right next to Wardrobe ("แต่งตัว").
///
/// Displays member identity (or Guest mode CTA), lifetime savings stats,
/// SQLite & Server API sync controls, Server URL configuration, and Logout.
class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.viewModel,
    required this.bottomClearance,
  });

  final PocketPigViewModel viewModel;
  final double bottomClearance;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  Future<void> _showServerUrlDialog(AuthService auth) async {
    final controller = TextEditingController(text: auth.baseUrl);
    final savedUrl = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return CozyModalShell(
          title: 'ตั้งค่า Server API URL',
          subtitle: 'กำหนดที่อยู่เซิร์ฟเวอร์สำหรับซิงก์ข้อมูล',
          headerBadge: const CozyHeaderOrb(
            emoji: '🌐',
            colors: <Color>[
              Color(0xFFD6F0FF),
              Color(0xFF7AC6FF),
              Color(0xFF3A8DDE),
            ],
          ),
          content: CozyFormSection(
            title: 'API Base URL',
            emoji: '🔗',
            child: CozyTextField(
              fieldKey: const Key('profile_server_url_input'),
              controller: controller,
              leadingIcon: Icons.dns_rounded,
              hintText: 'http://10.0.2.2:3000',
            ),
          ),
          actions: Row(
            children: <Widget>[
              Expanded(
                flex: 2,
                child: CozySecondaryButton(
                  label: 'ยกเลิก',
                  onTap: () => Navigator.of(dialogContext).pop(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: CozyPrimaryButton(
                  label: 'บันทึก URL',
                  onTap: () =>
                      Navigator.of(dialogContext).pop(controller.text.trim()),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (savedUrl != null && savedUrl.isNotEmpty) {
      await auth.updateServerUrl(savedUrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    final auth = vm.authService;
    final listenables = <Listenable>[
      vm,
      ?auth,
    ];

    return ListenableBuilder(
      listenable: Listenable.merge(listenables),
      builder: (BuildContext context, Widget? child) {
        final user = auth?.user;
        final isLoggedIn = auth?.isAuthenticated ?? false;

        return SingleChildScrollView(
          key: const Key('profile_page_scroll'),
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(0, 8, 0, widget.bottomClearance),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // 1. Member Hero Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[Color(0xFFFFFDFB), Color(0xFFFFEEF6)],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: PocketPigColors.borderSoftPink,
                    width: 1.4,
                  ),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: PocketPigColors.pinkShadow,
                      blurRadius: 18,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: <Widget>[
                    CozyHeaderOrb(
                      emoji: isLoggedIn ? '🐷' : '🌙',
                      colors: isLoggedIn
                          ? const <Color>[
                              Color(0xFFFFD8E9),
                              Color(0xFFFF96C2),
                              PocketPigColors.pinkPrimary,
                            ]
                          : const <Color>[
                              Color(0xFFFFF4D6),
                              Color(0xFFFFD580),
                              Color(0xFFE09F2D),
                            ],
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            isLoggedIn
                                ? user!.displayName
                                : 'โหมดออฟไลน์ (Guest)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: PocketPigColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isLoggedIn
                                ? '@${user!.username} • ${user.email}'
                                : 'บันทึกข้อมูลใน SQLite บนเครื่องแล้ว',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: PocketPigColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isLoggedIn
                                  ? PocketPigColors.moneyGreenSoft
                                  : const Color(0xFFFFF2DB),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              isLoggedIn
                                  ? 'สมาชิกออนไลน์ • ซิงก์ Server + SQLite'
                                  : 'ออฟไลน์ • เก็บข้อมูลใน SQLite',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: isLoggedIn
                                    ? PocketPigColors.moneyGreenDark
                                    : const Color(0xFF9A6500),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 2. Lifetime Savings Overview Tiles
              Row(
                children: <Widget>[
                  Expanded(
                    child: _ProfileStatTile(
                      emoji: '🐷',
                      label: 'กระปุกทั้งหมด',
                      value: '${vm.allJars.length} ใบ',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ProfileStatTile(
                      emoji: '💰',
                      label: 'ยอดคงเหลือรวม',
                      value: formatBaht(vm.lifetimeTotalAmount),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ProfileStatTile(
                      emoji: '✨',
                      label: 'ปลดล็อกสะสม',
                      value: formatBaht(vm.unlockProgressAmount),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 3. Cloud Sync & Account Management Card
              CozyFormSection(
                title: 'การซิงก์และบัญชีผู้ใช้',
                emoji: '☁️',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (auth != null) ...<Widget>[
                      Row(
                        children: <Widget>[
                          const Icon(
                            Icons.dns_rounded,
                            size: 16,
                            color: PocketPigColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Server: ${auth.baseUrl}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: PocketPigColors.textSecondary,
                              ),
                            ),
                          ),
                          TextButton(
                            key: const Key('profile_server_url_button'),
                            onPressed: () => _showServerUrlDialog(auth),
                            child: const Text(
                              'แก้ไข URL',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: PocketPigColors.pinkDeep,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                    ],
                    if (isLoggedIn) ...<Widget>[
                      CozyPrimaryButton(
                        buttonKey: const Key('sync_now_button'),
                        label: vm.isSyncing
                            ? 'กำลังซิงก์ข้อมูล...'
                            : 'ซิงก์ข้อมูลกับ Server ตอนนี้ ☁️',
                        gradient: const <Color>[
                          Color(0xFF4CD495),
                          PocketPigColors.moneyGreen,
                        ],
                        onTap: () {
                          HapticFeedback.lightImpact();
                          vm.syncWithServer();
                        },
                      ),
                      if (vm.lastSyncMessage != null) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          vm.lastSyncMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: PocketPigColors.moneyGreenDark,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      CozySecondaryButton(
                        buttonKey: const Key('account_logout_button'),
                        label: 'ออกจากระบบ',
                        textColor: const Color(0xFFD63E4A),
                        borderColor: const Color(0xFFFFC5CC),
                        onTap: () async {
                          HapticFeedback.mediumImpact();
                          vm.disconnectRemoteSession();
                          await auth?.logout();
                        },
                      ),
                    ] else ...<Widget>[
                      const Text(
                        'เข้าสู่ระบบหรือสมัครสมาชิกเพื่อสำรองข้อมูลกระปุกบน Server และรับการแจ้งเตือนออนไลน์ข้ามเครื่องได้',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          fontWeight: FontWeight.w600,
                          color: PocketPigColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      CozyPrimaryButton(
                        buttonKey: const Key('account_login_now_button'),
                        label: 'เข้าสู่ระบบ / สมัครสมาชิก 🔑',
                        onTap: () async {
                          HapticFeedback.selectionClick();
                          await auth?.logout();
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 4. Local SQLite Storage Info Card
              const CozyFormSection(
                title: 'ฐานข้อมูลในเครื่อง (SQLite)',
                emoji: '💾',
                child: Text(
                  'ข้อมูลกระปุกทั้งหมด ประวัติฝาก–ถอน ของแต่งตัว และกล่องแจ้งเตือนถูกจัดเก็บในฐานข้อมูล SQLite บนเครื่องโดยอัตโนมัติ ใช้งานได้แม้ออฟไลน์',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                    color: PocketPigColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProfileStatTile extends StatelessWidget {
  const _ProfileStatTile({
    required this.emoji,
    required this.label,
    required this.value,
  });

  final String emoji;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: PocketPigColors.borderSoftPink,
          width: 1.2,
        ),
      ),
      child: Column(
        children: <Widget>[
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: PocketPigColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: PocketPigColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
