import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/money_item.dart';
import '../../../../core/theme/pocket_pig_theme.dart';
import '../../view_models/pocket_pig_view_model.dart';

/// Result returned when the user confirms a withdrawal ("แคะกระปุก").
@immutable
class WithdrawResult {
  const WithdrawResult({
    required this.amount,
    required this.reasonTag,
    this.note,
  });

  final int amount;
  final String reasonTag;
  final String? note;
}

/// Two-step mindful withdrawal ("แคะกระปุก") dialog:
/// Step 1: Enter amount (validated <= balance), pick a reason tag & optional note.
/// Step 2: Gentle rotating mindful reminder showing goal impact before confirming.
class WithdrawDialog extends StatefulWidget {
  const WithdrawDialog({super.key, required this.viewModel});

  final PocketPigViewModel viewModel;

  static Future<WithdrawResult?> show(
    BuildContext context, {
    required PocketPigViewModel viewModel,
  }) {
    return showDialog<WithdrawResult>(
      context: context,
      builder: (BuildContext _) => WithdrawDialog(viewModel: viewModel),
    );
  }

  @override
  State<WithdrawDialog> createState() => _WithdrawDialogState();
}

class _WithdrawDialogState extends State<WithdrawDialog> {
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  String _selectedReason = WithdrawReasonTag.presets.first.label;
  String? _errorText;
  bool _isConfirmStep = false;
  String _reminderMessage = '';
  int _parsedAmount = 0;

