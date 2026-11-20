import '../../domain/models/money_item.dart';
import '../../domain/models/pig_customization.dart';

/// Repository responsible for managing Pocket Pig savings records,
/// savings goal, and equipped customization state.
class PiggyBankRepository {
  final List<DepositRecord> _records = <DepositRecord>[];
  PigCustomization _customization = const PigCustomization();
  int _goalAmount = 1000;
  int _nextId = 1;

  List<DepositRecord> get records => List<DepositRecord>.unmodifiable(_records);

  int get totalAmount =>
      _records.fold<int>(0, (int sum, DepositRecord r) => sum + r.item.value);

  int get goalAmount => _goalAmount;

  PigCustomization get customization => _customization;

  DepositRecord addDeposit(MoneyItem item) {
    final record = DepositRecord(
      id: 'dep_${_nextId++}',
      item: item,
      timestamp: DateTime.now(),
    );
    _records.insert(0, record);
    return record;
  }

  DepositRecord? undoLastDeposit() {
    if (_records.isEmpty) {
      return null;
    }
    final removed = _records.removeAt(0);
    _sanitizeCustomization();
    return removed;
  }

  void setGoal(int amount) {
    if (amount > 0) {
      _goalAmount = amount;
    }
  }

  void updateCustomization(PigCustomization next) {
    _customization = next;
    _sanitizeCustomization();
  }

  void clearAll() {
    _records.clear();
    _customization = const PigCustomization();
  }

  void _sanitizeCustomization() {
    final total = totalAmount;
    final safeSkin =
        total >= _customization.skin.unlockAmount
            ? _customization.skin
            : PigSkin.pink;
    final safeHeadwear =
        total >= _customization.headwear.unlockAmount
            ? _customization.headwear
            : PigHeadwear.none;
    final safeEyewear =
        total >= _customization.eyewear.unlockAmount
            ? _customization.eyewear
            : PigEyewear.none;

    _customization = PigCustomization(
      skin: safeSkin,
      headwear: safeHeadwear,
      eyewear: safeEyewear,
    );
  }
}
