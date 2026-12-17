import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/models/money_item.dart';
import '../../../../core/theme/pocket_pig_theme.dart';
import '../../../../core/widgets/cozy_dialog_components.dart';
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

/// Cute & cozy two-step mindful withdrawal ("แคะกระปุก") modal:
/// Step 1: Enter amount (validated <= balance), pick a reason pill & optional note.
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

    return CozyModalShell(
      title: _isConfirmStep ? 'คิดดูอีกทีนะคนเก่ง~' : 'แคะกระปุก',
      subtitle: '${jar.name} • คงเหลือ ${formatBaht(_maxBalance)}',
      headerBadge: CozyHeaderOrb(
        emoji: _isConfirmStep ? (willCry ? '😭' : '🥺') : '🐷',
        colors: willCry
            ? const <Color>[
                Color(0xFFFFE1E5),
                Color(0xFFFF9EA8),
                Color(0xFFE5535C),
              ]
            : const <Color>[
                Color(0xFFFFE8DA),
                Color(0xFFFFB28A),
                Color(0xFFEF7A45),
              ],
      ),
      content: _isConfirmStep
          ? _buildReminderStep(jar.totalAmount, jar.goalAmount, willCry)
          : _buildInputStep(liveAmount, willCry),
      actions: _isConfirmStep
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                CozyPrimaryButton(
                  buttonKey: const Key('withdraw_cancel_mindful_button'),
                  label: 'เก็บไว้ก่อนดีกว่า 💗',
                  gradient: const <Color>[
                    Color(0xFF4CD495),
                    PocketPigColors.moneyGreen,
                  ],
                  onTap: () => Navigator.of(context).pop(),
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: CozySecondaryButton(
                        label: 'แก้ไขจำนวน',
                        onTap: () => setState(() => _isConfirmStep = false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CozySecondaryButton(
                        buttonKey: const Key('withdraw_confirm_button'),
                        label: 'ยืนยันแคะกระปุก',
                        textColor: willCry
                            ? const Color(0xFFD63B42)
                            : const Color(0xFFC85D2A),
                        borderColor: willCry
                            ? const Color(0xFFFFB5BA)
                            : const Color(0xFFFFC9A8),
                        fillColor: willCry
                            ? const Color(0xFFFFF0F1)
                            : const Color(0xFFFFF5EE),
                        onTap: _confirmWithdraw,
                      ),
                    ),
                  ],
                ),
              ],
            )
          : Row(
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
                    buttonKey: const Key('withdraw_next_button'),
                    label: 'ถัดไป',
                    gradient: const <Color>[
                      Color(0xFFFF967D),
                      Color(0xFFE5594E),
                    ],
                    onTap: _proceedToReminderStep,
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildInputStep(int liveAmount, bool willCry) {
    final half = (_maxBalance / 2).floor();
    final quickOptions = <({String label, int value})>[
      if (_maxBalance >= 100) (label: '฿100', value: 100),
      if (_maxBalance >= 500) (label: '฿500', value: 500),
      if (half > 0 && half != 100 && half != 500)
        (label: 'ครึ่งหนึ่ง', value: half),
      (label: 'ทั้งหมด', value: _maxBalance),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        CozyFormSection(
          title: 'จำนวนเงินที่ต้องการแคะ',
          emoji: '💸',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              CozyTextField(
                fieldKey: const Key('withdraw_amount_input'),
                controller: _amountController,
                autofocus: true,
                prefixText: '฿',
                prefixColor: const Color(0xFFE0484D),
                accentColor: const Color(0xFFEF6C57),
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                hintText: 'ไม่เกิน ${formatBaht(_maxBalance)}',
                errorText: _errorText,
                onChanged: (String v) {
                  setState(() {
                    _parsedAmount = _parseInput(v);
                    _errorText = null;
                  });
                },
                onSubmitted: (_) => _proceedToReminderStep(),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: quickOptions
                    .map((({String label, int value}) opt) {
                      return CozySelectPill(
                        label: opt.label,
                        selected: liveAmount == opt.value,
                        selectedGradient: const <Color>[
                          Color(0xFFFF967D),
                          Color(0xFFE5594E),
                        ],
                        onTap: () => _setQuickAmount(opt.value),
                      );
                    })
                    .toList(growable: false),
              ),
              if (liveAmount > 0 && liveAmount <= _maxBalance) ...<Widget>[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: willCry
                        ? const Color(0xFFFFECEF)
                        : const Color(0xFFFFF4EA),
                    borderRadius: BorderRadius.circular(16),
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
            ],
          ),
        ),
        const SizedBox(height: 12),
        CozyFormSection(
          title: 'เหตุผล & โน้ตสั้นๆ',
          emoji: '📝',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: 7,
                runSpacing: 8,
                children: WithdrawReasonTag.presets
                    .map((WithdrawReasonTag tag) {
                      return CozySelectPill(
                        pillKey: Key('withdraw_reason_${tag.label}'),
                        emoji: tag.emoji,
                        label: tag.label,
                        selected: _selectedReason == tag.label,
                        onTap: () =>
                            setState(() => _selectedReason = tag.label),
                      );
                    })
                    .toList(growable: false),
              ),
              const SizedBox(height: 10),
              CozyTextField(
                fieldKey: const Key('withdraw_note_input'),
                controller: _noteController,
                maxLength: 60,
                leadingIcon: Icons.sticky_note_2_rounded,
                hintText: 'โน้ตสั้นๆ เช่น ซื้อยา, ค่ารถกลับบ้าน, ชานม',
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: PocketPigColors.moneyGreenSoft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text(
            '✨ ยอดปลดล็อกของตกแต่งจะแยกจากยอดคงเหลือ ของที่ปลดล็อกแล้วจะไม่หายไป',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: PocketPigColors.moneyGreenDark,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildReminderStep(int currentBalance, int goalAmount, bool willCry) {
    final afterBalance =
        (currentBalance - _parsedAmount).clamp(0, currentBalance);
    final afterToGoal =
        goalAmount > afterBalance ? goalAmount - afterBalance : 0;
    final note = _noteController.text.trim();

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Container(
          key: const Key('withdraw_mindful_reminder_box'),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: willCry
                ? const Color(0xFFFFEEF0)
                : const Color(0xFFFFF5EB),
            borderRadius: BorderRadius.circular(22),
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
              height: 1.5,
              fontWeight: FontWeight.w800,
              color: PocketPigColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        CozyFormSection(
          title: 'สรุปรายการแคะกระปุก',
          emoji: '🧾',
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