  int get _maxBalance => widget.viewModel.totalAmount;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  int _parseInput(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9]'), '');
    return int.tryParse(cleaned) ?? 0;
  }

  void _setQuickAmount(int value) {
    final clamped = value.clamp(1, _maxBalance);
    _amountController.text = clamped.toString();
    _amountController.selection = TextSelection.collapsed(
      offset: _amountController.text.length,
    );
    setState(() {
      _parsedAmount = clamped;
      _errorText = null;
    });
  }

  void _proceedToReminderStep() {
    final amount = _parseInput(_amountController.text);
    if (amount <= 0) {
      setState(() => _errorText = 'กรุณาใส่จำนวนเงินที่ต้องการแคะกระปุก');
      return;
    }
    if (amount > _maxBalance) {
      setState(
        () => _errorText =
            'ยอดเกินเงินคงเหลือในกระปุก (สูงสุด ${formatBaht(_maxBalance)})',
      );
      return;
    }
    HapticFeedback.lightImpact();
    setState(() {
      _parsedAmount = amount;
      _errorText = null;
      _isConfirmStep = true;
      _reminderMessage = widget.viewModel.buildWithdrawReminderMessage(
        amount: amount,
        reasonTag: _selectedReason,
      );
    });
  }

  void _confirmWithdraw() {
    HapticFeedback.mediumImpact();
    Navigator.of(context).pop(
      WithdrawResult(
        amount: _parsedAmount,
        reasonTag: _selectedReason,
        note: _noteController.text.trim().isEmpty
            ? null
            : _noteController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jar = widget.viewModel.currentJar;
    final liveAmount = _parseInput(_amountController.text);
    final willCry = (_isConfirmStep ? _parsedAmount : liveAmount) > 500;

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
      contentPadding: const EdgeInsets.fromLTRB(22, 6, 22, 10),
      actionsPadding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
      title: Row(
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: willCry
                  ? const Color(0xFFFFE5E8)
                  : const Color(0xFFFFEFE6),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                _isConfirmStep
                    ? (willCry ? '😭' : '🥺')
                    : '🐷',
                style: const TextStyle(fontSize: 20),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _isConfirmStep ? 'คิดดูอีกทีนะคนเก่ง~' : 'แคะกระปุก',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: PocketPigColors.textPrimary,
                  ),
                ),
                Text(
                  '${jar.name} • คงเหลือ ${formatBaht(_maxBalance)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: PocketPigColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: _isConfirmStep
              ? _buildReminderStep(jar.totalAmount, jar.goalAmount, willCry)
              : _buildInputStep(liveAmount, willCry),
        ),
      ),
      actions: _isConfirmStep
          ? <Widget>[
              TextButton(
                onPressed: () => setState(() => _isConfirmStep = false),
                child: const Text('แก้ไขจำนวน'),
              ),
              OutlinedButton(
                key: const Key('withdraw_cancel_mindful_button'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: PocketPigColors.moneyGreenDark,
                  side: const BorderSide(color: PocketPigColors.moneyGreen),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'เก็บไว้ก่อนดีกว่า 💗',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              FilledButton(
                key: const Key('withdraw_confirm_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: willCry
                      ? const Color(0xFFE0484D)
                      : const Color(0xFFEF7A45),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: _confirmWithdraw,
                child: const Text(
                  'ยืนยันแคะกระปุก',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ]
          : <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('ยกเลิก'),
              ),
              FilledButton(
                key: const Key('withdraw_next_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFEF6C57),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: _proceedToReminderStep,
                child: const Text(
                  'ถัดไป',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
    );
  }

  Widget _buildInputStep(int liveAmount, bool willCry) {
    final half = (_maxBalance / 2).floor();
    final quickOptions = <({String label, int value})>[
      if (_maxBalance >= 100) (label: '฿100', value: 100),
      if (_maxBalance >= 500) (label: '฿500', value: 500),
      if (half > 0 && half != 100 && half != 500) (label: 'ครึ่งหนึ่ง', value: half),
      (label: 'ทั้งหมด', value: _maxBalance),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          key: const Key('withdraw_amount_input'),
          controller: _amountController,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: <TextInputFormatter>[
            FilteringTextInputFormatter.digitsOnly,
          ],
          onChanged: (String v) {
            setState(() {
              _parsedAmount = _parseInput(v);
              _errorText = null;
            });
          },
          onSubmitted: (_) => _proceedToReminderStep(),
          decoration: InputDecoration(
            prefixText: '฿ ',
            prefixStyle: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFFE0484D),
            ),
            hintText: 'จำนวนเงิน (ไม่เกิน ${formatBaht(_maxBalance)})',
            errorText: _errorText,
            filled: true,
            fillColor: PocketPigColors.surfaceTint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: PocketPigColors.borderSoftPink),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: quickOptions
              .map((({String label, int value}) opt) {
                return ActionChip(
                  label: Text(
                    opt.label,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: PocketPigColors.textPrimary,
                    ),
                  ),
                  backgroundColor: PocketPigColors.surfaceTint,
                  side: const BorderSide(color: PocketPigColors.borderSoftPink),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                  onPressed: () => _setQuickAmount(opt.value),
                );
              })
              .toList(growable: false),
        ),
        if (liveAmount > 0 && liveAmount <= _maxBalance) ...<Widget>[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: willCry
                  ? const Color(0xFFFFECEF)
                  : const Color(0xFFFFF4EA),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              willCry
                  ? '😭 ถอนเกิน ฿500 น้องหมูจะร้องไห้หนักเลยนะ!'
                  : '🥺 ถอนไม่เกิน ฿500 น้องหมูจะแอบทำหน้าเศร้าหน่อยๆ นะ',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: willCry
                    ? const Color(0xFFC6323B)
                    : const Color(0xFFB55A1F),
              ),
            ),
          ),
        ],
        const SizedBox(height: 14),
        const Text(
          'เหตุผลในการแคะกระปุก',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: PocketPigColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 7,
          runSpacing: 7,
          children: WithdrawReasonTag.presets
              .map((WithdrawReasonTag tag) {
                final selected = _selectedReason == tag.label;
                return ChoiceChip(
                  key: Key('withdraw_reason_${tag.label}'),
                  label: Text('${tag.emoji} ${tag.label}'),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedReason = tag.label),
                  selectedColor: PocketPigColors.pinkPrimary,
                  backgroundColor: PocketPigColors.surfaceTint,
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : PocketPigColors.textPrimary,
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
        TextField(
          key: const Key('withdraw_note_input'),
          controller: _noteController,
          maxLength: 60,
          decoration: InputDecoration(
            labelText: 'โน้ตสั้นๆ (ไม่บังคับ)',
            hintText: 'เช่น ซื้อยา, ค่ารถกลับบ้าน, ชานมไข่มุก',
            filled: true,
            fillColor: PocketPigColors.surfaceTint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: PocketPigColors.borderSoftPink),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: PocketPigColors.moneyGreenSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Text(
            '✨ ยอดปลดล็อกของตกแต่งจะแยกจากยอดคงเหลือ ของที่ปลดล็อกแล้วจะไม่หายไป',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: PocketPigColors.moneyGreenDark,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReminderStep(int currentBalance, int goalAmount, bool willCry) {
    final afterBalance = (currentBalance - _parsedAmount).clamp(0, currentBalance);
    final afterToGoal =
        goalAmount > afterBalance ? goalAmount - afterBalance : 0;
    final note = _noteController.text.trim();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          key: const Key('withdraw_mindful_reminder_box'),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: willCry
                ? const Color(0xFFFFEEF0)
                : const Color(0xFFFFF5EB),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: willCry
                  ? const Color(0xFFFFB8C0)
                  : const Color(0xFFFFD3B0),
              width: 1.4,
            ),
          ),
          child: Text(
            _reminderMessage,
            style: const TextStyle(
              fontSize: 14,
              height: 1.45,
              fontWeight: FontWeight.w800,
              color: PocketPigColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: PocketPigColors.surfaceTint,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: PocketPigColors.borderSoftPink),
          ),
          child: Column(
            children: <Widget>[
              _summaryRow(
                'จำนวนที่แคะออก',
                '-${formatBaht(_parsedAmount)}',
                const Color(0xFFE0484D),
              ),
              const SizedBox(height: 6),
              _summaryRow(
                'เหตุผล',
                note.isEmpty ? _selectedReason : '$_selectedReason ($note)',
                PocketPigColors.textPrimary,
              ),
              const SizedBox(height: 6),
              _summaryRow(
                'ยอดคงเหลือหลังถอน',
                formatBaht(afterBalance),
                PocketPigColors.textPrimary,
              ),
              const SizedBox(height: 6),
              _summaryRow(
                'เหลืออีกถึงเป้าหมาย',
                afterToGoal == 0 ? 'ครบเป้าหมายแล้ว 🎉' : formatBaht(afterToGoal),
                afterToGoal == 0
                    ? PocketPigColors.moneyGreenDark
                    : PocketPigColors.pinkDeep,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _summaryRow(String label, String value, Color valueColor) {
    return Row(
      children: <Widget>[
        Text(
          label,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: PocketPigColors.textSecondary,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}
