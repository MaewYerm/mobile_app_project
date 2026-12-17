import 'package:material_ui/material_ui.dart';

/// Distinguishes between floating coins, banknotes, and custom cash checks.
enum MoneyKind { coin, banknote, cashCheck }

/// Distinguishes between deposits (+) and piggy-bank withdrawals (-).
enum TransactionType { deposit, withdrawal }

/// Filter modes for transaction history lists.
enum HistoryFilter { all, depositsOnly, withdrawalsOnly }

/// Quick selectable reason tags when withdrawing ("แคะกระปุก").
@immutable
class WithdrawReasonTag {
  const WithdrawReasonTag({required this.label, required this.emoji});

  final String label;
  final String emoji;

  static const List<WithdrawReasonTag> presets = <WithdrawReasonTag>[
    WithdrawReasonTag(label: 'ฉุกเฉิน', emoji: '🚨'),
    WithdrawReasonTag(label: 'ซื้อของที่อยากได้', emoji: '🛍️'),
    WithdrawReasonTag(label: 'ค่าอาหาร', emoji: '🍜'),
    WithdrawReasonTag(label: 'เดินทาง', emoji: '🚌'),
    WithdrawReasonTag(label: 'บิล / ค่าใช้จ่าย', emoji: '🧾'),
    WithdrawReasonTag(label: 'อื่นๆ', emoji: '📝'),
  ];
}

/// Immutable denomination model for a coin, banknote, or custom cash check
/// that can be dropped into (or withdrawn from) the 3D piggy bank.
@immutable
class MoneyItem {
  const MoneyItem({
    required this.id,
    required this.value,
    required this.label,
    required this.kind,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.phaseOffset,
    required this.restingTilt,
    this.isBimetallic = false,
  });

  final String id;
  final int value;
  final String label;
  final MoneyKind kind;
  final Color primaryColor;
  final Color secondaryColor;
  final Color accentColor;
  final double phaseOffset;
  final double restingTilt;
  final bool isBimetallic;

  bool get isCoin => kind == MoneyKind.coin;
  bool get isBanknote => kind == MoneyKind.banknote;
  bool get isCashCheck => kind == MoneyKind.cashCheck;

  /// Floating cash check launcher that lets the user enter any custom amount.
  static const MoneyItem cashCheckLauncher = MoneyItem(
    id: 'cash_check',
    value: 0,
    label: 'เช็คเงินสด',
    kind: MoneyKind.cashCheck,
    primaryColor: Color(0xFFF3FDF7),
    secondaryColor: Color(0xFF28A46A),
    accentColor: Color(0xFFFFD86B),
    phaseOffset: 5.6,
    restingTilt: 0.04,
  );

  /// Creates a concrete cash check item with a user-chosen deposit [amount].
  factory MoneyItem.cashCheck(int amount) {
    return MoneyItem(
      id: 'cash_check_$amount',
      value: amount,
      label: _compactBahtLabel(amount),
      kind: MoneyKind.cashCheck,
      primaryColor: const Color(0xFFF3FDF7),
      secondaryColor: const Color(0xFF28A46A),
      accentColor: const Color(0xFFFFD86B),
      phaseOffset: 5.6,
      restingTilt: 0.0,
    );
  }

  /// Creates a visual item representing a withdrawal ("แคะกระปุก") of [amount].
  factory MoneyItem.withdrawal(int amount) {
    return MoneyItem(
      id: 'withdraw_$amount',
      value: amount,
      label: _compactBahtLabel(amount),
      kind: MoneyKind.banknote,
      primaryColor: const Color(0xFFFF8F7A),
      secondaryColor: const Color(0xFFE0484D),
      accentColor: const Color(0xFFFFF0ED),
      phaseOffset: 0.0,
      restingTilt: 0.0,
    );
  }

  static String _compactBahtLabel(int amount) {
    final raw = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final remaining = raw.length - i;
      buffer.write(raw[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write(',');
      }
    }
    return '฿$buffer';
  }

