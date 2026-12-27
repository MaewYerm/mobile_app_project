import 'package:material_ui/material_ui.dart';

import 'money_item.dart';
import 'pig_customization.dart';

/// Curated goal categories with friendly icons for piggy bank jars.
/// Users can pick any preset or enter a custom category name.
@immutable
class JarCategoryPreset {
  const JarCategoryPreset({required this.label, required this.emoji});

  final String label;
  final String emoji;

  static const List<JarCategoryPreset> presets = <JarCategoryPreset>[
    JarCategoryPreset(label: 'ออมทั่วไป', emoji: '🐷'),
    JarCategoryPreset(label: 'ลงทุน', emoji: '📈'),
    JarCategoryPreset(label: 'ของเล่น / ของสะสม', emoji: '🧸'),
    JarCategoryPreset(label: 'เครื่องสำอาง / สกินแคร์', emoji: '💄'),
    JarCategoryPreset(label: 'ท่องเที่ยว', emoji: '✈️'),
    JarCategoryPreset(label: 'แก็ดเจ็ต / ไอที', emoji: '📱'),
    JarCategoryPreset(label: 'อาหาร / คาเฟ่', emoji: '🍰'),
    JarCategoryPreset(label: 'การศึกษา', emoji: '📚'),
    JarCategoryPreset(label: 'ฉุกเฉิน', emoji: '🩺'),
    JarCategoryPreset(label: 'ของขวัญ', emoji: '🎁'),
  ];

  static String emojiFor(String category) {
    final trimmed = category.trim();
    for (final preset in presets) {
      if (preset.label == trimmed) {
        return preset.emoji;
      }
    }
    return '🏷️';
  }
}

/// Immutable representation of a single piggy bank ("กระปุก") — either an
/// active piggy bank currently being saved into, or an archived previous jar.
@immutable
class PiggyBankJar {
  const PiggyBankJar({
    required this.id,
    required this.name,
    required this.goalAmount,
    required this.records,
    required this.createdAt,
    required this.customization,
    this.category = 'ออมทั่วไป',
    this.targetDate,
    this.completedAt,
    this.isActive = false,
    this.notificationsEnabled = true,
    this.deadlineReminderEnabled = true,
  });

  final String id;
  final String name;
  final int goalAmount;
  final List<DepositRecord> records;
  final DateTime createdAt;
  final DateTime? targetDate;
  final DateTime? completedAt;
  final PigCustomization customization;
  final String category;
  final bool isActive;
  final bool notificationsEnabled;
  final bool deadlineReminderEnabled;

  PigSkin get skin => customization.skin;

  String get categoryEmoji => JarCategoryPreset.emojiFor(category);

  /// Total deposits added to this piggy bank (never reduced by withdrawals).
  int get totalDeposits => records
      .where((DepositRecord r) => r.isDeposit)
      .fold<int>(0, (int sum, DepositRecord r) => sum + r.amount);

  /// Total money withdrawn ("แคะกระปุก") from this piggy bank.
  int get totalWithdrawals => records
      .where((DepositRecord r) => r.isWithdrawal)
      .fold<int>(0, (int sum, DepositRecord r) => sum + r.amount);

  /// Current remaining balance inside this piggy bank (`deposits - withdrawals`).
  int get totalAmount {
    final net = totalDeposits - totalWithdrawals;
    return net < 0 ? 0 : net;
  }

  int get depositCount =>
      records.where((DepositRecord r) => r.isDeposit).length;

  int get withdrawalCount =>
      records.where((DepositRecord r) => r.isWithdrawal).length;

  int get transactionCount => records.length;

  double get progress {
    if (goalAmount <= 0) {
      return 0.0;
    }
    return (totalAmount / goalAmount).clamp(0.0, 1.0);
  }

  bool get isGoalReached => goalAmount > 0 && totalAmount >= goalAmount;

  int get remainingToGoal =>
      goalAmount > totalAmount ? goalAmount - totalAmount : 0;

  int get coinTotal => records
      .where((DepositRecord r) => r.isDeposit && r.item.isCoin)
      .fold<int>(0, (int sum, DepositRecord r) => sum + r.amount);

  int get banknoteTotal => records
      .where((DepositRecord r) => r.isDeposit && r.item.isBanknote)
      .fold<int>(0, (int sum, DepositRecord r) => sum + r.amount);

  int get cashCheckTotal => records
      .where((DepositRecord r) => r.isDeposit && r.item.isCashCheck)
      .fold<int>(0, (int sum, DepositRecord r) => sum + r.amount);

  int get coinCount =>
      records.where((DepositRecord r) => r.isDeposit && r.item.isCoin).length;

  int get banknoteCount => records
      .where((DepositRecord r) => r.isDeposit && r.item.isBanknote)
      .length;

  int get cashCheckCount => records
      .where((DepositRecord r) => r.isDeposit && r.item.isCashCheck)
      .length;

  int get largestDeposit {
    var maxVal = 0;
    for (final r in records) {
      if (r.isDeposit && r.amount > maxVal) {
        maxVal = r.amount;
      }
    }
    return maxVal;
  }

  /// Calendar days remaining from [now] (defaults to today) until [targetDate].
  /// Returns `null` when no target date is set, `0` when overdue, and `>= 1`
  /// when due today or in the future.
  int? daysRemaining([DateTime? now]) {
    final deadline = targetDate;
    if (deadline == null) {
      return null;
    }
    final ref = now ?? DateTime.now();
    final todayDate = DateTime(ref.year, ref.month, ref.day);
    final deadlineDate = DateTime(deadline.year, deadline.month, deadline.day);
    final diff = deadlineDate.difference(todayDate).inDays;
    if (diff < 0) {
      return 0;
    }
    // Include today as 1 saving day when deadline is today.
    return diff == 0 ? 1 : diff;
  }

  /// Daily savings required to reach [goalAmount] by [targetDate].
  int? requiredSavingsPerDay([DateTime? now]) {
    final days = daysRemaining(now);
    if (days == null) {
      return null;
    }
    final remaining = remainingToGoal;
    if (remaining <= 0) {
      return 0;
    }
    if (days <= 0) {
      return remaining;
    }
    return (remaining / days).ceil();
  }

  PiggyBankJar copyWith({
    String? name,
    int? goalAmount,
    List<DepositRecord>? records,
    DateTime? targetDate,
    bool clearTargetDate = false,
    DateTime? completedAt,
    PigCustomization? customization,
    String? category,
    bool? isActive,
    bool? notificationsEnabled,
    bool? deadlineReminderEnabled,
  }) {
    return PiggyBankJar(
      id: id,
      name: name ?? this.name,
      goalAmount: goalAmount ?? this.goalAmount,
      records: records ?? this.records,
      createdAt: createdAt,
      targetDate: clearTargetDate ? null : (targetDate ?? this.targetDate),
      completedAt: completedAt ?? this.completedAt,
      customization: customization ?? this.customization,
      category: category ?? this.category,
      isActive: isActive ?? this.isActive,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      deadlineReminderEnabled:
          deadlineReminderEnabled ?? this.deadlineReminderEnabled,
    );
  }
}
