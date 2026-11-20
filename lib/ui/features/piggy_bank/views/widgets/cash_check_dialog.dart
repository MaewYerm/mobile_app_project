import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/pocket_pig_theme.dart';

/// Cute rounded cashier's check dialog allowing the user to type any custom
/// baht amount to drop into the 3D piggy bank.
class CashCheckDialog extends StatefulWidget {
  const CashCheckDialog({super.key});

  static Future<int?> show(BuildContext context) {
    return showDialog<int>(
      context: context,
      builder: (BuildContext _) => const CashCheckDialog(),
    );
  }

  @override
  State<CashCheckDialog> createState() => _CashCheckDialogState();
}

class _CashCheckDialogState extends State<CashCheckDialog> {
  static const List<int> _quickAmounts = <int>[1000, 5000, 10000, 100000];

  final TextEditingController _controller = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _selectPreset(int amount) {
    _controller.text = amount.toString();
    _controller.selection = TextSelection.collapsed(
      offset: _controller.text.length,
    );
    if (_errorText != null) {
      setState(() => _errorText = null);
    }
  }

  void _submit() {
    final cleaned = _controller.text.replaceAll(',', '').trim();
    final amount = int.tryParse(cleaned);
    if (amount == null || amount <= 0) {
      setState(() => _errorText = 'กรุณากรอกจำนวนเงินมากกว่า 0 บาท');
      return;
    }
    Navigator.of(context).pop(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[Color(0xFFFBFFFD), Color(0xFFE7F9EF)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: PocketPigColors.moneyGreen.withValues(alpha: 0.45),
              width: 1.8,
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: PocketPigColors.pinkShadow,
                blurRadius: 28,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                // Emerald cashier's check header stripe
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[Color(0xFF39BA7E), Color(0xFF1F915D)],
                    ),
                  ),
                  child: Row(
                    children: <Widget>[
                      Container(
                        width: 28,
                        height: 28,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            center: Alignment(-0.3, -0.3),
                            colors: <Color>[
                              Color(0xFFFFF5C8),
                              Color(0xFFF3BA38),
                            ],
                          ),
                        ),
                        child: const Center(
                          child: Text(
                            '฿',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: PocketPigColors.coinInk,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'เช็คเงินสดออมทรัพย์',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'PAY TO: กระปุกหมู Pocket Pig',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Color(0xDCF2FFF8),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'ปิด',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      const Text(
                        'กำหนดจำนวนเงินที่ต้องการหยอด',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: PocketPigColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('cash_check_amount_input'),
                        controller: _controller,
                        autofocus: true,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.done,
                        inputFormatters: <TextInputFormatter>[
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(8),
                        ],
                        onChanged: (_) {
                          if (_errorText != null) {
                            setState(() => _errorText = null);
                          }
                        },
                        onSubmitted: (_) => _submit(),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: PocketPigColors.moneyGreenDark,
                        ),
                        decoration: InputDecoration(
                          prefixText: '฿ ',
                          prefixStyle: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            color: PocketPigColors.moneyGreen,
                          ),
                          hintText: 'เช่น 1500',
                          hintStyle: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: PocketPigColors.moneyGreenDark.withValues(
                              alpha: 0.32,
                            ),
                          ),
                          errorText: _errorText,
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide(
                              color: PocketPigColors.moneyGreen.withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide(
                              color: PocketPigColors.moneyGreen.withValues(
                                alpha: 0.38,
                              ),
                              width: 1.5,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: const BorderSide(
                              color: PocketPigColors.moneyGreen,
                              width: 2.0,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Quick preset chips for convenient custom amounts
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _quickAmounts
                            .map((int amount) {
                              return ActionChip(
                                label: Text(formatBaht(amount)),
                                onPressed: () => _selectPreset(amount),
                                backgroundColor: Colors.white,
                                labelStyle: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: PocketPigColors.moneyGreenDark,
                                ),
                                side: BorderSide(
                                  color: PocketPigColors.moneyGreen.withValues(
                                    alpha: 0.32,
                                  ),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              );
                            })
                            .toList(growable: false),
                      ),
                      const SizedBox(height: 18),

                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: PocketPigColors.textSecondary,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                side: const BorderSide(
                                  color: PocketPigColors.borderSoftPink,
                                  width: 1.4,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              child: const Text(
                                'ยกเลิก',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: FilledButton.icon(
                              key: const Key('cash_check_submit_button'),
                              onPressed: _submit,
                              icon: const Icon(
                                Icons.savings_rounded,
                                size: 19,
                              ),
                              label: const Text(
                                'หยอดเช็คลงกระปุก',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: PocketPigColors.moneyGreen,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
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
