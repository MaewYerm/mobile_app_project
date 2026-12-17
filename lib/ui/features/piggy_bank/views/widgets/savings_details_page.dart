import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/money_item.dart';
import '../../../../../domain/models/pig_customization.dart';
import '../../../../../domain/models/piggy_bank_jar.dart';
import '../../../../core/theme/pocket_pig_theme.dart';
import '../../view_models/pocket_pig_view_model.dart';
import 'floating_money_item.dart';

/// Full-page Savings Details tab ("รายละเอียดการออม") showing an overview of
/// all piggy banks, a selectable list of the current piggy bank and all
/// previous archived piggy banks, per-jar breakdown analytics, goal controls,
/// and per-jar deposit history.
class SavingsDetailsPage extends StatelessWidget {
  const SavingsDetailsPage({
    super.key,
    required this.viewModel,
    required this.bottomClearance,
  });

  final PocketPigViewModel viewModel;
  final double bottomClearance;

  static const List<int> _goalPresets = <int>[1000, 10000, 50000, 100000];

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

  Future<void> _showRenameDialog(BuildContext context, PiggyBankJar jar) async {
    final nextName = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) =>
          _RenameJarDialog(initialName: jar.name),
    );

    if (nextName != null && nextName.trim().isNotEmpty) {
      viewModel.renameCurrentJar(nextName);
    }
  }

  Future<void> _showArchiveAndStartNewDialog(BuildContext context) async {
    final current = viewModel.currentJar;
    final result = await showDialog<({String name, int goal})>(
      context: context,
      builder: (BuildContext dialogContext) => _ArchiveJarDialog(
        currentJar: current,
        defaultNextName: viewModel.defaultNextJarName,
        initialGoal: viewModel.goalAmount,
        goalPresets: _goalPresets,
      ),
    );

    if (result != null) {
      HapticFeedback.mediumImpact();
      viewModel.archiveCurrentAndStartNew(
        nextName: result.name,
        nextGoal: result.goal,
      );
    }
  }

  Future<void> _confirmResetAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('ล้างข้อมูลกระปุกทั้งหมดไหม?'),
          content: const Text(
            'ยอดเงิน กระปุกปัจจุบัน กระปุกก่อนหน้า และของตกแต่งที่ปลดล็อกทั้งหมดจะถูกรีเซ็ตกลับเป็นเริ่มต้น',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('ยกเลิก'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: PocketPigColors.pinkDeep,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('ล้างทั้งหมด'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      viewModel.resetPiggyBank();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (BuildContext context, Widget? child) {
        final currentJar = viewModel.currentJar;
        final previousJars = viewModel.previousJars;
        final allJars = viewModel.allJars;
        final selectedJar = viewModel.selectedJar;
        final completedGoalsCount =
            allJars.where((PiggyBankJar j) => j.isGoalReached).length;

        return SingleChildScrollView(
          key: const Key('savings_details_scroll'),
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(0, 8, 0, bottomClearance),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // 1. Page heading + lifetime totals summary card
              _LifetimeOverviewCard(
                lifetimeTotal: viewModel.lifetimeTotalAmount,
                totalJarsCount: allJars.length,
                previousJarsCount: previousJars.length,
                completedGoalsCount: completedGoalsCount,
              ),
              const SizedBox(height: 16),

              // 2. Selectable Piggy Bank Shelf (Current + Previous Jars)
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'เลือกดูกระปุก (ปัจจุบัน & ก่อนหน้า)',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: PocketPigColors.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    '${allJars.length} ใบ',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: PocketPigColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 124,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  children: <Widget>[
                    // Active Current Jar card
                    _JarSelectorCard(
                      key: Key('jar_selector_${currentJar.id}'),
                      jar: currentJar,
                      isSelected: selectedJar.id == currentJar.id,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        viewModel.selectJar(currentJar.id);
                      },
                    ),
                    const SizedBox(width: 10),

                    // Archived Previous Jar cards (selectable individually)
                    for (final prev in previousJars) ...<Widget>[
                      _JarSelectorCard(
                        key: Key('jar_selector_${prev.id}'),
                        jar: prev,
                        isSelected: selectedJar.id == prev.id,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          viewModel.selectJar(prev.id);
                        },
                      ),
                      const SizedBox(width: 10),
                    ],

                    // Helpful empty-previous-jar card when no jars archived yet
                    if (previousJars.isEmpty)
                      _EmptyPreviousJarHintCard(
                        canArchiveNow: currentJar.records.isNotEmpty,
                        onArchiveTap: currentJar.records.isNotEmpty
                            ? () => _showArchiveAndStartNewDialog(context)
                            : null,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. Detailed Card for the Currently Selected Jar
              _SelectedJarHeroCard(
                key: Key('selected_jar_detail_${selectedJar.id}'),
                jar: selectedJar,
                startDateLabel: _formatShortDate(selectedJar.createdAt),
                completedDateLabel: selectedJar.completedAt != null
                    ? _formatShortDate(selectedJar.completedAt!)
                    : null,
                onRename: selectedJar.isActive
                    ? () => _showRenameDialog(context, selectedJar)
                    : null,
              ),
              const SizedBox(height: 12),

              // 4. Breakdown by Money Kind (Coins / Banknotes / Cash Checks)
              _MoneyKindBreakdownCard(jar: selectedJar),
              const SizedBox(height: 12),

              // 5. Active Jar Controls (Goal presets, Archive & Start New, Undo, Reset)
              if (selectedJar.isActive) ...<Widget>[
                _ActiveJarControlsCard(
                  jar: selectedJar,
                  goalPresets: _goalPresets,
                  onSelectGoal: viewModel.setGoal,
                  onArchiveAndStartNew: selectedJar.records.isNotEmpty
                      ? () => _showArchiveAndStartNewDialog(context)
                      : null,
                  onUndoLast: selectedJar.records.isNotEmpty
                      ? viewModel.undoLastDeposit
                      : null,
                  onResetAll:
                      (selectedJar.records.isNotEmpty ||
                              previousJars.isNotEmpty)
                          ? () => _confirmResetAll(context)
                          : null,
                ),
                const SizedBox(height: 14),
              ],

              // 6. Per-Jar Deposit History List
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      'ประวัติการหยอด • ${selectedJar.name}',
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
                      '${selectedJar.depositCount} รายการ',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: PocketPigColors.pinkDeep,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (selectedJar.records.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 28,
                  ),
                  decoration: BoxDecoration(
                    color: PocketPigColors.surfaceGlass,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: PocketPigColors.borderSoftPink,
                      width: 1.3,
                    ),
                  ),
                  child: const Column(
                    children: <Widget>[
                      Icon(
                        Icons.savings_outlined,
                        size: 36,
                        color: PocketPigColors.pinkPrimary,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'กระปุกนี้ยังไม่มีรายการหยอดเงิน',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: PocketPigColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'กลับไปที่หน้าหลักเพื่อกดหยอดเหรียญ แบงค์ หรือเช็คเงินสดดูนะ 🐷',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: PocketPigColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: selectedJar.records.length,
                  separatorBuilder: (BuildContext _, int _) =>
                      const SizedBox(height: 8),
                  itemBuilder: (BuildContext context, int index) {
                    final record = selectedJar.records[index];
                    return _DepositHistoryTile(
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

class _LifetimeOverviewCard extends StatelessWidget {
  const _LifetimeOverviewCard({
    required this.lifetimeTotal,
    required this.totalJarsCount,
    required this.previousJarsCount,
    required this.completedGoalsCount,
  });

  final int lifetimeTotal;
  final int totalJarsCount;
  final int previousJarsCount;
  final int completedGoalsCount;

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
                      'ภาพรวมกระปุกปัจจุบันและกระปุกก่อนหน้าทั้งหมด',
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
                  'สะสมรวม ${formatBaht(lifetimeTotal)}',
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
                  label: 'กระปุกทั้งหมด',
                  value: '$totalJarsCount ใบ',
                  color: PocketPigColors.pinkPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniOverviewPill(
                  label: 'กระปุกก่อนหน้า',
                  value: '$previousJarsCount ใบ',
                  color: PocketPigColors.textSecondary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniOverviewPill(
                  label: 'ถึงเป้าหมาย',
                  value: '$completedGoalsCount ใบ',
                  color: PocketPigColors.moneyGreenDark,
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
    required this.label,
    required this.value,
    required this.color,
  });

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
        : PocketPigColors.surfaceTint;
    final badgeFg = jar.isActive
        ? PocketPigColors.moneyGreenDark
        : PocketPigColors.textSecondary;

    return SizedBox(
      width: 176,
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
            padding: const EdgeInsets.all(12),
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
                            jar.isActive ? 'ปัจจุบัน' : 'ก่อนหน้า',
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
                  jar.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: PocketPigColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatBaht(jar.totalAmount),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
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
    required this.onRename,
  });

  final PiggyBankJar jar;
  final String startDateLabel;
  final String? completedDateLabel;
  final VoidCallback? onRename;

  @override
  Widget build(BuildContext context) {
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
              _PigSkinDot(skin: jar.skin, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Flexible(
                          child: Text(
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
                        ),
                        if (onRename != null) ...<Widget>[
                          const SizedBox(width: 4),
                          InkWell(
                            key: const Key('rename_jar_button'),
                            borderRadius: BorderRadius.circular(999),
                            onTap: onRename,
                            child: const Padding(
                              padding: EdgeInsets.all(4),
                              child: Icon(
                                Icons.edit_rounded,
                                size: 16,
                                color: PocketPigColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      completedDateLabel != null
                          ? 'เริ่ม $startDateLabel • เก็บเข้าคลัง $completedDateLabel'
                          : 'เริ่มออมเมื่อ $startDateLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: PocketPigColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: jar.isActive
                      ? PocketPigColors.moneyGreenSoft
                      : PocketPigColors.coinYellowSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  jar.isActive ? 'กระปุกปัจจุบัน' : 'กระปุกก่อนหน้า',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: jar.isActive
                        ? PocketPigColors.moneyGreenDark
                        : PocketPigColors.coinInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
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
    final total = jar.totalAmount;
    final coinRatio = total > 0 ? jar.coinTotal / total : 0.0;
    final noteRatio = total > 0 ? jar.banknoteTotal / total : 0.0;
    final checkRatio = total > 0 ? jar.cashCheckTotal / total : 0.0;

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
                  'สัดส่วนการออมในกระปุกนี้',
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
              child: total <= 0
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
    required this.onArchiveAndStartNew,
    required this.onUndoLast,
    required this.onResetAll,
  });

  final PiggyBankJar jar;
  final List<int> goalPresets;
  final ValueChanged<int> onSelectGoal;
  final VoidCallback? onArchiveAndStartNew;
  final VoidCallback? onUndoLast;
  final VoidCallback? onResetAll;

  @override
  Widget build(BuildContext context) {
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
            children: goalPresets
                .map((int preset) {
                  final selected = jar.goalAmount == preset;
                  return ChoiceChip(
                    label: Text(formatBaht(preset)),
                    selected: selected,
                    onSelected: (_) => onSelectGoal(preset),
                    selectedColor: PocketPigColors.pinkPrimary,
                    backgroundColor: PocketPigColors.surfaceTint,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? Colors.white
                          : PocketPigColors.textPrimary,
                    ),
                    side: BorderSide(
                      color: selected
                          ? PocketPigColors.pinkPrimary
                          : PocketPigColors.borderSoftPink,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                })
                .toList(growable: false),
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

class _DepositHistoryTile extends StatelessWidget {
  const _DepositHistoryTile({
    required this.record,
    required this.timestampLabel,
  });

  final DepositRecord record;
  final String timestampLabel;

  @override
  Widget build(BuildContext context) {
    final item = record.item;
    final title = switch (item.kind) {
      MoneyKind.coin => 'หยอดเหรียญ ${item.label}',
      MoneyKind.banknote => 'หยอดแบงค์ ${item.label}',
      MoneyKind.cashCheck => 'หยอดเช็คเงินสด ${item.label}',
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: PocketPigColors.surfaceGlass,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: PocketPigColors.borderSoftPink.withValues(alpha: 0.78),
        ),
      ),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 58,
            height: 36,
            child: Center(
              child: MoneyVisual(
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
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: PocketPigColors.textPrimary,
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
          Text(
            '+${formatBaht(item.value)}',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: item.isCoin
                  ? PocketPigColors.coinInk
                  : PocketPigColors.moneyGreen,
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

class _RenameJarDialog extends StatefulWidget {
  const _RenameJarDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameJarDialog> createState() => _RenameJarDialogState();
}

class _RenameJarDialogState extends State<_RenameJarDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'ตั้งชื่อกระปุกปัจจุบัน',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: TextField(
        key: const Key('rename_jar_input'),
        controller: _controller,
        autofocus: true,
        maxLength: 28,
        decoration: InputDecoration(
          hintText: 'เช่น ทริปญี่ปุ่น, ซื้อของขวัญ',
          filled: true,
          fillColor: PocketPigColors.surfaceTint,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(
              color: PocketPigColors.borderSoftPink,
            ),
          ),
        ),
        onSubmitted: (String value) => Navigator.of(context).pop(value),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(
          key: const Key('rename_jar_save_button'),
          style: FilledButton.styleFrom(
            backgroundColor: PocketPigColors.pinkPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: const Text('บันทึก'),
        ),
      ],
    );
  }
}

class _ArchiveJarDialog extends StatefulWidget {
  const _ArchiveJarDialog({
    required this.currentJar,
    required this.defaultNextName,
    required this.initialGoal,
    required this.goalPresets,
  });

  final PiggyBankJar currentJar;
  final String defaultNextName;
  final int initialGoal;
  final List<int> goalPresets;

  @override
  State<_ArchiveJarDialog> createState() => _ArchiveJarDialogState();
}

class _ArchiveJarDialogState extends State<_ArchiveJarDialog> {
  late final TextEditingController _nameController;
  late int _selectedGoal;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.defaultNextName);
    _selectedGoal = widget.initialGoal;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(
        'เก็บกระปุกนี้ & เริ่มใบใหม่',
        style: TextStyle(fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: PocketPigColors.moneyGreenSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '${widget.currentJar.name} (${formatBaht(widget.currentJar.totalAmount)}) จะถูกบันทึกไว้ใน "กระปุกก่อนหน้า" เพื่อให้ย้อนดูรายละเอียดได้ตลอด และของตกแต่งที่ปลดล็อกแล้วจะยังอยู่ครบ ✨',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: PocketPigColors.moneyGreenDark,
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'ชื่อกระปุกใบใหม่',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: PocketPigColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              key: const Key('next_jar_name_input'),
              controller: _nameController,
              maxLength: 28,
              decoration: InputDecoration(
                hintText: 'เช่น กระปุกใบที่ 2',
                filled: true,
                fillColor: PocketPigColors.surfaceTint,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: PocketPigColors.borderSoftPink,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'เป้าหมายกระปุกใหม่',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: PocketPigColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.goalPresets
                  .map((int preset) {
                    final isSelected = _selectedGoal == preset;
                    return ChoiceChip(
                      label: Text(formatBaht(preset)),
                      selected: isSelected,
                      onSelected: (_) =>
                          setState(() => _selectedGoal = preset),
                      selectedColor: PocketPigColors.pinkPrimary,
                      backgroundColor: PocketPigColors.surfaceTint,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? Colors.white
                            : PocketPigColors.textPrimary,
                      ),
                    );
                  })
                  .toList(growable: false),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('ยกเลิก'),
        ),
        FilledButton(
          key: const Key('confirm_archive_jar_button'),
          style: FilledButton.styleFrom(
            backgroundColor: PocketPigColors.moneyGreen,
          ),
          onPressed: () => Navigator.of(context).pop((
            name: _nameController.text,
            goal: _selectedGoal,
          )),
          child: const Text('เก็บและเริ่มใบใหม่'),
        ),
      ],
    );
  }
}
