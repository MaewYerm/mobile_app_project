import 'package:material_ui/material_ui.dart';

import 'money_item.dart';
import 'pig_customization.dart';

/// Immutable representation of a single piggy bank ("กระปุก") — either the
/// currently active piggy bank or an archived previous piggy bank.
@immutable
class PiggyBankJar {
  const PiggyBankJar({
    required this.id,
    required this.name,
    required this.goalAmount,
    required this.records,
    required this.createdAt,
    required this.skin,
    this.completedAt,
    this.isActive = false,
  });

  final String id;
  final String name;
  final int goalAmount;
  final List<DepositRecord> records;
  final DateTime createdAt;
  final DateTime? completedAt;
  final PigSkin skin;
  final bool isActive;

  int get totalAmount =>
      records.fold<int>(0, (int sum, DepositRecord r) => sum + r.item.value);

  int get depositCount => records.length;

  double get progress {
    if (goalAmount <= 0) {
      return 0.0;
    }
    return (totalAmount / goalAmount).clamp(0.0, 1.0);
  }

  bool get isGoalReached => goalAmount > 0 && totalAmount >= goalAmount;

  int get coinTotal => records
      .where((DepositRecord r) => r.item.isCoin)
      .fold<int>(0, (int sum, DepositRecord r) => sum + r.item.value);

  int get banknoteTotal => records
      .where((DepositRecord r) => r.item.isBanknote)
      .fold<int>(0, (int sum, DepositRecord r) => sum + r.item.value);

  int get cashCheckTotal => records
      .where((DepositRecord r) => r.item.isCashCheck)
      .fold<int>(0, (int sum, DepositRecord r) => sum + r.item.value);

  int get coinCount =>
      records.where((DepositRecord r) => r.item.isCoin).length;

  int get banknoteCount =>
      records.where((DepositRecord r) => r.item.isBanknote).length;

  int get cashCheckCount =>
      records.where((DepositRecord r) => r.item.isCashCheck).length;

  int get largestDeposit {
    var maxVal = 0;
    for (final r in records) {
      if (r.item.value > maxVal) {
        maxVal = r.item.value;
      }
    }
    return maxVal;
  }
}
