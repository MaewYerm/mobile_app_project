import '../../domain/models/money_item.dart';
import '../../domain/models/pig_customization.dart';
import '../../domain/models/piggy_bank_jar.dart';

/// Repository responsible for managing Pocket Pig's active piggy bank,
/// archived previous piggy banks, savings goals, and equipped customization.
class PiggyBankRepository {
  final List<DepositRecord> _records = <DepositRecord>[];
  final List<PiggyBankJar> _previousJars = <PiggyBankJar>[];
  PigCustomization _customization = const PigCustomization();

  int _goalAmount = 1000;
  int _nextRecordId = 1;
  int _nextJarNumber = 1;
  String _currentJarId = 'jar_1';
  String _currentJarName = 'กระปุกใบที่ 1';
  DateTime _currentJarCreatedAt = DateTime.now();

  List<DepositRecord> get records => List<DepositRecord>.unmodifiable(_records);

  int get totalAmount =>
      _records.fold<int>(0, (int sum, DepositRecord r) => sum + r.item.value);

  int get previousJarsTotalAmount => _previousJars.fold<int>(
    0,
    (int sum, PiggyBankJar jar) => sum + jar.totalAmount,
  );

  int get lifetimeTotalAmount => totalAmount + previousJarsTotalAmount;

  int get goalAmount => _goalAmount;

  PigCustomization get customization => _customization;

  PiggyBankJar get currentJar => PiggyBankJar(
    id: _currentJarId,
    name: _currentJarName,
    goalAmount: _goalAmount,
    records: List<DepositRecord>.unmodifiable(_records),
    createdAt: _currentJarCreatedAt,
    skin: _customization.skin,
    isActive: true,
  );

  List<PiggyBankJar> get previousJars =>
      List<PiggyBankJar>.unmodifiable(_previousJars);

  List<PiggyBankJar> get allJars => List<PiggyBankJar>.unmodifiable(
    <PiggyBankJar>[currentJar, ..._previousJars],
  );

  String get defaultNextJarName => 'กระปุกใบที่ ${_nextJarNumber + 1}';

  DepositRecord addDeposit(MoneyItem item) {
    final record = DepositRecord(
      id: 'dep_${_nextRecordId++}',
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

  void renameCurrentJar(String name) {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty) {
      _currentJarName = trimmed;
    }
  }

  /// Archives the current piggy bank into [previousJars] and starts a fresh
  /// active piggy bank while preserving lifetime unlock progress.
  PiggyBankJar archiveCurrentAndStartNew({
    String? nextName,
    int? nextGoal,
  }) {
    final now = DateTime.now();
    final archived = PiggyBankJar(
      id: _currentJarId,
      name: _currentJarName,
      goalAmount: _goalAmount,
      records: List<DepositRecord>.unmodifiable(_records),
      createdAt: _currentJarCreatedAt,
      completedAt: now,
      skin: _customization.skin,
      isActive: false,
    );
    _previousJars.insert(0, archived);

    _nextJarNumber++;
    _currentJarId = 'jar_$_nextJarNumber';
    final trimmedNext = nextName?.trim();
    _currentJarName = (trimmedNext != null && trimmedNext.isNotEmpty)
        ? trimmedNext
        : 'กระปุกใบที่ $_nextJarNumber';
    if (nextGoal != null && nextGoal > 0) {
      _goalAmount = nextGoal;
    }
    _currentJarCreatedAt = now;
    _records.clear();

    return archived;
  }

  void updateCustomization(PigCustomization next) {
    _customization = next;
    _sanitizeCustomization();
  }

  void clearAll() {
    _records.clear();
    _previousJars.clear();
    _customization = const PigCustomization();
    _goalAmount = 1000;
    _nextJarNumber = 1;
    _currentJarId = 'jar_1';
    _currentJarName = 'กระปุกใบที่ 1';
    _currentJarCreatedAt = DateTime.now();
  }

  void _sanitizeCustomization() {
    final total = lifetimeTotalAmount;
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
