import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/money_item.dart';
import '../../../../core/theme/pocket_pig_theme.dart';
import '../../view_models/pocket_pig_view_model.dart';
import 'floating_money_item.dart';

/// Friendly rounded bottom sheet displaying deposit history, goal presets,
/// undo last deposit, and a guarded reset action.
class HistorySheet extends StatelessWidget {
  const HistorySheet({super.key, required this.viewModel});

  final PocketPigViewModel viewModel;

  static const List<int> _goalPresets = <int>[1000, 10000, 50000, 100000];

  Future<void> _confirmReset(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('เริ่มออมใหม่ไหม?'),
          content: const Text(
            'ยอดเงิน ประวัติการหยอด และของตกแต่งที่ปลดล็อกจะถูกรีเซ็ตกลับเป็นเริ่มต้น',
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
              child: const Text('เริ่มใหม่'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      viewModel.resetPiggyBank();
    }
  }

  String _formatTime(DateTime time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    final s = time.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (BuildContext context, Widget? child) {
        final records = viewModel.records;

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Cute rounded drag handle
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: PocketPigColors.borderSoftPink,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Sheet header
                Row(
                  children: <Widget>[
                    const Text(
                      'กระปุกของฉัน',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: PocketPigColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (records.isNotEmpty)
                      TextButton.icon(
                        onPressed: viewModel.undoLastDeposit,
                        icon: const Icon(Icons.undo_rounded, size: 18),
                        label: const Text('ย้อนกลับ 1 ครั้ง'),
                        style: TextButton.styleFrom(
                          foregroundColor: PocketPigColors.pinkDeep,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // Goal preset selector pills
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: PocketPigColors.surfaceGlass,
                    borderRadius: BorderRadius.circular(22),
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
                          const Text(
                            'เป้าหมายการออม',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: PocketPigColors.textSecondary,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '${formatBaht(viewModel.totalAmount)} / ${formatBaht(viewModel.goalAmount)}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: PocketPigColors.moneyGreenDark,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _goalPresets
                            .map((int preset) {
                              final selected = viewModel.goalAmount == preset;
                              return ChoiceChip(
                                label: Text(formatBaht(preset)),
                                selected: selected,
                                onSelected: (_) => viewModel.setGoal(preset),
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
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Deposit list (lazy ListView.separated)
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: records.isEmpty
                        ? Container(
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: PocketPigColors.surfaceTint,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: const Text(
                              'ยังไม่มีรายการหยอดกระปุก ลองกดเหรียญ แบงค์ หรือเช็คเงินสดดูนะ 🐷',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: PocketPigColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: records.length,
                            separatorBuilder: (BuildContext _, int _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (BuildContext context, int index) {
                              final record = records[index];
                              final item = record.item;
                              final title = switch (item.kind) {
                                MoneyKind.coin => 'หยอดเหรียญ ${item.label}',
                                MoneyKind.banknote => 'หยอดแบงค์ ${item.label}',
                                MoneyKind.cashCheck =>
                                  'หยอดเช็คเงินสด ${item.label}',
                              };
                              return Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: PocketPigColors.surfaceGlass,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: PocketPigColors.borderSoftPink
                                        .withValues(alpha: 0.75),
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            title,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              color:
                                                  PocketPigColors.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            _formatTime(record.timestamp),
                                            style: const TextStyle(
                                              fontSize: 12,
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
                            },
                          ),
                  ),
                ),
                if (records.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => _confirmReset(context),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('ทุบกระปุกเริ่มออมใหม่'),
                      style: TextButton.styleFrom(
                        foregroundColor: PocketPigColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