  /// Floating coins styled in soft, friendly honey-yellow hues.
  static const List<MoneyItem> defaultCoins = <MoneyItem>[
    MoneyItem(
      id: 'coin_1',
      value: 1,
      label: '฿1',
      kind: MoneyKind.coin,
      primaryColor: Color(0xFFFFE58F),
      secondaryColor: Color(0xFFF2BE46),
      accentColor: Color(0xFFFFF8DB),
      phaseOffset: 0.2,
      restingTilt: -0.07,
    ),
    MoneyItem(
      id: 'coin_2',
      value: 2,
      label: '฿2',
      kind: MoneyKind.coin,
      primaryColor: Color(0xFFFFDC73),
      secondaryColor: Color(0xFFECB034),
      accentColor: Color(0xFFFFF5CC),
      phaseOffset: 1.5,
      restingTilt: 0.05,
    ),
    MoneyItem(
      id: 'coin_5',
      value: 5,
      label: '฿5',
      kind: MoneyKind.coin,
      primaryColor: Color(0xFFFFD35C),
      secondaryColor: Color(0xFFE5A225),
      accentColor: Color(0xFFFFF1BF),
      phaseOffset: 2.8,
      restingTilt: -0.04,
    ),
    MoneyItem(
      id: 'coin_10',
      value: 10,
      label: '฿10',
      kind: MoneyKind.coin,
      primaryColor: Color(0xFFFFCD4E),
      secondaryColor: Color(0xFFDD961D),
      accentColor: Color(0xFFFFF4D1),
      phaseOffset: 4.1,
      restingTilt: 0.07,
      isBimetallic: true,
    ),
  ];

  /// Floating banknotes styled in lush mint-to-emerald greens contrasting
  /// crisply against the pink canvas.
  static const List<MoneyItem> defaultBanknotes = <MoneyItem>[
    MoneyItem(
      id: 'note_20',
      value: 20,
      label: '฿20',
      kind: MoneyKind.banknote,
      primaryColor: Color(0xFF53C98D),
      secondaryColor: Color(0xFF2EA46A),
      accentColor: Color(0xFFEBFBF2),
      phaseOffset: 0.7,
      restingTilt: -0.06,
    ),
    MoneyItem(
      id: 'note_50',
      value: 50,
      label: '฿50',
      kind: MoneyKind.banknote,
      primaryColor: Color(0xFF3FBD86),
      secondaryColor: Color(0xFF239364),
      accentColor: Color(0xFFE7FAF2),
      phaseOffset: 2.1,
      restingTilt: -0.02,
    ),
    MoneyItem(
      id: 'note_100',
      value: 100,
      label: '฿100',
      kind: MoneyKind.banknote,
      primaryColor: Color(0xFF33B176),
      secondaryColor: Color(0xFF1A8454),
      accentColor: Color(0xFFE5F9EF),
      phaseOffset: 3.5,
      restingTilt: 0.03,
    ),
    MoneyItem(
      id: 'note_500',
      value: 500,
      label: '฿500',
      kind: MoneyKind.banknote,
      primaryColor: Color(0xFF27A575),
      secondaryColor: Color(0xFF147652),
      accentColor: Color(0xFFE2F7EF),
      phaseOffset: 4.9,
      restingTilt: 0.06,
    ),
    MoneyItem(
      id: 'note_1000',
      value: 1000,
      label: '฿1,000',
      kind: MoneyKind.banknote,
      primaryColor: Color(0xFF1D966B),
      secondaryColor: Color(0xFF0E5E44),
      accentColor: Color(0xFFFFF2BC),
      phaseOffset: 6.1,
      restingTilt: 0.08,
    ),
  ];
}

/// Immutable record of a single deposit (+) or withdrawal (-) transaction.
@immutable
class DepositRecord {
  const DepositRecord({
    required this.id,
    required this.item,
    required this.timestamp,
    this.type = TransactionType.deposit,
    this.reasonTag,
    this.note,
  });

  final String id;
  final MoneyItem item;
  final DateTime timestamp;
  final TransactionType type;
  final String? reasonTag;
  final String? note;

  bool get isDeposit => type == TransactionType.deposit;
  bool get isWithdrawal => type == TransactionType.withdrawal;
  int get amount => item.value;
  int get signedAmount => isWithdrawal ? -item.value : item.value;
}
