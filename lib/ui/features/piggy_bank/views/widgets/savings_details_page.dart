import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/money_item.dart';
import '../../../../../domain/models/pig_customization.dart';
import '../../../../../domain/models/piggy_bank_jar.dart';
import '../../../../core/theme/pocket_pig_theme.dart';
import '../../../../core/widgets/cozy_dialog_components.dart';
import '../../view_models/pocket_pig_view_model.dart';
import 'floating_money_item.dart';
import 'jar_editor_dialog.dart';

/// Full-page Savings Details tab ("รายละเอียดการออม") crafted in Pocket Pig's
/// Cute & Cozy aesthetic: warm milk-to-blush plush cards, balanced editorial
/// proportions, adorable miniature piggy avatars, glossy candy progress bars,
/// tactile spring pills, and clean filtered Deposit (+) / Withdrawal (-) history.
class SavingsDetailsPage extends StatefulWidget {
  const SavingsDetailsPage({
    super.key,
    required this.viewModel,
    required this.bottomClearance,
    required this.onRequestAddJar,
  });

  final PocketPigViewModel viewModel;
  final double bottomClearance;
  final VoidCallback onRequestAddJar;

  @override
  State<SavingsDetailsPage> createState() => _SavingsDetailsPageState();
}

class _SavingsDetailsPageState extends State<SavingsDetailsPage> {
  static const List<int> _goalPresets = <int>[1000, 10000, 50000, 100000];

  HistoryFilter _historyFilter = HistoryFilter.all;

  String _formatDateTime(DateTime time) {
    final d = time.day.toString().padLeft(2, '0');
    final mo = time.month.toString().padLeft(2, '0');
    final h = time.hour.toString().padLeft(2, '0');
    final mi = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    return '$d/$mo • $h:$mi:$s';
  }

  String _formatShortDate(DateTime time) {
    final d = time.day.toString().padLeft(2, '0');
    final mo = time.month.toString().padLeft(2, '0');
    final h = time.hour.toString().padLeft(2, '0');
    final mi = time.minute.toString().padLeft(2, '0');
    return '$d/$mo $h:$mi';
  }

