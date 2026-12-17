import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/money_item.dart';
import '../../../../core/theme/pocket_pig_theme.dart';
import '../../view_models/pocket_pig_view_model.dart';
import 'savings_details_page.dart';

/// Friendly rounded bottom sheet displaying Deposit (+) / Withdrawal (-)
/// history with All / Deposits / Withdrawals filters, goal presets, undo,
/// and guarded reset.
class HistorySheet extends StatefulWidget {
  const HistorySheet({super.key, required this.viewModel});

  final PocketPigViewModel viewModel;

  @override
  State<HistorySheet> createState() => _HistorySheetState();
}

class _HistorySheetState extends State<HistorySheet> {
  static const List<int> _goalPresets = <int>[1000, 10000, 50000, 100000];

  HistoryFilter _filter = HistoryFilter.all;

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
      widget.viewModel.resetPiggyBank();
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
    final viewModel = widget.viewModel;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (BuildContext context, Widget? child) {
        final allRecords = viewModel.records;
        final filtered = switch (_filter) {
          HistoryFilter.all => allRecords,
          HistoryFilter.depositsOnly => allRecords
              .where((DepositRecord r) => r.isDeposit)
              .toList(growable: false),
          HistoryFilter.withdrawalsOnly => allRecords
              .where((DepositRecord r) => r.isWithdrawal)
              .toList(growable: false),
        };

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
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

                Row(
                  children: <Widget>[
                    Text(
                      viewModel.currentJar.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: PocketPigColors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    if (allRecords.isNotEmpty)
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
                const SizedBox(height: 12),

                // Filter bar: ทั้งหมด / เฉพาะฝาก / เฉพาะถอน
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: <Widget>[
                    ChoiceChip(
                      key: const Key('sheet_filter_all'),
                      label: const Text('ทั้งหมด'),
                      selected: _filter == HistoryFilter.all,
                      onSelected: (_) =>
                          setState(() => _filter = HistoryFilter.all),
                      selectedColor: PocketPigColors.pinkPrimary,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _filter == HistoryFilter.all
                            ? Colors.white
                            : PocketPigColors.textPrimary,
                      ),
                    ),
                    ChoiceChip(
                      key: const Key('sheet_filter_deposits'),
                      label: const Text('เฉพาะฝาก (+)'),
                      selected: _filter == HistoryFilter.depositsOnly,
                      onSelected: (_) =>
                          setState(() => _filter = HistoryFilter.depositsOnly),
                      selectedColor: PocketPigColors.moneyGreen,
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _filter == HistoryFilter.depositsOnly
                            ? Colors.white
                            : PocketPigColors.textPrimary,
                      ),
                    ),
                    ChoiceChip(
                      key: const Key('sheet_filter_withdrawals'),
                      label: const Text('เฉพาะถอน (-)'),
                      selected: _filter == HistoryFilter.withdrawalsOnly,
                      onSelected: (_) => setState(
                        () => _filter = HistoryFilter.withdrawalsOnly,
                      ),
                      selectedColor: const Color(0xFFE0484D),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _filter == HistoryFilter.withdrawalsOnly
                            ? Colors.white
                            : PocketPigColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Filtered Deposit (+) / Withdrawal (-) list
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: filtered.isEmpty
                        ? Container(
                            padding: const EdgeInsets.symmetric(vertical: 28),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: PocketPigColors.surfaceTint,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Text(
                              _filter == HistoryFilter.withdrawalsOnly
                                  ? 'ยังไม่มีรายการถอนในกระปุกนี้ 🎉'
                                  : 'ยังไม่มีรายการหยอดกระปุก ลองกดเหรียญ แบงค์ หรือเช็คเงินสดดูนะ 🐷',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: PocketPigColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            itemCount: filtered.length,
                            separatorBuilder: (BuildContext _, int _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (BuildContext context, int index) {
                              final record = filtered[index];
                              return TransactionHistoryTile(
                                record: record,
                                timestampLabel: _formatTime(record.timestamp),
                              );
                            },
                          ),
                  ),
                ),
                if (allRecords.isNotEmpty) ...<Widget>[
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
