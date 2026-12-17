import '../../domain/models/money_item.dart';
import '../../domain/models/pig_customization.dart';
import '../../domain/models/piggy_bank_jar.dart';

/// Repository responsible for managing Pocket Pig's multiple simultaneous
/// active piggy banks, archived previous piggy banks, deposits/withdrawals,
/// custom goals, deadlines, and separated unlock progress.
class PiggyBankRepository {
  PiggyBankRepository() {
    _activeJars.add(
      PiggyBankJar(
        id: 'jar_1',
        name: 'กระปุกใบที่ 1',
        goalAmount: 1000,
        records: const <DepositRecord>[],
        createdAt: DateTime.now(),
        customization: const PigCustomization(),
        category: 'ออมทั่วไป',
        isActive: true,
      ),
    );
  }

  static const List<PigSkin> _autoNewJarSkins = <PigSkin>[
    PigSkin.mint,
    PigSkin.peach,
    PigSkin.lavender,
    PigSkin.lemon,
    PigSkin.aqua,
    PigSkin.apricot,
    PigSkin.wisteria,
    PigSkin.milk,
    PigSkin.pink,
  ];

  final List<PiggyBankJar> _activeJars = <PiggyBankJar>[];
  final List<PiggyBankJar> _previousJars = <PiggyBankJar>[];

  int _activeJarIndex = 0;
  int _nextRecordId = 1;
  int _nextJarNumber = 1;
  int _deletedArchivedDepositsCarryOver = 0;

  List<PiggyBankJar> get activeJars =>
      List<PiggyBankJar>.unmodifiable(_activeJars);

  List<PiggyBankJar> get previousJars =>
      List<PiggyBankJar>.unmodifiable(_previousJars);

  List<PiggyBankJar> get allJars => List<PiggyBankJar>.unmodifiable(
    <PiggyBankJar>[..._activeJars, ..._previousJars],
  );

  int get activeJarIndex => _activeJarIndex;

  PiggyBankJar get currentJar => _activeJars[_activeJarIndex];

  List<DepositRecord> get records => currentJar.records;

  /// Remaining balance inside the currently focused active piggy bank.
  int get totalAmount => currentJar.totalAmount;

  /// Combined remaining balance across all active & archived piggy banks.
  int get lifetimeTotalAmount => allJars.fold<int>(
    0,
    (int sum, PiggyBankJar jar) => sum + jar.totalAmount,
  );

  /// Cumulative deposit progress used solely for unlocking wardrobe items.
  /// Intentionally separated from remaining balance so withdrawing ("แคะกระปุก")
  /// or deleting an old archived jar never revokes already-earned unlocks.
  int get unlockProgressAmount {
    final jarDeposits = allJars.fold<int>(
      0,
      (int sum, PiggyBankJar jar) => sum + jar.totalDeposits,
    );
    return jarDeposits + _deletedArchivedDepositsCarryOver;
  }

  int get goalAmount => currentJar.goalAmount;

  PigCustomization get customization => currentJar.customization;

  String get defaultNextJarName => 'กระปุกใบที่ ${_nextJarNumber + 1}';

  void setActiveJarIndex(int index) {
    if (index < 0 || index >= _activeJars.length) {
      return;
    }
    _activeJarIndex = index;
  }

  bool setActiveJarById(String jarId) {
    final idx = _activeJars.indexWhere((PiggyBankJar j) => j.id == jarId);
    if (idx < 0) {
      return false;
    }
    _activeJarIndex = idx;
    return true;
  }

  /// Creates an additional active piggy bank running alongside existing jars.
  PiggyBankJar createActiveJar({
    required String name,
    required int goalAmount,
    String category = 'ออมทั่วไป',
    DateTime? targetDate,
    PigSkin? skin,
  }) {
    _nextJarNumber++;
    final trimmedName = name.trim().isEmpty
        ? 'กระปุกใบที่ $_nextJarNumber'
        : name.trim();
    final trimmedCategory =
        category.trim().isEmpty ? 'ออมทั่วไป' : category.trim();
    final chosenSkin = skin ??
        _autoNewJarSkins[(_nextJarNumber - 2) % _autoNewJarSkins.length];
    final safeSkin =
        unlockProgressAmount >= chosenSkin.unlockAmount
            ? chosenSkin
            : PigSkin.pink;

    final jar = PiggyBankJar(
      id: 'jar_$_nextJarNumber',
      name: trimmedName,
      goalAmount: goalAmount > 0 ? goalAmount : 1000,
      records: const <DepositRecord>[],
      createdAt: DateTime.now(),
      targetDate: targetDate,
      customization: PigCustomization(skin: safeSkin),
      category: trimmedCategory,
      isActive: true,
    );
    _activeJars.add(jar);
    _activeJarIndex = _activeJars.length - 1;
    return jar;
  }