  String _formatThaiDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final mo = date.month.toString().padLeft(2, '0');
    final y = date.year + 543;
    return '$d/$mo/$y';
  }

  Future<void> _showCustomGoalDialog(
    BuildContext context,
    PiggyBankJar jar,
  ) async {
    final nextGoal = await showDialog<int>(
      context: context,
      builder: (BuildContext _) =>
          _CustomGoalDialog(initialGoal: jar.goalAmount),
    );
    if (nextGoal != null && nextGoal > 0) {
      widget.viewModel.updateJar(jarId: jar.id, goalAmount: nextGoal);
    }
  }

  Future<void> _showEditJarDialog(
    BuildContext context,
    PiggyBankJar jar,
  ) async {
    final result = await JarEditorDialog.show(
      context,
      title: jar.isActive ? 'แก้ไขกระปุกปัจจุบัน' : 'แก้ไขกระปุกที่จัดเก็บแล้ว',
      submitLabel: 'บันทึก',
      initialName: jar.name,
      initialGoal: jar.goalAmount,
      initialCategory: jar.category,
      initialTargetDate: jar.targetDate,
      initialSkin: jar.skin,
      currentBalanceForPreview: jar.totalAmount,
      showSkinPicker: true,
    );
    if (result != null) {
      widget.viewModel.updateJar(
        jarId: jar.id,
        name: result.name,
        goalAmount: result.goalAmount,
        category: result.category,
        targetDate: result.targetDate,
        clearTargetDate: result.clearTargetDate,
        skin: result.skin,
      );
    }
  }

  Future<void> _confirmDeleteJar(BuildContext context, PiggyBankJar jar) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return CozyModalShell(
          title: 'ลบ "${jar.name}" ไหม?',
          subtitle: 'ยืนยันการลบกระปุกออมเงิน',
          headerBadge: const CozyHeaderOrb(
            emoji: '🗑️',
            colors: <Color>[
              Color(0xFFFFD8DE),
              Color(0xFFFF8BA0),
              Color(0xFFE04860),
            ],
          ),
          content: CozyFormSection(
            title: 'รายละเอียดก่อนลบ',
            emoji: '✨',
            child: Text(
              jar.isActive
                  ? 'กระปุกนี้และประวัติภายในจะถูกลบออก แต่ยอดปลดล็อกของตกแต่งจะยังคงอยู่ครบ ✨'
                  : 'กระปุกที่จัดเก็บไปแล้วนี้ (${formatBaht(jar.totalAmount)}) จะถูกลบออกจากประวัติ แต่ยอดปลดล็อกของตกแต่งจะยังคงอยู่ครบ ✨',
              style: const TextStyle(
                fontSize: 13.5,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: PocketPigColors.textPrimary,
              ),
            ),
          ),
          actions: Row(
            children: <Widget>[
              Expanded(
                flex: 2,
                child: CozySecondaryButton(
                  label: 'ยกเลิก',
                  onTap: () => Navigator.of(dialogContext).pop(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: CozyPrimaryButton(
                  buttonKey: const Key('confirm_delete_jar_button'),
                  label: 'ลบกระปุก',
                  gradient: const <Color>[
                    Color(0xFFFF7A86),
                    Color(0xFFE0484D),
                  ],
                  onTap: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ],
          ),
        );
      },
    );
    if (confirmed == true) {
      HapticFeedback.mediumImpact();
      widget.viewModel.deleteJar(jar.id);
    }
  }

  Future<void> _showArchiveAndStartNewDialog(
    BuildContext context,
    PiggyBankJar jar,
  ) async {
    if (jar.isActive && jar.id != widget.viewModel.currentJar.id) {
      widget.viewModel.setActiveJarById(jar.id);
    }
    final result = await JarEditorDialog.show(
      context,
      title: 'เก็บกระปุกนี้ & เริ่มใบใหม่',
      submitLabel: 'เก็บและเริ่มใบใหม่',
      initialName: widget.viewModel.defaultNextJarName,
      initialGoal: jar.goalAmount,
      initialCategory: 'ออมทั่วไป',
      showSkinPicker: false,
      bannerText:
          '${jar.name} (${formatBaht(jar.totalAmount)}) จะถูกบันทึกไว้ใน "กระปุกก่อนหน้า" เพื่อให้ย้อนดู แก้ไข หรือลบได้ภายหลัง และของตกแต่งที่ปลดล็อกแล้วจะยังอยู่ครบ ✨',
    );
    if (result != null) {
      HapticFeedback.mediumImpact();
      widget.viewModel.archiveCurrentAndStartNew(
        nextName: result.name,
        nextGoal: result.goalAmount,
        nextCategory: result.category,
        nextTargetDate: result.targetDate,
      );
    }
  }

  Future<void> _confirmResetAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return CozyModalShell(
          title: 'ล้างข้อมูลกระปุกทั้งหมดไหม?',
          subtitle: 'รีเซ็ตแอปกลับเป็นค่าเริ่มต้น',
          headerBadge: const CozyHeaderOrb(
            emoji: '🫧',
            colors: <Color>[
              Color(0xFFFFE0EC),
              Color(0xFFFF98C0),
              PocketPigColors.pinkDeep,
            ],
          ),
          content: const CozyFormSection(
            title: 'สิ่งที่จะถูกรีเซ็ต',
            emoji: '🫧',
            child: Text(
              'ยอดเงิน กระปุกปัจจุบัน กระปุกก่อนหน้า และของตกแต่งที่ปลดล็อกทั้งหมดจะถูกรีเซ็ตกลับเป็นเริ่มต้น',
              style: TextStyle(
                fontSize: 13.5,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: PocketPigColors.textPrimary,
              ),
            ),
          ),
          actions: Row(
            children: <Widget>[
              Expanded(
                flex: 2,
                child: CozySecondaryButton(
                  label: 'ยกเลิก',
                  onTap: () => Navigator.of(dialogContext).pop(false),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: CozyPrimaryButton(
                  label: 'ล้างทั้งหมด',
                  gradient: const <Color>[
                    PocketPigColors.pinkPrimary,
                    PocketPigColors.pinkDeep,
                  ],
                  onTap: () => Navigator.of(dialogContext).pop(true),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (confirmed == true) {
      widget.viewModel.resetPiggyBank();
    }
  }

  List<DepositRecord> _applyHistoryFilter(List<DepositRecord> records) {
    return switch (_historyFilter) {
      HistoryFilter.all => records,
      HistoryFilter.depositsOnly =>
        records.where((DepositRecord r) => r.isDeposit).toList(growable: false),
      HistoryFilter.withdrawalsOnly => records
          .where((DepositRecord r) => r.isWithdrawal)
          .toList(growable: false),
    };
  }

  @override
  Widget build(BuildContext context) {
    final vm = widget.viewModel;
    return ListenableBuilder(
      listenable: vm,
      builder: (BuildContext context, Widget? child) {
        final activeJars = vm.activeJars;
        final previousJars = vm.previousJars;
        final allJars = vm.allJars;
        final selectedJar = vm.selectedJar;
        final filteredRecords = _applyHistoryFilter(selectedJar.records);
        final canDeleteSelected =
            !selectedJar.isActive || activeJars.length > 1;

        return SingleChildScrollView(
          key: const Key('savings_details_scroll'),
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(0, 10, 0, widget.bottomClearance + 8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 740),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  // 1. Cozy Overview Hero Card (Balance + Unlock Progress + Jar Counts)
                  _LifetimeOverviewCard(
                    lifetimeBalance: vm.lifetimeTotalAmount,
                    unlockProgressTotal: vm.unlockProgressAmount,
                    activeJarsCount: activeJars.length,
                    previousJarsCount: previousJars.length,
                  ),
                  const SizedBox(height: 20),

                  // 2. Cute Piggy Shelf Header + Plush Add Jar Pill
                  _CozySectionHeader(
                    stickerAsset: 'assets/images/sticker_piggy.png',
                    title: 'เลือกดูกระปุกของคุณ',
                    subtitle: 'ปัจจุบัน & คลังกระปุกก่อนหน้า',
                    trailing: _CozyAddJarPill(
                      buttonKey: const Key('savings_add_jar_button'),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        widget.onRequestAddJar();
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 170,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      children: <Widget>[
                        for (final active in activeJars) ...<Widget>[
                          _JarSelectorCard(
                            key: Key('jar_selector_${active.id}'),
                            jar: active,
                            isSelected: selectedJar.id == active.id,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              vm.selectJar(active.id);
                              vm.setActiveJarById(active.id);
                            },
                          ),
                          const SizedBox(width: 12),
                        ],
                        for (final prev in previousJars) ...<Widget>[
                          _JarSelectorCard(
                            key: Key('jar_selector_${prev.id}'),
                            jar: prev,
                            isSelected: selectedJar.id == prev.id,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              vm.selectJar(prev.id);
                            },
                          ),
                          const SizedBox(width: 12),
                        ],
                        if (previousJars.isEmpty)
                          _EmptyPreviousJarHintCard(
                            canArchiveNow: vm.currentJar.records.isNotEmpty,
                            onArchiveTap: vm.currentJar.records.isNotEmpty
                                ? () => _showArchiveAndStartNewDialog(
                                      context,
                                      vm.currentJar,
                                    )
                                : null,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // 3. Selected Jar Hero Showcase Card
                  _SelectedJarHeroCard(
                    key: Key('selected_jar_detail_${selectedJar.id}'),
                    jar: selectedJar,
                    startDateLabel: _formatShortDate(selectedJar.createdAt),
                    completedDateLabel: selectedJar.completedAt != null
                        ? _formatShortDate(selectedJar.completedAt!)
                        : null,
                    targetDateLabel: selectedJar.targetDate != null
                        ? _formatThaiDate(selectedJar.targetDate!)
                        : null,
                    onEdit: () => _showEditJarDialog(context, selectedJar),
                    onDelete: canDeleteSelected
                        ? () => _confirmDeleteJar(context, selectedJar)
                        : null,
                  ),
                  const SizedBox(height: 14),

                  // 4. Money Kind Breakdown Card
                  _MoneyKindBreakdownCard(jar: selectedJar),
                  const SizedBox(height: 14),

                  // 5. Active Jar Goal & Management Controls
                  if (selectedJar.isActive) ...<Widget>[
                    _ActiveJarControlsCard(
                      jar: selectedJar,
                      goalPresets: _goalPresets,
                      onSelectGoal: (int preset) => vm.updateJar(
                        jarId: selectedJar.id,
                        goalAmount: preset,
                      ),
                      onCustomGoal: () =>
                          _showCustomGoalDialog(context, selectedJar),
                      onArchiveAndStartNew: selectedJar.records.isNotEmpty
                          ? () => _showArchiveAndStartNewDialog(
                                context,
                                selectedJar,
                              )
                          : null,
                      onUndoLast: selectedJar.records.isNotEmpty
                          ? () {
                              HapticFeedback.selectionClick();
                              vm.setActiveJarById(selectedJar.id);
                              vm.undoLastDeposit();
                            }
                          : null,
                      onResetAll:
                          (allJars.length > 1 || selectedJar.records.isNotEmpty)
                              ? () => _confirmResetAll(context)
                              : null,
                    ),
                    const SizedBox(height: 20),
                  ] else
                    const SizedBox(height: 6),

                  // 6. Per-Jar Filtered History Section
                  _CozySectionHeader(
                    stickerAsset: 'assets/images/sticker_receipt.png',
                    title: 'ประวัติรายการ • ${selectedJar.name}',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: PocketPigColors.borderSoftPink,
                          width: 1.3,
                        ),
                      ),
                      child: Text(
                        '${filteredRecords.length} รายการ',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: PocketPigColors.pinkDeep,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Redesigned Plush 3-Button Comic Filter Bar
                  LayoutBuilder(
                    builder: (BuildContext context, BoxConstraints box) {
                      final isNarrow = box.maxWidth < 470;
                      return Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: <Color>[
                              Colors.white.withValues(alpha: 0.95),
                              const Color(0xFFFFF3F9),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const <BoxShadow>[
                            BoxShadow(
                              color: Color(0x18D44B86),
                              blurRadius: 16,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              Expanded(
                                child: _FilterPill(
                                  chipKey: const Key('history_filter_all'),
                                  stickerAsset:
                                      'assets/images/sticker_sparkles.png',
                                  label: 'ทั้งหมด',
                                  countBadge: '${selectedJar.records.length}',
                                  isNarrow: isNarrow,
                                  selected: _historyFilter == HistoryFilter.all,
                                  activeGradient: const <Color>[
                                    Color(0xFFFF95C5),
                                    PocketPigColors.pinkPrimary,
                                  ],
                                  lipColor: PocketPigColors.pinkDeep,
                                  activeShadowColor:
                                      PocketPigColors.pinkPrimary,
                                  inactiveBadgeBg: const Color(0xFFFFEDF5),
                                  inactiveBadgeFg: PocketPigColors.pinkDeep,
                                  onTap: () => setState(
                                    () => _historyFilter = HistoryFilter.all,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _FilterPill(
                                  chipKey: const Key('history_filter_deposits'),
                                  stickerAsset:
                                      'assets/images/sticker_deposit.png',
                                  label: 'เฉพาะฝาก',
                                  countBadge: '+${selectedJar.depositCount}',
                                  isNarrow: isNarrow,
                                  selected: _historyFilter ==
                                      HistoryFilter.depositsOnly,
                                  activeGradient: const <Color>[
                                    Color(0xFF56DC9C),
                                    PocketPigColors.moneyGreen,
                                  ],
                                  lipColor: PocketPigColors.moneyGreenDark,
                                  activeShadowColor: PocketPigColors.moneyGreen,
                                  inactiveBadgeBg:
                                      PocketPigColors.moneyGreenSoft,
                                  inactiveBadgeFg:
                                      PocketPigColors.moneyGreenDark,
                                  onTap: () => setState(
                                    () => _historyFilter =
                                        HistoryFilter.depositsOnly,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: _FilterPill(
                                  chipKey:
                                      const Key('history_filter_withdrawals'),
                                  stickerAsset:
                                      'assets/images/sticker_withdraw.png',
                                  label: 'เฉพาะถอน',
                                  countBadge: '-${selectedJar.withdrawalCount}',
                                  isNarrow: isNarrow,
                                  selected: _historyFilter ==
                                      HistoryFilter.withdrawalsOnly,
                                  activeGradient: const <Color>[
                                    Color(0xFFFF8C96),
                                    Color(0xFFE0484D),
                                  ],
                                  lipColor: const Color(0xFFB83238),
                                  activeShadowColor: const Color(0xFFE0484D),
                                  inactiveBadgeBg: const Color(0xFFFFE9E5),
                                  inactiveBadgeFg: const Color(0xFFD93B42),
                                  onTap: () => setState(
                                    () => _historyFilter =
                                        HistoryFilter.withdrawalsOnly,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  if (filteredRecords.isEmpty)
                    _EmptyHistoryCozyCard(filter: _historyFilter)
                  else
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filteredRecords.length,
                      separatorBuilder: (BuildContext _, int _) =>
                          const SizedBox(height: 9),
                      itemBuilder: (BuildContext context, int index) {
                        final record = filteredRecords[index];
                        return TransactionHistoryTile(
                          record: record,
                          timestampLabel: _formatDateTime(record.timestamp),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Reusable playful spring-press wrapper for inviting cozy buttons & cards.
class _CozyTapScale extends StatefulWidget {
  const _CozyTapScale({
    super.key,
    required this.onTap,
    required this.child,
    this.pressedScale = 0.96,
  });

  final VoidCallback? onTap;
  final Widget child;
  final double pressedScale;

  @override
  State<_CozyTapScale> createState() => _CozyTapScaleState();
}

class _CozyTapScaleState extends State<_CozyTapScale> {
  bool _isPressed = false;
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final scale = !enabled
        ? 1.0
        : (_isPressed ? widget.pressedScale : (_isHovered ? 1.02 : 1.0));

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: enabled ? (_) => setState(() => _isHovered = true) : null,
      onExit: enabled ? (_) => setState(() => _isHovered = false) : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _isPressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _isPressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _isPressed = false) : null,
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutBack,
          child: widget.child,
        ),
      ),
    );
  }
}

class _ComicSticker extends StatelessWidget {
  const _ComicSticker({required this.asset, required this.size});

  final String asset;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
    );
  }
}

class _CozySectionHeader extends StatelessWidget {
  const _CozySectionHeader({
    required this.stickerAsset,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String stickerAsset;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFFFFFEF8), Color(0xFFFFEDF6)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white, width: 1.8),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: PocketPigColors.pinkShadow,
                blurRadius: 10,
                offset: Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: _ComicSticker(asset: stickerAsset, size: 26),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.2,
                  color: PocketPigColors.textPrimary,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: PocketPigColors.textSecondary,
                  ),
                ),
            ],
          ),
        ),
        if (trailing != null) ...<Widget>[
          const SizedBox(width: 8),
          trailing!,
        ],
      ],
    );
  }
}

class _CozyAddJarPill extends StatelessWidget {
  const _CozyAddJarPill({required this.buttonKey, required this.onTap});

  final Key buttonKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _CozyTapScale(
      key: buttonKey,
      onTap: onTap,
      pressedScale: 0.94,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFFFF8EC0), PocketPigColors.pinkPrimary],
          ),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.85),
            width: 1.5,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: PocketPigColors.pinkPrimary.withValues(alpha: 0.30),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.add_rounded, size: 16, color: Colors.white),
            SizedBox(width: 4),
            Text(
              'เพิ่มกระปุก',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.chipKey,
    required this.stickerAsset,
    required this.label,
    required this.countBadge,
    required this.isNarrow,
    required this.selected,
    required this.activeGradient,
    required this.lipColor,
    required this.activeShadowColor,
    required this.inactiveBadgeBg,
    required this.inactiveBadgeFg,
    required this.onTap,
  });

  final Key chipKey;
  final String stickerAsset;
  final String label;
  final String countBadge;
  final bool isNarrow;
  final bool selected;
  final List<Color> activeGradient;
  final Color lipColor;
  final Color activeShadowColor;
  final Color inactiveBadgeBg;
  final Color inactiveBadgeFg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final stickerWidget = Container(
      width: isNarrow ? 30 : 34,
      height: isNarrow ? 30 : 34,
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected
            ? const Color(0xFFFFFDF7)
            : PocketPigColors.surfaceTint.withValues(alpha: 0.7),
        border: Border.all(
          color: selected
              ? Colors.white
              : PocketPigColors.borderSoftPink.withValues(alpha: 0.65),
          width: 1.5,
        ),
      ),
      child: _ComicSticker(
        asset: stickerAsset,
        size: isNarrow ? 21 : 24,
      ),
    );

    final badgeWidget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: selected
            ? Colors.white.withValues(alpha: 0.28)
            : inactiveBadgeBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        countBadge,
        maxLines: 1,
        style: TextStyle(
          fontSize: isNarrow ? 11 : 12,
          fontWeight: FontWeight.w900,
          color: selected ? Colors.white : inactiveBadgeFg,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        ),
      ),
    );

    final labelWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: isNarrow ? 12.5 : 14,
        fontWeight: FontWeight.w900,
        letterSpacing: -0.1,
        color: selected ? Colors.white : PocketPigColors.textPrimary,
      ),
    );

    return _CozyTapScale(
      key: chipKey,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      pressedScale: 0.95,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isNarrow ? 6 : 13,
          vertical: isNarrow ? 10 : 12,
        ),
        decoration: BoxDecoration(
          gradient: selected
              ? LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: activeGradient,
                )
              : const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[Color(0xFFFFFFFF), Color(0xFFFFF8FC)],
                ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.90)
                : PocketPigColors.borderSoftPink.withValues(alpha: 0.85),
            width: selected ? 1.8 : 1.3,
          ),
          boxShadow: selected
              ? <BoxShadow>[
                  BoxShadow(
                    color: lipColor.withValues(alpha: 0.40),
                    blurRadius: 0,
                    offset: const Offset(0, 3),
                  ),
                  BoxShadow(
                    color: activeShadowColor.withValues(alpha: 0.30),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ]
              : const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x0DD44B86),
                    blurRadius: 5,
                    offset: Offset(0, 2),
                  ),
                ],
        ),
        child: isNarrow
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      stickerWidget,
                      const SizedBox(width: 5),
                      Flexible(child: badgeWidget),
                    ],
                  ),
                  const SizedBox(height: 6),
                  labelWidget,
                ],
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  stickerWidget,
                  const SizedBox(width: 8),
                  Flexible(child: labelWidget),
                  const SizedBox(width: 7),
                  badgeWidget,
                ],
              ),
      ),
    );
  }
}

