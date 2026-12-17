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

/// Full-page Savings Details tab ("รายละเอียดการออม") showing separated
/// balance vs unlock progress, all active & archived jars selectable one by
/// one, custom goals, edit/delete for archived jars, category + target-date
/// daily savings calculations, and filtered Deposit (+) / Withdrawal (-) history.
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

  Future<void> _showCustomGoalDialog(BuildContext context, PiggyBankJar jar) async {
    final nextGoal = await showDialog<int>(
      context: context,
      builder: (BuildContext _) => _CustomGoalDialog(initialGoal: jar.goalAmount),
    );
    if (nextGoal != null && nextGoal > 0) {
      widget.viewModel.updateJar(jarId: jar.id, goalAmount: nextGoal);
    }
  }

  Future<void> _showEditJarDialog(BuildContext context, PiggyBankJar jar) async {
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
    // Focus this jar if archiving from Savings Details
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
          padding: EdgeInsets.fromLTRB(0, 8, 0, widget.bottomClearance),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // 1. Overview card separating Remaining Balance vs Wardrobe Unlock Progress
              _LifetimeOverviewCard(
                lifetimeBalance: vm.lifetimeTotalAmount,
                unlockProgressTotal: vm.unlockProgressAmount,
                activeJarsCount: activeJars.length,
                previousJarsCount: previousJars.length,
              ),
              const SizedBox(height: 16),

              // 2. Selectable Piggy Bank Shelf (All Active Jars + All Previous Jars)
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'เลือกดูกระปุก (ปัจจุบัน & ก่อนหน้า)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: PocketPigColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    key: const Key('savings_add_jar_button'),
                    style: TextButton.styleFrom(
                      foregroundColor: PocketPigColors.pinkDeep,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: widget.onRequestAddJar,
                    icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
                    label: const Text(
                      'เพิ่มกระปุก',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 152,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  children: <Widget>[
                    // All simultaneous Active Jars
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
                      const SizedBox(width: 10),
                    ],

                    // All Archived Previous Jars (individually selectable, editable, deletable)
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
                      const SizedBox(width: 10),
                    ],

                    if (previousJars.isEmpty)
                      _EmptyPreviousJarHintCard(
                        canArchiveNow: vm.currentJar.records.isNotEmpty,
                        onArchiveTap: vm.currentJar.records.isNotEmpty
                            ? () =>
                                  _showArchiveAndStartNewDialog(
                                    context,
                                    vm.currentJar,
                                  )
                            : null,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. Detailed Card for the Currently Selected Jar (with Category, Deadline, Edit & Delete!)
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
              const SizedBox(height: 12),

              // 4. Breakdown by Money Kind + Withdrawals Summary
              _MoneyKindBreakdownCard(jar: selectedJar),
              const SizedBox(height: 12),

              // 5. Active Jar Controls (Preset + Custom Goal, Archive, Undo, Reset)
              if (selectedJar.isActive) ...<Widget>[
                _ActiveJarControlsCard(
                  jar: selectedJar,
                  goalPresets: _goalPresets,
                  onSelectGoal: (int preset) =>
                      vm.updateJar(jarId: selectedJar.id, goalAmount: preset),
                  onCustomGoal: () =>
                      _showCustomGoalDialog(context, selectedJar),
                  onArchiveAndStartNew: selectedJar.records.isNotEmpty
                      ? () =>
                            _showArchiveAndStartNewDialog(context, selectedJar)
                      : null,
                  onUndoLast: selectedJar.records.isNotEmpty
                      ? () {
                          vm.setActiveJarById(selectedJar.id);
                          vm.undoLastDeposit();
                        }
                      : null,
                  onResetAll:
                      (allJars.length > 1 || selectedJar.records.isNotEmpty)
                          ? () => _confirmResetAll(context)
                          : null,
                ),
                const SizedBox(height: 14),
              ],

              // 6. Per-Jar Deposit (+) / Withdrawal (-) Filtered History
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'ประวัติรายการ • ${selectedJar.name}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: PocketPigColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: PocketPigColors.surfaceTint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${filteredRecords.length} รายการ',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: PocketPigColors.pinkDeep,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Filter chips: ทั้งหมด / เฉพาะฝาก / เฉพาะถอน
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: <Widget>[
                  _FilterPill(
                    chipKey: const Key('history_filter_all'),
                    label: 'ทั้งหมด (${selectedJar.records.length})',
                    selected: _historyFilter == HistoryFilter.all,
                    activeColor: PocketPigColors.pinkPrimary,
                    onTap: () =>
                        setState(() => _historyFilter = HistoryFilter.all),
                  ),
                  _FilterPill(
                    chipKey: const Key('history_filter_deposits'),
                    label: 'เฉพาะฝาก (+${selectedJar.depositCount})',
                    selected: _historyFilter == HistoryFilter.depositsOnly,
                    activeColor: PocketPigColors.moneyGreen,
                    onTap: () => setState(
                      () => _historyFilter = HistoryFilter.depositsOnly,
                    ),
                  ),
                  _FilterPill(
                    chipKey: const Key('history_filter_withdrawals'),
                    label: 'เฉพาะถอน (-${selectedJar.withdrawalCount})',
                    selected: _historyFilter == HistoryFilter.withdrawalsOnly,
                    activeColor: const Color(0xFFE0484D),
                    onTap: () => setState(
                      () => _historyFilter = HistoryFilter.withdrawalsOnly,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              if (filteredRecords.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 26,
                  ),
                  decoration: BoxDecoration(
                    color: PocketPigColors.surfaceGlass,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: PocketPigColors.borderSoftPink,
                      width: 1.3,
                    ),
                  ),
                  child: Column(
                    children: <Widget>[
                      Icon(
                        _historyFilter == HistoryFilter.withdrawalsOnly
                            ? Icons.check_circle_outline_rounded
                            : Icons.savings_outlined,
                        size: 34,
                        color: _historyFilter == HistoryFilter.withdrawalsOnly
                            ? PocketPigColors.moneyGreen
                            : PocketPigColors.pinkPrimary,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        switch (_historyFilter) {
                          HistoryFilter.all => 'กระปุกนี้ยังไม่มีรายการออมเงิน',
                          HistoryFilter.depositsOnly =>
                            'ยังไม่มีรายการฝากในกระปุกนี้',
                          HistoryFilter.withdrawalsOnly =>
                            'เยี่ยมมาก! ยังไม่เคยแคะกระปุกนี้เลย 🎉',
                        },
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: PocketPigColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredRecords.length,
                  separatorBuilder: (BuildContext _, int _) =>
                      const SizedBox(height: 8),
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
        );
      },
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.chipKey,
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  final Key chipKey;
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      key: chipKey,
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: activeColor,
      backgroundColor: PocketPigColors.surfaceGlass,
      labelStyle: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: selected ? Colors.white : PocketPigColors.textPrimary,
      ),
      side: BorderSide(
        color: selected ? activeColor : PocketPigColors.borderSoftPink,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    );
  }
}

/// Shared transaction tile used in both [SavingsDetailsPage] and [HistorySheet],
/// rendering deposits in green/gold (`+฿XX`) and withdrawals in red/orange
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isWithdrawal
            ? const Color(0xFFFFF5F3)
            : PocketPigColors.surfaceGlass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isWithdrawal
              ? const Color(0xFFFFC4B8)
              : PocketPigColors.borderSoftPink.withValues(alpha: 0.78),
        ),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 58,
            height: 36,
            child: Center(
              child: isWithdrawal
                  ? Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE2DC),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.outbox_rounded,
                        size: 20,
                        color: Color(0xFFD94A3D),
                      ),
                    )
                  : MoneyVisual(
                      item: item,
                      width: item.isCoin ? 34 : 56,
                      height: item.isCoin ? 34 : 32,
                    ),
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
                    fontWeight: FontWeight.w800,
                    color: isWithdrawal
                        ? const Color(0xFF9C2720)
                        : PocketPigColors.textPrimary,
                  ),
                ),
                if (isWithdrawal &&
                    record.note != null &&
                    record.note!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'โน้ต: ${record.note}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFB5543E),
                      ),
                    ),
                  ),
                Text(
                  timestampLabel,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: PocketPigColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            isWithdrawal
                ? '-${formatBaht(record.amount)}'
                : '+${formatBaht(record.amount)}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: isWithdrawal
                  ? const Color(0xFFE0484D)
                  : (item.isCoin
                        ? PocketPigColors.coinInk
                        : PocketPigColors.moneyGreen),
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Colors.white.withValues(alpha: 0.94),
            PocketPigColors.surfaceTint,
          ],
        ),
        borderRadius: BorderRadius.circular(26),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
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
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: PocketPigColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: PocketPigColors.moneyGreenSoft,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: PocketPigColors.moneyGreen.withValues(alpha: 0.30),
                  ),
                ),
                child: Text(
                  'สะสมรวม ${formatBaht(lifetimeBalance)}',
                  key: const Key('lifetime_savings_text'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: PocketPigColors.moneyGreenDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _MiniOverviewPill(
                  pillKey: const Key('overview_unlock_progress_text'),
                  label: 'ยอดปลดล็อกของแต่ง',
                  value: formatBaht(unlockProgressTotal),
                  color: PocketPigColors.pinkDeep,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniOverviewPill(
                  label: 'กำลังออม',
                  value: '$activeJarsCount ใบ',
                  color: PocketPigColors.moneyGreenDark,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniOverviewPill(
                  label: 'ก่อนหน้า',
                  value: '$previousJarsCount ใบ',
                  color: PocketPigColors.textSecondary,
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
    required this.label,
    required this.value,
    required this.color,
  });

  final Key? pillKey;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: PocketPigColors.borderSoftPink.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: PocketPigColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            key: pillKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: color,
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

    return SizedBox(
      width: 184,
      child: Material(
        color: isSelected
            ? Colors.white
            : PocketPigColors.surfaceGlass.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: isSelected
                    ? PocketPigColors.pinkPrimary
                    : PocketPigColors.borderSoftPink,
                width: isSelected ? 2.2 : 1.3,
              ),
              boxShadow: isSelected
                  ? const <BoxShadow>[
                      BoxShadow(
                        color: PocketPigColors.pinkShadow,
                        blurRadius: 14,
                        offset: Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    _PigSkinDot(skin: jar.skin, size: 22),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(999),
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
                const SizedBox(height: 5),
                Text(
                  '${jar.categoryEmoji} ${jar.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: PocketPigColors.textPrimary,
                  ),
                ),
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
                const SizedBox(height: 2),
                Text(
                  formatBaht(jar.totalAmount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: jar.isGoalReached
                        ? PocketPigColors.moneyGreenDark
                        : PocketPigColors.pinkDeep,
                  ),
                ),
                const Spacer(),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: jar.progress,
                          minHeight: 5,
                          backgroundColor: const Color(0xFFFCE2ED),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            jar.isGoalReached
                                ? PocketPigColors.moneyGreen
                                : PocketPigColors.pinkPrimary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${(jar.progress * 100).round()}%',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: PocketPigColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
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
    return SizedBox(
      width: 214,
      child: Material(
        color: PocketPigColors.surfaceTint.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          key: const Key('previous_jars_empty_hint'),
          borderRadius: BorderRadius.circular(22),
          onTap: onArchiveTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: PocketPigColors.borderSoftPink,
                width: 1.3,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      canArchiveNow
                          ? Icons.add_circle_outline_rounded
                          : Icons.inventory_2_outlined,
                      size: 18,
                      color: PocketPigColors.pinkPrimary,
                    ),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        'กระปุกก่อนหน้า (0)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: PocketPigColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  canArchiveNow
                      ? 'กดเพื่อเก็บกระปุกปัจจุบันเข้าคลัง แล้วเริ่มออมกระปุกใบใหม่ได้เลย'
                      : 'เมื่อหยอดเงินและเก็บกระปุกเพื่อเริ่มใบใหม่ กระปุกเดิมจะมาแสดงที่นี่',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: PocketPigColors.textSecondary,
                  ),
                ),
              ],
            ),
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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PocketPigColors.surfaceGlass,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: PocketPigColors.borderSoftPink,
          width: 1.4,
        ),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: PocketPigColors.pinkShadow,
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
              _PigSkinDot(skin: jar.skin, size: 36),
              const SizedBox(width: 10),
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
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        color: PocketPigColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${jar.categoryEmoji} ${jar.category} • ${completedDateLabel != null ? 'เก็บ $completedDateLabel' : 'เริ่ม $startDateLabel'}',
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
              const SizedBox(width: 4),
              // Edit jar button (works for BOTH active and archived jars!)
              IconButton(
                key: const Key('edit_jar_button'),
                tooltip: 'แก้ไขกระปุกนี้',
                visualDensity: VisualDensity.compact,
                onPressed: onEdit,
                icon: const Icon(
                  Icons.edit_rounded,
                  size: 19,
                  color: PocketPigColors.pinkDeep,
                ),
              ),
              // Delete jar button (always available for archived jars & extra active jars)
              if (onDelete != null)
                IconButton(
                  key: const Key('delete_jar_button'),
                  tooltip: 'ลบกระปุกนี้',
                  visualDensity: VisualDensity.compact,
                  onPressed: onDelete,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: Color(0xFFD94A3D),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Target date & required daily savings pill
          if (targetDateLabel != null &&
              daysLeft != null &&
              perDay != null) ...<Widget>[
            Container(
              key: const Key('selected_jar_deadline_banner'),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: jar.isGoalReached
                    ? PocketPigColors.moneyGreenSoft
                    : PocketPigColors.surfaceTint,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: jar.isGoalReached
                      ? PocketPigColors.moneyGreen.withValues(alpha: 0.35)
                      : PocketPigColors.borderSoftPink,
                ),
              ),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.event_available_rounded,
                    size: 16,
                    color: jar.isGoalReached
                        ? PocketPigColors.moneyGreenDark
                        : PocketPigColors.pinkDeep,
                  ),
                  const SizedBox(width: 7),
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
            const SizedBox(height: 12),
          ],

          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              Text(
                formatBaht(jar.totalAmount),
                key: const Key('selected_jar_total_text'),
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                  color: PocketPigColors.textPrimary,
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
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: jar.isGoalReached
                      ? PocketPigColors.moneyGreenSoft
                      : PocketPigColors.surfaceTint,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${(jar.progress * 100).round()}%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: jar.isGoalReached
                        ? PocketPigColors.moneyGreenDark
                        : PocketPigColors.pinkDeep,
                  ),
                ),
              ),
            ],
          ),
          if (jar.totalWithdrawals > 0) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              'ฝากสะสม +${formatBaht(jar.totalDeposits)} • แคะออก -${formatBaht(jar.totalWithdrawals)}',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: PocketPigColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 10,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  const ColoredBox(color: Color(0xFFFCE2ED)),
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: jar.progress),
                    duration: const Duration(milliseconds: 380),
                    curve: Curves.easeOutCubic,
                    builder: (BuildContext _, double value, Widget? _) {
                      return FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: value.clamp(0.0, 1.0),
                        child: const DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: <Color>[
                                PocketPigColors.pinkPrimary,
                                PocketPigColors.moneyGreen,
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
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
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: PocketPigColors.surfaceGlass,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: PocketPigColors.borderSoftPink,
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'สัดส่วนการฝากในกระปุกนี้',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: PocketPigColors.textPrimary,
                  ),
                ),
              ),
              if (jar.largestDeposit > 0) ...<Widget>[
                const SizedBox(width: 8),
                Text(
                  'สูงสุด ${formatBaht(jar.largestDeposit)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: PocketPigColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 8,
              child: totalDep <= 0
                  ? const ColoredBox(color: Color(0xFFFCE2ED))
                  : Row(
                      children: <Widget>[
                        if (coinRatio > 0)
                          Expanded(
                            flex: (coinRatio * 1000).round().clamp(1, 1000),
                            child: const ColoredBox(
                              color: PocketPigColors.coinYellow,
                            ),
                          ),
                        if (noteRatio > 0)
                          Expanded(
                            flex: (noteRatio * 1000).round().clamp(1, 1000),
                            child: const ColoredBox(
                              color: PocketPigColors.moneyGreen,
                            ),
                          ),
                        if (checkRatio > 0)
                          Expanded(
                            flex: (checkRatio * 1000).round().clamp(1, 1000),
                            child: const ColoredBox(
                              color: PocketPigColors.pinkPrimary,
                            ),
                          ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _BreakdownStatTile(
                  dotColor: PocketPigColors.coinYellow,
                  label: 'เหรียญ',
                  amount: formatBaht(jar.coinTotal),
                  countLabel: '${jar.coinCount} ครั้ง',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BreakdownStatTile(
                  dotColor: PocketPigColors.moneyGreen,
                  label: 'แบงค์',
                  amount: formatBaht(jar.banknoteTotal),
                  countLabel: '${jar.banknoteCount} ครั้ง',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _BreakdownStatTile(
                  dotColor: PocketPigColors.pinkPrimary,
                  label: 'เช็คเงินสด',
                  amount: formatBaht(jar.cashCheckTotal),
                  countLabel: '${jar.cashCheckCount} ครั้ง',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BreakdownStatTile extends StatelessWidget {
  const _BreakdownStatTile({
    required this.dotColor,
    required this.label,
    required this.amount,
    required this.countLabel,
  });

  final Color dotColor;
  final String label;
  final String amount;
  final String countLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: PocketPigColors.surfaceTint.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: PocketPigColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            amount,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: PocketPigColors.textPrimary,
            ),
          ),
          Text(
            countLabel,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: PocketPigColors.textMuted,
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
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: PocketPigColors.surfaceGlass,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: PocketPigColors.borderSoftPink,
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'ตั้งค่าเป้าหมายกระปุกปัจจุบัน',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: PocketPigColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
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
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              FilledButton.icon(
                key: const Key('archive_jar_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: PocketPigColors.moneyGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: onArchiveAndStartNew,
                icon: const Icon(Icons.inventory_2_rounded, size: 17),
                label: const Text(
                  'เก็บกระปุกนี้ & เริ่มใบใหม่',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              if (onUndoLast != null)
                OutlinedButton.icon(
                  key: const Key('undo_deposit_button'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: PocketPigColors.pinkDeep,
                    side: const BorderSide(
                      color: PocketPigColors.borderSoftPink,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  onPressed: onUndoLast,
                  icon: const Icon(Icons.undo_rounded, size: 17),
                  label: const Text(
                    'ย้อนกลับ 1 ครั้ง',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              if (onResetAll != null)
                TextButton.icon(
                  key: const Key('reset_all_jars_button'),
                  style: TextButton.styleFrom(
                    foregroundColor: PocketPigColors.textSecondary,
                  ),
                  onPressed: onResetAll,
                  icon: const Icon(Icons.refresh_rounded, size: 17),
                  label: const Text('ล้างทั้งหมด'),
                ),
            ],
          ),
        ],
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

class _PigSkinDot extends StatelessWidget {
  const _PigSkinDot({required this.skin, required this.size});

  final PigSkin skin;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.32, -0.35),
          colors: <Color>[
            skin.swatchLight,
            skin.swatchMid,
            skin.swatchDark,
          ],
        ),
        border: Border.all(color: Colors.white, width: 1.8),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: skin.swatchDark.withValues(alpha: 0.22),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }
}