  DepositRecord addDeposit(MoneyItem item) {
    final record = DepositRecord(
      id: 'dep_${_nextRecordId++}',
      item: item,
      timestamp: DateTime.now(),
      type: TransactionType.deposit,
    );
    final jar = currentJar;
    _activeJars[_activeJarIndex] = jar.copyWith(
      records: List<DepositRecord>.unmodifiable(<DepositRecord>[
        record,
        ...jar.records,
      ]),
    );
    return record;
  }

  /// Withdraws ("แคะกระปุก") [amount] from the current piggy bank, recording
  /// [reasonTag] and optional [note]. Returns `null` if invalid or exceeding
  /// the current remaining balance.
  DepositRecord? addWithdrawal({
    required int amount,
    required String reasonTag,
    String? note,
  }) {
    final jar = currentJar;
    if (amount <= 0 || amount > jar.totalAmount) {
      return null;
    }
    final trimmedReason = reasonTag.trim().isEmpty ? 'อื่นๆ' : reasonTag.trim();
    final trimmedNote = note?.trim();
    final record = DepositRecord(
      id: 'wd_${_nextRecordId++}',
      item: MoneyItem.withdrawal(amount),
      timestamp: DateTime.now(),
      type: TransactionType.withdrawal,
      reasonTag: trimmedReason,
      note: (trimmedNote != null && trimmedNote.isNotEmpty)
          ? trimmedNote
          : null,
    );
    _activeJars[_activeJarIndex] = jar.copyWith(
      records: List<DepositRecord>.unmodifiable(<DepositRecord>[
        record,
        ...jar.records,
      ]),
    );
    return record;
  }

  DepositRecord? undoLastDeposit() {
    final jar = currentJar;
    if (jar.records.isEmpty) {
      return null;
    }
    final removed = jar.records.first;
    _activeJars[_activeJarIndex] = jar.copyWith(
      records: List<DepositRecord>.unmodifiable(jar.records.sublist(1)),
    );
    _sanitizeAllCustomizations();
    return removed;
  }

  void setGoal(int amount) {
    if (amount <= 0) {
      return;
    }
    _activeJars[_activeJarIndex] = currentJar.copyWith(goalAmount: amount);
  }