class _EmptyHistoryCozyCard extends StatelessWidget {
  const _EmptyHistoryCozyCard({required this.filter});

  final HistoryFilter filter;

  @override
  Widget build(BuildContext context) {
    final isWithdrawals = filter == HistoryFilter.withdrawalsOnly;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.94),
            PocketPigColors.surfaceTint.withValues(alpha: 0.85),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: PocketPigColors.borderSoftPink, width: 1.5),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x14D44B86),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: <Widget>[
          Container(
            width: 60,
            height: 60,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isWithdrawals
                  ? PocketPigColors.moneyGreenSoft
                  : const Color(0xFFFFE9F3),
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: PocketPigColors.pinkShadow,
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: _ComicSticker(
              asset: isWithdrawals
                  ? 'assets/images/sticker_sparkles.png'
                  : 'assets/images/sticker_piggy.png',
              size: 36,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            switch (filter) {
              HistoryFilter.all => 'กระปุกนี้ยังไม่มีรายการออมเงิน',
              HistoryFilter.depositsOnly => 'ยังไม่มีรายการฝากในกระปุกนี้',
              HistoryFilter.withdrawalsOnly =>
                'เยี่ยมมาก! ยังไม่เคยแคะกระปุกนี้เลย 🎉',
            },
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: PocketPigColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isWithdrawals
                ? 'รักษาความตั้งใจออมแบบนี้ต่อไปนะ!'
                : 'กลับไปหน้าหลักแล้วลองกดหยอดเหรียญหรือแบงค์ลงกระปุกดูสิ ✨',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: PocketPigColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Shared transaction tile used in both [SavingsDetailsPage] and [HistorySheet],
/// rendering deposits in cozy green/gold (`+฿XX`) and withdrawals in soft coral
/// (`-฿500`) along with the recorded reason tag and short note.
class TransactionHistoryTile extends StatelessWidget {
  const TransactionHistoryTile({
    super.key,
    required this.record,
    required this.timestampLabel,
  });

  final DepositRecord record;
  final String timestampLabel;

  @override
  Widget build(BuildContext context) {
    final item = record.item;
    final isWithdrawal = record.isWithdrawal;

    final title = isWithdrawal
        ? 'แคะกระปุก ${record.reasonTag ?? 'อื่นๆ'}'
        : switch (item.kind) {
            MoneyKind.coin => 'หยอดเหรียญ ${item.label}',
            MoneyKind.banknote => 'หยอดแบงค์ ${item.label}',
            MoneyKind.cashCheck => 'หยอดเช็คเงินสด ${item.label}',
          };

    final amountBg = isWithdrawal
        ? const Color(0xFFFFE6E2)
        : (item.isCoin
              ? PocketPigColors.coinYellowSoft
              : PocketPigColors.moneyGreenSoft);
    final amountFg = isWithdrawal
        ? const Color(0xFFD93B42)
        : (item.isCoin
              ? PocketPigColors.coinInk
              : PocketPigColors.moneyGreenDark);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isWithdrawal
              ? const <Color>[Color(0xFFFFFAF9), Color(0xFFFFF0EC)]
              : <Color>[
                  Colors.white.withValues(alpha: 0.96),
                  const Color(0xFFFFF8FB),
                ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isWithdrawal
              ? const Color(0xFFFFC7BC)
              : PocketPigColors.borderSoftPink.withValues(alpha: 0.85),
          width: 1.35,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x10D44B86),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 56,
            height: 44,
            decoration: BoxDecoration(
              color: isWithdrawal
                  ? const Color(0xFFFFE2DC)
                  : PocketPigColors.surfaceTint,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white, width: 1.6),
            ),
            alignment: Alignment.center,
            child: isWithdrawal
                ? const Icon(
                    Icons.outbox_rounded,
                    size: 21,
                    color: Color(0xFFD94A3D),
                  )
                : MoneyVisual(
                    item: item,
                    width: item.isCoin ? 32 : 48,
                    height: item.isCoin ? 32 : 28,
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: isWithdrawal
                        ? const Color(0xFF9C2720)
                        : PocketPigColors.textPrimary,
                  ),
                ),
                if (isWithdrawal &&
                    record.note != null &&
                    record.note!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 4, bottom: 2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFEBE6),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Text(
                      'โน้ต: ${record.note}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB5543E),
                      ),
                    ),
                  ),
                const SizedBox(height: 2),
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.schedule_rounded,
                      size: 11.5,
                      color: PocketPigColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      timestampLabel,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: PocketPigColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
            decoration: BoxDecoration(
              color: amountBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: amountFg.withValues(alpha: 0.18),
                width: 1.1,
              ),
            ),
            child: Text(
              isWithdrawal
                  ? '-${formatBaht(record.amount)}'
                  : '+${formatBaht(record.amount)}',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w900,
                color: amountFg,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LifetimeOverviewCard extends StatelessWidget {
  const _LifetimeOverviewCard({
    required this.lifetimeBalance,
    required this.unlockProgressTotal,
    required this.activeJarsCount,
    required this.previousJarsCount,
  });

  final int lifetimeBalance;
  final int unlockProgressTotal;
  final int activeJarsCount;
  final int previousJarsCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFFFFFFF),
            Color(0xFFFFF4F9),
            Color(0xFFFFEAF3),
          ],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white, width: 2.2),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: PocketPigColors.pinkShadow,
            blurRadius: 22,
            offset: Offset(0, 10),
          ),
          BoxShadow(
            color: Color(0x14F26DA4),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[Color(0xFFFFFBF0), Color(0xFFFFE5F1)],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: PocketPigColors.pinkShadow,
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: Image.asset(
                  'assets/images/savings_coin_icon.png',
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'รายละเอียดการออม',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        color: PocketPigColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'แยกยอดคงเหลือกับยอดปลดล็อกของตกแต่งชัดเจน',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: PocketPigColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[Color(0xFFF1FFF7), Color(0xFFD3F8E4)],
                  ),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: Colors.white, width: 1.6),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: PocketPigColors.moneyGreen.withValues(alpha: 0.22),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  'สะสมรวม ${formatBaht(lifetimeBalance)}',
                  key: const Key('lifetime_savings_text'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: PocketPigColors.moneyGreenDark,
                    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Row(
            children: <Widget>[
              Expanded(
                flex: 5,
                child: _MiniOverviewPill(
                  pillKey: const Key('overview_unlock_progress_text'),
                  stickerAsset: 'assets/images/sticker_sparkles.png',
                  label: 'ยอดปลดล็อกของแต่ง',
                  value: formatBaht(unlockProgressTotal),
                  color: PocketPigColors.pinkDeep,
                  tintTop: const Color(0xFFFFFAFC),
                  tintBottom: const Color(0xFFFFEAF4),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                flex: 3,
                child: _MiniOverviewPill(
                  stickerAsset: 'assets/images/sticker_piggy.png',
                  label: 'กำลังออม',
                  value: '$activeJarsCount ใบ',
                  color: PocketPigColors.moneyGreenDark,
                  tintTop: const Color(0xFFF6FFFA),
                  tintBottom: const Color(0xFFE3FAEE),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                flex: 3,
                child: _MiniOverviewPill(
                  stickerAsset: 'assets/images/sticker_receipt.png',
                  label: 'ก่อนหน้า',
                  value: '$previousJarsCount ใบ',
                  color: PocketPigColors.coinInk,
                  tintTop: const Color(0xFFFFFDF6),
                  tintBottom: const Color(0xFFFFF3D4),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniOverviewPill extends StatelessWidget {
  const _MiniOverviewPill({
    this.pillKey,
    required this.stickerAsset,
    required this.label,
    required this.value,
    required this.color,
    required this.tintTop,
    required this.tintBottom,
  });

  final Key? pillKey;
  final String stickerAsset;
  final String label;
  final String value;
  final Color color;
  final Color tintTop;
  final Color tintBottom;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[tintTop, tintBottom],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x10D44B86),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              _ComicSticker(asset: stickerAsset, size: 17),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: PocketPigColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            key: pillKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              color: color,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _JarSelectorCard extends StatelessWidget {
  const _JarSelectorCard({
    super.key,
    required this.jar,
    required this.isSelected,
    required this.onTap,
  });

  final PiggyBankJar jar;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final badgeBg = jar.isActive
        ? PocketPigColors.moneyGreenSoft
        : PocketPigColors.coinYellowSoft;
    final badgeFg = jar.isActive
        ? PocketPigColors.moneyGreenDark
        : PocketPigColors.coinInk;

    return _CozyTapScale(
      onTap: onTap,
      pressedScale: 0.96,
      child: SizedBox(
        width: 194,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isSelected
                  ? <Color>[
                      Colors.white,
                      Color.lerp(Colors.white, jar.skin.swatchLight, 0.28)!,
                    ]
                  : <Color>[
                      Colors.white.withValues(alpha: 0.90),
                      PocketPigColors.surfaceTint.withValues(alpha: 0.78),
                    ],
            ),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: isSelected
                  ? PocketPigColors.pinkPrimary
                  : PocketPigColors.borderSoftPink,
              width: isSelected ? 2.4 : 1.4,
            ),
            boxShadow: isSelected
                ? <BoxShadow>[
                    BoxShadow(
                      color: PocketPigColors.pinkPrimary.withValues(alpha: 0.24),
                      blurRadius: 16,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x10D44B86),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  _CutePiggyAvatar(skin: jar.skin, size: 32),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: badgeFg.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Text(
                          jar.isActive ? 'กำลังออม' : 'ก่อนหน้า',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: badgeFg,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${jar.categoryEmoji} ${jar.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: PocketPigColors.textPrimary,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                jar.category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: PocketPigColors.textMuted,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                formatBaht(jar.totalAmount),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                  color: jar.isGoalReached
                      ? PocketPigColors.moneyGreenDark
                      : PocketPigColors.pinkDeep,
                  fontFeatures: const <FontFeature>[
                    FontFeature.tabularFigures(),
                  ],
                ),
              ),
              const Spacer(),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _CozyCandyProgressBar(
                      progress: jar.progress,
                      height: 7,
                      isGoalReached: jar.isGoalReached,
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    '${(jar.progress * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: PocketPigColors.textSecondary,
                      fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyPreviousJarHintCard extends StatelessWidget {
  const _EmptyPreviousJarHintCard({
    required this.canArchiveNow,
    required this.onArchiveTap,
  });

  final bool canArchiveNow;
  final VoidCallback? onArchiveTap;

  @override
  Widget build(BuildContext context) {
    return _CozyTapScale(
      key: const Key('previous_jars_empty_hint'),
      onTap: onArchiveTap,
      pressedScale: 0.96,
      child: SizedBox(
        width: 222,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Colors.white.withValues(alpha: 0.78),
                PocketPigColors.surfaceTint.withValues(alpha: 0.85),
              ],
            ),
            borderRadius: BorderRadius.circular(25),
            border: Border.all(
              color: PocketPigColors.borderSoftPink,
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: canArchiveNow
                          ? PocketPigColors.moneyGreenSoft
                          : const Color(0xFFFFE5F1),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: Colors.white, width: 1.4),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      canArchiveNow
                          ? Icons.add_circle_outline_rounded
                          : Icons.inventory_2_outlined,
                      size: 16,
                      color: canArchiveNow
                          ? PocketPigColors.moneyGreenDark
                          : PocketPigColors.pinkPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'กระปุกก่อนหน้า (0)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: PocketPigColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                canArchiveNow
                    ? 'กดเพื่อเก็บกระปุกปัจจุบันเข้าคลัง แล้วเริ่มออมกระปุกใบใหม่ได้เลย ✨'
                    : 'เมื่อหยอดเงินและเก็บกระปุกเพื่อเริ่มใบใหม่ กระปุกเดิมจะมาแสดงที่นี่',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.4,
                  fontWeight: FontWeight.w600,
                  color: PocketPigColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectedJarHeroCard extends StatelessWidget {
  const _SelectedJarHeroCard({
    super.key,
    required this.jar,
    required this.startDateLabel,
    required this.completedDateLabel,
    required this.targetDateLabel,
    required this.onEdit,
    required this.onDelete,
  });

  final PiggyBankJar jar;
  final String startDateLabel;
  final String? completedDateLabel;
  final String? targetDateLabel;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final daysLeft = jar.daysRemaining();
    final perDay = jar.requiredSavingsPerDay();
    final skinTint = Color.lerp(Colors.white, jar.skin.swatchLight, 0.22)!;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[Colors.white, skinTint],
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white, width: 2.2),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: PocketPigColors.pinkShadow,
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
          BoxShadow(
            color: Color(0x12D44B86),
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              _CutePiggyAvatar(skin: jar.skin, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      jar.name,
                      key: const Key('selected_jar_name_text'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                        color: PocketPigColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: PocketPigColors.surfaceTint,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: PocketPigColors.borderSoftPink,
                            ),
                          ),
                          child: Text(
                            '${jar.categoryEmoji} ${jar.category}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: PocketPigColors.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          completedDateLabel != null
                              ? 'เก็บ $completedDateLabel'
                              : 'เริ่ม $startDateLabel',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: PocketPigColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              _CozyIconPillButton(
                buttonKey: const Key('edit_jar_button'),
                tooltip: 'แก้ไขกระปุกนี้',
                icon: Icons.edit_rounded,
                iconColor: PocketPigColors.pinkDeep,
                backgroundColor: const Color(0xFFFFEFF6),
                borderColor: PocketPigColors.borderSoftPink,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onEdit();
                },
              ),
              if (onDelete != null) ...<Widget>[
                const SizedBox(width: 7),
                _CozyIconPillButton(
                  buttonKey: const Key('delete_jar_button'),
                  tooltip: 'ลบกระปุกนี้',
                  icon: Icons.delete_outline_rounded,
                  iconColor: const Color(0xFFD94A3D),
                  backgroundColor: const Color(0xFFFFF0EE),
                  borderColor: const Color(0xFFFFCEC5),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onDelete!();
                  },
                ),
              ],
            ],
          ),

          // Target date & required daily savings pill
          if (targetDateLabel != null &&
              daysLeft != null &&
              perDay != null) ...<Widget>[
            const SizedBox(height: 14),
            Container(
              key: const Key('selected_jar_deadline_banner'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: jar.isGoalReached
                      ? const <Color>[Color(0xFFF0FFF7), Color(0xFFDCF8EA)]
                      : const <Color>[Color(0xFFFFF7FB), Color(0xFFFFEAF4)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: jar.isGoalReached
                      ? PocketPigColors.moneyGreen.withValues(alpha: 0.35)
                      : PocketPigColors.borderSoftPink,
                  width: 1.3,
                ),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.event_available_rounded,
                      size: 16,
                      color: jar.isGoalReached
                          ? PocketPigColors.moneyGreenDark
                          : PocketPigColors.pinkDeep,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      jar.isGoalReached
                          ? 'ครบเป้าหมายแล้วก่อนเส้นตาย $targetDateLabel 🎉'
                          : 'เส้นตาย $targetDateLabel (เหลือ $daysLeft วัน) • ต้องออมวันละ ${formatBaht(perDay)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: jar.isGoalReached
                            ? PocketPigColors.moneyGreenDark
                            : PocketPigColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 16),

          // Plush Hero Balance & Goal Showcase
          Container(
            padding: const EdgeInsets.fromLTRB(15, 14, 15, 15),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.84),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: PocketPigColors.borderSoftPink.withValues(alpha: 0.8),
                width: 1.3,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: <Widget>[
                    Text(
                      formatBaht(jar.totalAmount),
                      key: const Key('selected_jar_total_text'),
                      style: const TextStyle(
                        fontSize: 31,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.8,
                        color: PocketPigColors.textPrimary,
                        fontFeatures: <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '/ เป้าหมาย ${formatBaht(jar.goalAmount)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: PocketPigColors.textSecondary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: jar.isGoalReached
                              ? const <Color>[
                                  Color(0xFF4CD495),
                                  PocketPigColors.moneyGreen,
                                ]
                              : const <Color>[
                                  Color(0xFFFF8FC0),
                                  PocketPigColors.pinkPrimary,
                                ],
                        ),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: <BoxShadow>[
                          BoxShadow(
                            color: (jar.isGoalReached
                                    ? PocketPigColors.moneyGreen
                                    : PocketPigColors.pinkPrimary)
                                .withValues(alpha: 0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        '${(jar.progress * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          fontFeatures: <FontFeature>[
                            FontFeature.tabularFigures(),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (jar.totalWithdrawals > 0) ...<Widget>[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: PocketPigColors.surfaceTint,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'ฝากสะสม +${formatBaht(jar.totalDeposits)} • แคะออก -${formatBaht(jar.totalWithdrawals)}',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: PocketPigColors.textSecondary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _CozyCandyProgressBar(
                  progress: jar.progress,
                  height: 13,
                  isGoalReached: jar.isGoalReached,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CozyIconPillButton extends StatelessWidget {
  const _CozyIconPillButton({
    required this.buttonKey,
    required this.tooltip,
    required this.icon,
    required this.iconColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.onTap,
  });

  final Key buttonKey;
  final String tooltip;
  final IconData icon;
  final Color iconColor;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: _CozyTapScale(
        key: buttonKey,
        onTap: onTap,
        pressedScale: 0.90,
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: borderColor, width: 1.4),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: Color(0x12D44B86),
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 19, color: iconColor),
        ),
      ),
    );
  }
}

/// Glossy plump candy progress bar matching Pocket Pig's 3D plush aesthetic.
class _CozyCandyProgressBar extends StatelessWidget {
  const _CozyCandyProgressBar({
    required this.progress,
    required this.height,
    required this.isGoalReached,
  });

  final double progress;
  final double height;
  final bool isGoalReached;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            const ColoredBox(color: Color(0xFFFCE2ED)),
            TweenAnimationBuilder<double>(
              tween: Tween<double>(end: progress),
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              builder: (BuildContext _, double value, Widget? _) {
                final clamped = value.clamp(0.0, 1.0);
                if (clamped <= 0.001) return const SizedBox.shrink();
                return FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: clamped,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: LinearGradient(
                        colors: isGoalReached
                            ? const <Color>[
                                Color(0xFF56DF9E),
                                PocketPigColors.moneyGreen,
                              ]
                            : const <Color>[
                                Color(0xFFFF8DC0),
                                PocketPigColors.pinkPrimary,
                                PocketPigColors.moneyGreen,
                              ],
                      ),
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: Container(
                        height: height * 0.36,
                        margin: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 1.2,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: Colors.white.withValues(alpha: 0.42),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MoneyKindBreakdownCard extends StatelessWidget {
  const _MoneyKindBreakdownCard({required this.jar});

  final PiggyBankJar jar;

  @override
  Widget build(BuildContext context) {
    final totalDep = jar.totalDeposits;
    final coinRatio = totalDep > 0 ? jar.coinTotal / totalDep : 0.0;
    final noteRatio = totalDep > 0 ? jar.banknoteTotal / totalDep : 0.0;
    final checkRatio = totalDep > 0 ? jar.cashCheckTotal / totalDep : 0.0;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.96),
            const Color(0xFFFFF6FA),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x16D44B86),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                padding: const EdgeInsets.all(4.5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 1.6),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x18D44B86),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: const _ComicSticker(
                  asset: 'assets/images/sticker_coin.png',
                  size: 24,
                ),
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'สัดส่วนการฝากในกระปุกนี้',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: PocketPigColors.textPrimary,
                  ),
                ),
              ),
              if (jar.largestDeposit > 0) ...<Widget>[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: PocketPigColors.coinYellowSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: PocketPigColors.coinYellow.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Text(
                    'สูงสุด ${formatBaht(jar.largestDeposit)}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: PocketPigColors.coinInk,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 11,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  totalDep <= 0
                      ? const ColoredBox(color: Color(0xFFFCE2ED))
                      : Row(
                          children: <Widget>[
                            if (coinRatio > 0)
                              Expanded(
                                flex:
                                    (coinRatio * 1000).round().clamp(1, 1000),
                                child: const ColoredBox(
                                  color: PocketPigColors.coinYellow,
                                ),
                              ),
                            if (coinRatio > 0 &&
                                (noteRatio > 0 || checkRatio > 0))
                              const SizedBox(
                                width: 2,
                                child: ColoredBox(color: Colors.white),
                              ),
                            if (noteRatio > 0)
                              Expanded(
                                flex:
                                    (noteRatio * 1000).round().clamp(1, 1000),
                                child: const ColoredBox(
                                  color: PocketPigColors.moneyGreen,
                                ),
                              ),
                            if (noteRatio > 0 && checkRatio > 0)
                              const SizedBox(
                                width: 2,
                                child: ColoredBox(color: Colors.white),
                              ),
                            if (checkRatio > 0)
                              Expanded(
                                flex:
                                    (checkRatio * 1000).round().clamp(1, 1000),
                                child: const ColoredBox(
                                  color: PocketPigColors.pinkPrimary,
                                ),
                              ),
                          ],
                        ),
                  // Soft glossy highlight strip
                  Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      height: 4,
                      color: Colors.white.withValues(alpha: 0.34),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 13),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Expanded(
                  child: _BreakdownStatTile(
                    stickerAsset: 'assets/images/sticker_coin.png',
                    dotColor: PocketPigColors.coinYellow,
                    bgTop: const Color(0xFFFFFEF7),
                    bgBottom: const Color(0xFFFFF4D6),
                    accentText: PocketPigColors.coinInk,
                    label: 'เหรียญ',
                    amount: formatBaht(jar.coinTotal),
                    countLabel: '${jar.coinCount} ครั้ง',
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _BreakdownStatTile(
                    stickerAsset: 'assets/images/sticker_banknote.png',
                    dotColor: PocketPigColors.moneyGreen,
                    bgTop: const Color(0xFFF6FFFA),
                    bgBottom: const Color(0xFFE1F9EC),
                    accentText: PocketPigColors.moneyGreenDark,
                    label: 'แบงค์',
                    amount: formatBaht(jar.banknoteTotal),
                    countLabel: '${jar.banknoteCount} ครั้ง',
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: _BreakdownStatTile(
                    stickerAsset: 'assets/images/sticker_check.png',
                    dotColor: PocketPigColors.pinkPrimary,
                    bgTop: const Color(0xFFFFFAFC),
                    bgBottom: const Color(0xFFFFE7F3),
                    accentText: PocketPigColors.pinkDeep,
                    label: 'เช็คเงินสด (ระบุจำนวนเงิน)',
                    amount: formatBaht(jar.cashCheckTotal),
                    countLabel: '${jar.cashCheckCount} ครั้ง',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BreakdownStatTile extends StatelessWidget {
  const _BreakdownStatTile({
    required this.stickerAsset,
    required this.dotColor,
    required this.bgTop,
    required this.bgBottom,
    required this.accentText,
    required this.label,
    required this.amount,
    required this.countLabel,
  });

  final String stickerAsset;
  final Color dotColor;
  final Color bgTop;
  final Color bgBottom;
  final Color accentText;
  final String label;
  final String amount;
  final String countLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[bgTop, bgBottom],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              _ComicSticker(asset: stickerAsset, size: 20),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: accentText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w900,
              color: PocketPigColors.textPrimary,
              fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 1),
          Text(
            countLabel,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: PocketPigColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveJarControlsCard extends StatelessWidget {
  const _ActiveJarControlsCard({
    required this.jar,
    required this.goalPresets,
    required this.onSelectGoal,
    required this.onCustomGoal,
    required this.onArchiveAndStartNew,
    required this.onUndoLast,
    required this.onResetAll,
  });

  final PiggyBankJar jar;
  final List<int> goalPresets;
  final ValueChanged<int> onSelectGoal;
  final VoidCallback onCustomGoal;
  final VoidCallback? onArchiveAndStartNew;
  final VoidCallback? onUndoLast;
  final VoidCallback? onResetAll;

  @override
  Widget build(BuildContext context) {
    final isCustomGoal = !goalPresets.contains(jar.goalAmount);

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.96),
            const Color(0xFFFFF5FA),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x16D44B86),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3F8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 1.6),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x18D44B86),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: const _ComicSticker(
                  asset: 'assets/images/sticker_target.png',
                  size: 25,
                ),
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Text(
                  'ตั้งค่าเป้าหมายกระปุกปัจจุบัน',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: PocketPigColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final preset in goalPresets)
                CozySelectPill(
                  label: formatBaht(preset),
                  selected: jar.goalAmount == preset,
                  onTap: () => onSelectGoal(preset),
                ),
              CozySelectPill(
                pillKey: const Key('custom_goal_button'),
                emoji: '✏️',
                label: isCustomGoal
                    ? 'กำหนดเอง (${formatBaht(jar.goalAmount)})'
                    : 'กำหนดเอง',
                selected: isCustomGoal,
                selectedGradient: const <Color>[
                  Color(0xFF4CD495),
                  PocketPigColors.moneyGreen,
                ],
                onTap: onCustomGoal,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            height: 1.2,
            color: PocketPigColors.borderSoftPink.withValues(alpha: 0.55),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _CozyActionChipButton(
                buttonKey: const Key('archive_jar_button'),
                icon: Icons.inventory_2_rounded,
                label: 'เก็บกระปุกนี้ & เริ่มใบใหม่',
                isPrimary: true,
                gradient: const <Color>[
                  Color(0xFF4AD492),
                  PocketPigColors.moneyGreen,
                ],
                shadowColor: PocketPigColors.moneyGreen,
                onTap: onArchiveAndStartNew,
              ),
              if (onUndoLast != null)
                _CozyActionChipButton(
                  buttonKey: const Key('undo_deposit_button'),
                  icon: Icons.undo_rounded,
                  label: 'ย้อนกลับ 1 ครั้ง',
                  isPrimary: false,
                  foregroundColor: PocketPigColors.pinkDeep,
                  backgroundColor: const Color(0xFFFFF0F7),
                  borderColor: PocketPigColors.borderSoftPink,
                  onTap: onUndoLast,
                ),
              if (onResetAll != null)
                _CozyActionChipButton(
                  buttonKey: const Key('reset_all_jars_button'),
                  icon: Icons.refresh_rounded,
                  label: 'ล้างทั้งหมด',
                  isPrimary: false,
                  foregroundColor: PocketPigColors.textSecondary,
                  backgroundColor: Colors.white,
                  borderColor: PocketPigColors.borderSoftPink.withValues(
                    alpha: 0.75,
                  ),
                  onTap: onResetAll,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CozyActionChipButton extends StatelessWidget {
  const _CozyActionChipButton({
    required this.buttonKey,
    required this.icon,
    required this.label,
    required this.isPrimary,
    required this.onTap,
    this.gradient,
    this.shadowColor,
    this.foregroundColor,
    this.backgroundColor,
    this.borderColor,
  });

  final Key buttonKey;
  final IconData icon;
  final String label;
  final bool isPrimary;
  final VoidCallback? onTap;
  final List<Color>? gradient;
  final Color? shadowColor;
  final Color? foregroundColor;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final fg = isPrimary
        ? (enabled ? Colors.white : PocketPigColors.textMuted)
        : (foregroundColor ?? PocketPigColors.textPrimary);

    return _CozyTapScale(
      key: buttonKey,
      onTap: onTap,
      pressedScale: 0.95,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled ? 1.0 : 0.55,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          decoration: BoxDecoration(
            gradient: isPrimary && enabled && gradient != null
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradient!,
                  )
                : null,
            color: isPrimary
                ? (enabled ? null : const Color(0xFFF3E4EB))
                : (backgroundColor ?? Colors.white),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isPrimary
                  ? (enabled
                        ? Colors.white.withValues(alpha: 0.75)
                        : PocketPigColors.borderSoftPink)
                  : (borderColor ?? PocketPigColors.borderSoftPink),
              width: 1.5,
            ),
            boxShadow: isPrimary && enabled && shadowColor != null
                ? <BoxShadow>[
                    BoxShadow(
                      color: shadowColor!.withValues(alpha: 0.30),
                      blurRadius: 12,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x10D44B86),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomGoalDialog extends StatefulWidget {
  const _CustomGoalDialog({required this.initialGoal});

  final int initialGoal;

  @override
  State<_CustomGoalDialog> createState() => _CustomGoalDialogState();
}

class _CustomGoalDialogState extends State<_CustomGoalDialog> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialGoal.toString());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final cleaned = _controller.text.replaceAll(RegExp(r'[^0-9]'), '');
    final value = int.tryParse(cleaned) ?? 0;
    if (value <= 0) {
      setState(() => _error = 'กรุณาใส่เป้าหมายมากกว่า ฿0');
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return CozyModalShell(
      title: 'ตั้งเป้าหมายแบบกำหนดเอง',
      subtitle: 'ใส่จำนวนเงินเป้าหมายที่อยากออมให้ถึง',
      headerBadge: const CozyHeaderOrb(
        emoji: '🎯',
        colors: <Color>[
          Color(0xFFD5FDE9),
          Color(0xFF7BE8B4),
          PocketPigColors.moneyGreen,
        ],
      ),
      content: CozyFormSection(
        title: 'เป้าหมายการออม (บาท)',
        emoji: '💰',
        child: CozyTextField(
          fieldKey: const Key('custom_goal_input'),
          controller: _controller,
          autofocus: true,
          prefixText: '฿',
          prefixColor: PocketPigColors.moneyGreenDark,
          accentColor: PocketPigColors.moneyGreen,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          hintText: 'เช่น 3,500',
          errorText: _error,
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _submit(),
        ),
      ),
      actions: Row(
        children: <Widget>[
          Expanded(
            flex: 2,
            child: CozySecondaryButton(
              label: 'ยกเลิก',
              onTap: () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: CozyPrimaryButton(
              buttonKey: const Key('custom_goal_save_button'),
              label: 'ตั้งเป้าหมาย',
              gradient: const <Color>[
                Color(0xFF4CD495),
                PocketPigColors.moneyGreen,
              ],
              onTap: _submit,
            ),
          ),
        ],
      ),
    );
  }
}

/// Adorable miniature glossy piggy-face avatar rendered in the jar's [PigSkin]
/// palette (ears + glossy round face + tiny cute snout + nostrils).
class _CutePiggyAvatar extends StatelessWidget {
  const _CutePiggyAvatar({required this.skin, required this.size});

  final PigSkin skin;
  final double size;

  @override
  Widget build(BuildContext context) {
    final earSize = size * 0.30;
    final snoutW = size * 0.44;
    final snoutH = size * 0.30;
    final eyeSize = size * 0.11;
    final nostrilW = size * 0.068;
    final nostrilH = size * 0.11;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: <Widget>[
          // Cute left & right ears
          Positioned(
            top: 0,
            left: size * 0.08,
            child: Transform.rotate(
              angle: -0.35,
              child: Container(
                width: earSize,
                height: earSize,
                decoration: BoxDecoration(
                  color: skin.swatchMid,
                  borderRadius: BorderRadius.circular(earSize * 0.42),
                  border: Border.all(color: Colors.white, width: 1.4),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: size * 0.08,
            child: Transform.rotate(
              angle: 0.35,
              child: Container(
                width: earSize,
                height: earSize,
                decoration: BoxDecoration(
                  color: skin.swatchMid,
                  borderRadius: BorderRadius.circular(earSize * 0.42),
                  border: Border.all(color: Colors.white, width: 1.4),
                ),
              ),
            ),
          ),
          // Glossy round piggy face orb
          Container(
            width: size * 0.90,
            height: size * 0.90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.32, -0.38),
                colors: <Color>[
                  skin.swatchLight,
                  skin.swatchMid,
                  skin.swatchDark,
                ],
              ),
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: skin.swatchDark.withValues(alpha: 0.25),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                // Tiny glossy eyes
                Positioned(
                  top: size * 0.28,
                  left: size * 0.22,
                  child: Container(
                    width: eyeSize,
                    height: eyeSize,
                    decoration: const BoxDecoration(
                      color: Color(0xFF421A2E),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Positioned(
                  top: size * 0.28,
                  right: size * 0.22,
                  child: Container(
                    width: eyeSize,
                    height: eyeSize,
                    decoration: const BoxDecoration(
                      color: Color(0xFF421A2E),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                // Cute rounded snout with nostrils
                Positioned(
                  bottom: size * 0.16,
                  child: Container(
                    width: snoutW,
                    height: snoutH,
                    decoration: BoxDecoration(
                      color: Color.lerp(skin.swatchLight, Colors.white, 0.35),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: skin.swatchDark.withValues(alpha: 0.35),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Container(
                          width: nostrilW,
                          height: nostrilH,
                          decoration: BoxDecoration(
                            color: const Color(0xFF6B2344),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        SizedBox(width: size * 0.08),
                        Container(
                          width: nostrilW,
                          height: nostrilH,
                          decoration: BoxDecoration(
                            color: const Color(0xFF6B2344),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