  void renameCurrentJar(String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return;
    }
    _activeJars[_activeJarIndex] = currentJar.copyWith(name: trimmed);
  }

  /// Updates metadata (name, goal, category, deadline, skin) on ANY jar —
  /// whether currently active or archived in [previousJars].
  bool updateJar({
    required String jarId,
    String? name,
    int? goalAmount,
    String? category,
    DateTime? targetDate,
    bool clearTargetDate = false,
    PigSkin? skin,
  }) {
    final trimmedName = name?.trim();
    final trimmedCategory = category?.trim();

    PiggyBankJar applyEdits(PiggyBankJar jar) {
      PigCustomization nextCustom = jar.customization;
      if (skin != null && unlockProgressAmount >= skin.unlockAmount) {
        nextCustom = nextCustom.copyWith(skin: skin);
      }
      return jar.copyWith(
        name: (trimmedName != null && trimmedName.isNotEmpty)
            ? trimmedName
            : jar.name,
        goalAmount: (goalAmount != null && goalAmount > 0)
            ? goalAmount
            : jar.goalAmount,
        category: (trimmedCategory != null && trimmedCategory.isNotEmpty)
            ? trimmedCategory
            : jar.category,
        targetDate: targetDate,
        clearTargetDate: clearTargetDate,
        customization: nextCustom,
      );
    }

    final activeIdx = _activeJars.indexWhere((PiggyBankJar j) => j.id == jarId);
    if (activeIdx >= 0) {
      _activeJars[activeIdx] = applyEdits(_activeJars[activeIdx]);
      return true;
    }

    final prevIdx = _previousJars.indexWhere((PiggyBankJar j) => j.id == jarId);
    if (prevIdx >= 0) {
      _previousJars[prevIdx] = applyEdits(_previousJars[prevIdx]);
      return true;
    }

    return false;
  }

  /// Deletes an archived jar (always allowed) or an active jar (allowed when
  /// more than 1 active jar exists so the Home screen always keeps a piggy).
  bool deleteJar(String jarId) {
    final prevIdx = _previousJars.indexWhere((PiggyBankJar j) => j.id == jarId);
    if (prevIdx >= 0) {
      final removed = _previousJars.removeAt(prevIdx);
      _deletedArchivedDepositsCarryOver += removed.totalDeposits;
      return true;
    }

    if (_activeJars.length > 1) {
      final activeIdx =
          _activeJars.indexWhere((PiggyBankJar j) => j.id == jarId);
      if (activeIdx >= 0) {
        final removed = _activeJars.removeAt(activeIdx);
        _deletedArchivedDepositsCarryOver += removed.totalDeposits;
        if (_activeJarIndex >= _activeJars.length) {
          _activeJarIndex = _activeJars.length - 1;
        }
        return true;
      }
    }

    return false;
  }

  /// Archives the currently focused active jar into [previousJars] and creates
  /// a fresh active jar in its slot while preserving unlock progress.
  PiggyBankJar archiveCurrentAndStartNew({
    String? nextName,
    int? nextGoal,
    String? nextCategory,
    DateTime? nextTargetDate,
  }) {
    final now = DateTime.now();
    final jar = currentJar;
    final archived = jar.copyWith(completedAt: now, isActive: false);
    _previousJars.insert(0, archived);

    _nextJarNumber++;
    final trimmedNext = nextName?.trim();
    final trimmedCat = nextCategory?.trim();
    final replacement = PiggyBankJar(
      id: 'jar_$_nextJarNumber',
      name: (trimmedNext != null && trimmedNext.isNotEmpty)
          ? trimmedNext
          : 'กระปุกใบที่ $_nextJarNumber',
      goalAmount: (nextGoal != null && nextGoal > 0)
          ? nextGoal
          : jar.goalAmount,
      records: const <DepositRecord>[],
      createdAt: now,
      targetDate: nextTargetDate,
      customization: jar.customization,
      category: (trimmedCat != null && trimmedCat.isNotEmpty)
          ? trimmedCat
          : 'ออมทั่วไป',
      isActive: true,
    );
    _activeJars[_activeJarIndex] = replacement;
    return archived;
  }

  void updateCustomization(PigCustomization next) {
    _activeJars[_activeJarIndex] = currentJar.copyWith(customization: next);
    _sanitizeAllCustomizations();
  }

  void clearAll() {
    _activeJars
      ..clear()
      ..add(
        PiggyBankJar(
          id: 'jar_1',
          name: 'กระปุกใบที่ 1',
          goalAmount: 1000,
          records: const <DepositRecord>[],
          createdAt: DateTime.now(),
          customization: const PigCustomization(),
          category: 'ออมทั่วไป',
          isActive: true,
        ),
      );
    _previousJars.clear();
    _activeJarIndex = 0;
    _nextJarNumber = 1;
    _deletedArchivedDepositsCarryOver = 0;
  }

  void _sanitizeAllCustomizations() {
    final unlockedTotal = unlockProgressAmount;
    for (var i = 0; i < _activeJars.length; i++) {
      final c = _activeJars[i].customization;
      final safeSkin =
          unlockedTotal >= c.skin.unlockAmount ? c.skin : PigSkin.pink;
      final safeHeadwear = unlockedTotal >= c.headwear.unlockAmount
          ? c.headwear
          : PigHeadwear.none;
      final safeEyewear = unlockedTotal >= c.eyewear.unlockAmount
          ? c.eyewear
          : PigEyewear.none;

      final safe = PigCustomization(
        skin: safeSkin,
        headwear: safeHeadwear,
        eyewear: safeEyewear,
      );
      if (safe != c) {
        _activeJars[i] = _activeJars[i].copyWith(customization: safe);
      }
    }
  }
}
