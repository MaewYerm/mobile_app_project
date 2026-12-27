import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../data/repositories/piggy_bank_repository.dart';
import '../../../../data/services/auth_service.dart';
import '../../../../data/services/background_music_service.dart';
import '../../../../data/services/notification_service.dart';
import '../../../../domain/models/money_item.dart';
import '../../../../domain/models/pig_customization.dart';
import '../../../../domain/models/pig_mood.dart';
import '../../../../domain/models/piggy_bank_jar.dart';
import '../../../core/theme/pocket_pig_theme.dart';

/// ViewModel managing Pocket Pig's multi-jar savings state, withdrawals
/// ("แคะกระปุก") with mindful prompts and sad/crying moods, interactive hover
/// gaze, unlockable skins/accessories, and looping background music.
class PocketPigViewModel extends ChangeNotifier {
  PocketPigViewModel({
    required this._repository,
    this._musicService,
    this.authService,
    this.notificationService,
  });

  final PiggyBankRepository _repository;
  final BackgroundMusicService? _musicService;
  final AuthService? authService;
  final NotificationService? notificationService;

  bool _isSyncing = false;
  String? _lastSyncMessage;

  bool get isSyncing => _isSyncing;
  String? get lastSyncMessage => _lastSyncMessage;
  int get unreadNotificationsCount => notificationService?.unreadCount ?? 0;

  /// Restores locally persisted SQLite piggy banks and transactions.
  Future<void> hydrateLocalData() async {
    final loaded = await _repository.hydrateFromLocal();
    if (loaded) {
      _selectedJarId = _repository.currentJar.id;
      notifyListeners();
    }
  }

  /// Syncs piggy banks, transactions, and online notifications with the REST API
  /// for the currently signed-in member.
  Future<bool> syncWithServer() async {
    final auth = authService;
    if (auth == null || !auth.isAuthenticated || auth.user == null) {
      _repository.configureRemote(baseUrl: null, token: null);
      notificationService?.unbindSession();
      return false;
    }

    _isSyncing = true;
    _lastSyncMessage = 'กำลังซิงก์ข้อมูลกับเซิร์ฟเวอร์...';
    notifyListeners();

    final ok = await _repository.syncFromServer(
      baseUrl: auth.baseUrl,
      token: auth.user!.token,
    );
    if (ok) {
      _selectedJarId = _repository.currentJar.id;
      _lastSyncMessage = 'ซิงก์กับเซิร์ฟเวอร์สำเร็จ ✨';
      unawaited(
        notificationService?.bindAuthenticatedSession(
          baseUrl: auth.baseUrl,
          token: auth.user!.token,
        ),
      );
    } else {
      _lastSyncMessage = 'ใช้งานข้อมูลจาก SQLite ในเครื่อง (ออฟไลน์)';
    }

    _isSyncing = false;
    notifyListeners();
    return ok;
  }

  /// Detaches remote API credentials on logout or when entering Guest mode.
  void disconnectRemoteSession() {
    _repository.configureRemote(baseUrl: null, token: null);
    notificationService?.unbindSession();
    _lastSyncMessage = null;
    notifyListeners();
  }

  static const List<String> _coinCheers = <String>[
    'เย้! หยอดเหรียญแล้ว 💛',
    'กริ๊ง! ออมเก่งมากเลย ✨',
    'สะสมทีละนิด อ้วนขึ้นแล้ว~',
    'ขอบคุณน้าา 🐷💗',
  ];

  static const List<String> _banknoteCheers = <String>[
    'ว้าว! แบงค์เขียวเข้ากระปุก 💚',
    'อู้หู! อิ่มจังเลยย ✨',
    'เก่งที่สุดเลย เก็บเงินเก่งมาก 💗',
    'หมูยิ้มแก้มปริแล้วว 🐷💚',
  ];

  static const List<String> _cashCheckCheers = <String>[
    'ว้าว! หยอดเช็คเงินสดแล้ว 💚✨',
    'สุดยอดเลย! เช็คเข้ากระปุกแล้ว 🐷💚',
    'ออมจัดเต็ม น้องหมูดีใจสุดๆ 💗',
  ];

  static const List<String> _petCheers = <String>[
    'อู๊ดๆ จั๊กจี้น้า~ 💗',
    'มาหยอดกระปุกกันเถอะ 🐷',
    'ลูบหัวแล้วอารมณ์ดีจัง ✨',
  ];

  static const List<String> _heartEyesCheers = <String>[
    'เลิฟเลยยย! แบงค์ ฿100 สุดปัง 💖😍',
    'หัวใจพองโต! ออมเก่งมากเลยน้า 💗✨',
    'รักที่สุดเลยย น้องหมูปลื้มสุดๆ 🐷💞',
  ];

  static const List<String> _fireBlazeCheers = <String>[
    'ไฟลุกแล้ววว!! แบงค์ ฿500 โคตรเดือด 🔥🐷',
    'ร้อนแรงเกินต้าน!! ตาลุกเป็นไฟแล้ว 🔥✨',
    'พุ่งทะยาน!! ออมเก่งไฟลุกโชนเลย 🐷🔥🔥',
  ];

  static const List<String> _shockedRichCheers = <String>[
    'โอ้โห!! ตาโตเป็น \$ เลย รวยแล้วว 💸😳',
    'ว้าววว แบงค์พันมาแล้ว! ฝนเงินตกเต็มพื้น 💵🌈',
    'ช็อกก!! ออร่ารุ้งพุ่ง กระปุกแทบระเบิด 🐷💲',
  ];

  static const List<String> _stretchCheers = <String>[
    'อู๊ดดด~ ยืดเป็นยางเลย จั๊กจี้น้า 🐷💫',
    'ดึ๋งดั๋ง! เด้งดึ๋งเหมือนเยลลี่เลย ✨',
    'ว้ายย ยืดสุดตัวเลยนะเนี่ย 💗',
  ];

  static const List<String> _sadWithdrawCheers = <String>[
    'ฮืออ~ น้องหมูแอบเศร้าหน่อยๆ แต่เดี๋ยวมาออมคืนนะ 🥺',
    'อู๊ด... ท้องแฟบลงนิดนึงแล้ว อย่าลืมเติมกลับมาน้า 💧',
    'โอ๋ๆ ถ้าจำเป็นน้องหมูเข้าใจนะ เดี๋ยวเก็บใหม่ด้วยกัน 🐷💗',
  ];

  static const List<String> _cryingWithdrawCheers = <String>[
    'แงงงง!! เงินหายไปเยอะเลย น้องหมูร้องไห้แล้วนะ 😭💦',
    'ฮืออออ~ ท้องหมูโหวงหมดแล้วว รีบมาออมคืนเร็วๆ นะ 😭🐷',
    'แง้!! น้ำตาไหลเป็นทางเลย ค่อยๆ เก็บกลับมาด้วยกันนะ 💦🥺',
  ];

  Timer? _moodResetTimer;
  Timer? _bubbleResetTimer;

  PigMood _mood = PigMood.idle;
  MoneyItem? _hoveredItem;
  double _hoverNormalizedX = 0.0;
  MoneyItem? _lastDepositedItem;
  String? _cheerMessage;
  int _celebrationVersion = 0;
  int _petVersion = 0;
  int _fireEdgeVersion = 0;
  int _moneyRainVersion = 0;
  int _cheerIndex = 0;
  int _withdrawPromptIndex = 0;
  bool _hasNewUnlock = false;
  bool _isMusicEnabled = true;
  String? _selectedJarId;

  List<MoneyItem> get coins => MoneyItem.defaultCoins;
  List<MoneyItem> get banknotes => MoneyItem.defaultBanknotes;
  MoneyItem get cashCheckLauncher => MoneyItem.cashCheckLauncher;

  /// Remaining balance in the currently active piggy bank.
  int get totalAmount => _repository.totalAmount;

  /// Combined remaining balance across all active & archived piggy banks.
  int get lifetimeTotalAmount => _repository.lifetimeTotalAmount;

  /// Separate cumulative deposit progress used to unlock wardrobe items.
  /// Never decreases when withdrawing ("แคะกระปุก").
  int get unlockProgressAmount => _repository.unlockProgressAmount;

  int get goalAmount => _repository.goalAmount;
  List<DepositRecord> get records => _repository.records;
  int get depositCount => currentJar.depositCount;
  int get withdrawalCount => currentJar.withdrawalCount;
  PigCustomization get customization => _repository.customization;

  List<PiggyBankJar> get activeJars => _repository.activeJars;
  int get activeJarIndex => _repository.activeJarIndex;
  PiggyBankJar get currentJar => _repository.currentJar;
  List<PiggyBankJar> get previousJars => _repository.previousJars;
  List<PiggyBankJar> get allJars => _repository.allJars;
  String get defaultNextJarName => _repository.defaultNextJarName;

  /// Currently inspected piggy bank in the Savings Details tab.
  PiggyBankJar get selectedJar {
    final targetId = _selectedJarId;
    if (targetId != null) {
      for (final jar in allJars) {
        if (jar.id == targetId) {
          return jar;
        }
      }
    }
    return currentJar;
  }

  bool get hasNewUnlock => _hasNewUnlock;
  bool get isMusicEnabled => _isMusicEnabled;

  bool isSkinUnlocked(PigSkin skin) =>
      unlockProgressAmount >= skin.unlockAmount;

  bool isHeadwearUnlocked(PigHeadwear headwear) =>
      unlockProgressAmount >= headwear.unlockAmount;

  bool isEyewearUnlocked(PigEyewear eyewear) =>
      unlockProgressAmount >= eyewear.unlockAmount;

  int get unlockedExtrasCount {
    var count = 0;
    for (final skin in PigSkin.values) {
      if (skin.unlockAmount > 0 && isSkinUnlocked(skin)) count++;
    }
    for (final head in PigHeadwear.values) {
      if (head.unlockAmount > 0 && isHeadwearUnlocked(head)) count++;
    }
    for (final eye in PigEyewear.values) {
      if (eye.unlockAmount > 0 && isEyewearUnlocked(eye)) count++;
    }
    return count;
  }

  int get totalUnlockableExtrasCount {
    final skins = PigSkin.values.where((PigSkin s) => s.unlockAmount > 0).length;
    final heads =
        PigHeadwear.values.where((PigHeadwear h) => h.unlockAmount > 0).length;
    final eyes =
        PigEyewear.values.where((PigEyewear e) => e.unlockAmount > 0).length;
    return skins + heads + eyes;
  }

  double get goalProgress => currentJar.progress;
  bool get isGoalReached => currentJar.isGoalReached;

  PigMood get mood => _mood;
  MoneyItem? get hoveredItem => _hoveredItem;
  double get hoverNormalizedX => _hoverNormalizedX;
  MoneyItem? get lastDepositedItem => _lastDepositedItem;
  String? get cheerMessage => _cheerMessage;
  int get celebrationVersion => _celebrationVersion;
  int get petVersion => _petVersion;
  int get fireEdgeVersion => _fireEdgeVersion;
  int get moneyRainVersion => _moneyRainVersion;

  /// Builds a gentle mindful pause reminder message shown before confirming a
  /// withdrawal ("แคะกระปุก"), rotating across multiple empathetic Thai prompts.
  String buildWithdrawReminderMessage({
    required int amount,
    String? reasonTag,
  }) {
    final jar = currentJar;
    final afterBalance = (jar.totalAmount - amount).clamp(0, jar.totalAmount);
    final afterRemainingToGoal =
        jar.goalAmount > afterBalance ? jar.goalAmount - afterBalance : 0;
    final beforePct = (jar.progress * 100).round();
    final afterPct = jar.goalAmount > 0
        ? ((afterBalance / jar.goalAmount).clamp(0.0, 1.0) * 100).round()
        : 0;
    final amtText = formatBaht(amount);
    final remGoalText = formatBaht(afterRemainingToGoal);
    final afterBalText = formatBaht(afterBalance);
    final reasonSuffix = (reasonTag != null && reasonTag.trim().isNotEmpty)
        ? ' สำหรับ "$reasonTag"'
        : '';

    final prompts = <String>[
      if (afterRemainingToGoal > 0)
        'ถ้าถอน $amtText จะเหลืออีก $remGoalText ถึงเป้าหมายนะ ยืนยันไหม? 🥺'
      else
        'ถ้าถอน $amtText ยอดในกระปุกจะเหลือ $afterBalText นะ แน่ใจไหม? 🥺',
      'น้องหมูอุตส่าห์ช่วยเก็บมาตั้งนาน ลองคิดอีกทีนะ ถ้าถอน $amtText$reasonSuffix จะเหลือยอด $afterBalText ยืนยันจะแคะไหม?',
      'ช้าก่อนนะคนเก่ง~ ตอนนี้ออมมาได้ $beforePct% แล้ว ถ้าแคะออก $amtText จะลดเหลือ $afterPct% ยังอยากถอนอยู่ไหม?',
      if (afterRemainingToGoal > 0)
        'ฮึบไว้ก่อนได้ไหมนะ... ถ้าถอน $amtText ตอนนี้จะต้องเก็บเพิ่มอีก $remGoalText ถึงจะครบเป้า "${jar.name}" ยืนยันไหม?'
      else
        'ฮึบไว้ก่อนได้ไหมนะ... แคะกระปุก $amtText ออกตอนนี้ น้องหมูจะท้องแฟบลงนะ ยืนยันไหม?',
      if (amount > 500)
        'โห ถอนตั้ง $amtText เลยเหรอ น้องหมูจะร้องไห้แล้วนะ 😭 ถ้าจำเป็นจริงๆ กดยืนยันได้เลย เดี๋ยวค่อยกลับมาออมใหม่กัน!'
      else
        'ถ้าเป็นเรื่องจำเป็นน้องหมูเข้าใจนะ 💗 ถอน $amtText แล้วจะเหลือ $afterBalText ยืนยันการแคะกระปุกไหม?',
      if (afterBalance == 0)
        'ถ้าถอน $amtText กระปุก "${jar.name}" จะเหลือ ฿0 เลยนะ! ลองเว้นไว้ติดกระปุกนิดนึงไหม หรือยืนยันถอนทั้งหมดเลย?'
      else
        'ลองหายใจลึกๆ 3 วิก่อนนะ~ ถอน $amtText$reasonSuffix แล้วยอดจะเหลือ $afterBalText ยืนยันไหม?',
    ];

    final message = prompts[_withdrawPromptIndex % prompts.length];
    _withdrawPromptIndex++;
    return message;
  }

  /// Updates the currently hovered coin, banknote, or cash check so the 3D
  /// piggy can look up eagerly toward it.
  void setHoveredMoney(MoneyItem? item, {double normalizedX = 0.0}) {
    if (_hoveredItem?.id == item?.id && _hoverNormalizedX == normalizedX) {
      return;
    }
    _hoveredItem = item;
    _hoverNormalizedX = normalizedX.clamp(-1.0, 1.0);

    if (_mood == PigMood.idle || _mood == PigMood.curious) {
      _mood = item != null ? PigMood.curious : PigMood.idle;
    }
    notifyListeners();
  }

  /// Switches the currently centered active piggy bank on the Home screen.
  void setActiveJarIndex(int index) {
    if (index == _repository.activeJarIndex ||
        index < 0 ||
        index >= _repository.activeJars.length) {
      return;
    }
    _repository.setActiveJarIndex(index);
    _selectedJarId = _repository.currentJar.id;
    _moodResetTimer?.cancel();
    _bubbleResetTimer?.cancel();
    _mood = _hoveredItem != null ? PigMood.curious : PigMood.idle;
    _cheerMessage = null;
    notifyListeners();
  }

  void setActiveJarById(String jarId) {
    if (_repository.setActiveJarById(jarId)) {
      _selectedJarId = jarId;
      notifyListeners();
    }
  }

  /// Creates an additional active piggy bank running simultaneously alongside
  /// existing active piggy banks.
  PiggyBankJar createActiveJar({
    required String name,
    required int goalAmount,
    String category = 'ออมทั่วไป',
    DateTime? targetDate,
    PigSkin? skin,
  }) {
    final created = _repository.createActiveJar(
      name: name,
      goalAmount: goalAmount,
      category: category,
      targetDate: targetDate,
      skin: skin,
    );
    _selectedJarId = created.id;
    _petVersion++;
    _mood = PigMood.happy;
    _cheerMessage = 'สร้างกระปุก "${created.name}" แล้ว! 🐷✨';
    _scheduleMoodReset(const Duration(milliseconds: 1800));
    _scheduleBubbleReset(const Duration(milliseconds: 2400));
    if (created.targetDate != null) {
      unawaited(notificationService?.scheduleJarDeadlineReminder(created));
    }
    notifyListeners();
    return created;
  }

  /// Finalizes a deposit once the animated money drops into the piggy slot,
  /// triggering joy animations and checking for new skin/accessory unlocks.
  void completeDeposit(MoneyItem item) {
    final beforeUnlockTotal = unlockProgressAmount;
    final wasGoalReached = isGoalReached;
    _repository.addDeposit(item);
    final afterUnlockTotal = unlockProgressAmount;

    _lastDepositedItem = item;
    _celebrationVersion++;

    final unlockAnnouncement = _detectHighestNewUnlock(
      beforeTotal: beforeUnlockTotal,
      afterTotal: afterUnlockTotal,
    );
    final justReachedGoal = !wasGoalReached && isGoalReached;

    if (unlockAnnouncement != null) {
      _hasNewUnlock = true;
    }
    if (justReachedGoal && currentJar.notificationsEnabled) {
      unawaited(
        notificationService?.showOfflineNotification(
          title: 'เย้! ออมครบเป้าหมาย "${currentJar.name}" แล้ว 🎉',
          body: 'ยอดเงินถึงเป้าหมาย ${formatBaht(currentJar.goalAmount)} เรียบร้อย เก่งมากเลย 🐷💗',
          channel: 'jar',
        ),
      );
    }
    unawaited(notificationService?.syncSummarySchedules(allJars));
    unawaited(notificationService?.refreshReengagementSchedules());

    Duration moodDuration = const Duration(milliseconds: 1950);
    Duration bubbleDuration = const Duration(milliseconds: 2600);

    if (item.value >= 1000) {
      _mood = PigMood.shockedRich;
      _moneyRainVersion++;
      _cheerMessage = unlockAnnouncement ??
          (justReachedGoal
              ? 'ถึงเป้าหมายแล้ว! เย้ๆ 🎉💸🌈'
              : _shockedRichCheers[_cheerIndex % _shockedRichCheers.length]);
      moodDuration = const Duration(milliseconds: 4200);
      bubbleDuration = const Duration(milliseconds: 4400);
    } else if (item.value >= 500) {
      _mood = PigMood.fireBlaze;
      _fireEdgeVersion++;
      _cheerMessage = unlockAnnouncement ??
          (justReachedGoal
              ? 'ถึงเป้าหมายแล้ว! ไฟลุกเลย 🔥🎉'
              : _fireBlazeCheers[_cheerIndex % _fireBlazeCheers.length]);
      moodDuration = const Duration(milliseconds: 3300);
      bubbleDuration = const Duration(milliseconds: 3500);
    } else if (item.value >= 100) {
      _mood = PigMood.heartEyes;
      _cheerMessage = unlockAnnouncement ??
          (justReachedGoal
              ? 'ถึงเป้าหมายแล้ว! รักเลยย 💖🎉'
              : _heartEyesCheers[_cheerIndex % _heartEyesCheers.length]);
      moodDuration = const Duration(milliseconds: 2800);
      bubbleDuration = const Duration(milliseconds: 3000);
    } else if (unlockAnnouncement != null) {
      _mood = PigMood.ecstatic;
      _cheerMessage = unlockAnnouncement;
    } else if (justReachedGoal) {
      _mood = PigMood.ecstatic;
      _cheerMessage = 'ถึงเป้าหมายแล้ว! เย้ๆ 🎉💗';
    } else if (item.isCashCheck) {
      _mood = PigMood.ecstatic;
      _cheerMessage =
          _cashCheckCheers[_cheerIndex % _cashCheckCheers.length];
    } else if (item.isBanknote) {
      _mood = PigMood.happy;
      _cheerMessage = _banknoteCheers[_cheerIndex % _banknoteCheers.length];
    } else {
      _mood = PigMood.happy;
      _cheerMessage = _coinCheers[_cheerIndex % _coinCheers.length];
    }
    _cheerIndex++;

    _scheduleMoodReset(moodDuration);
    _scheduleBubbleReset(bubbleDuration);
    notifyListeners();
  }

  /// Withdraws ("แคะกระปุก") from the currently focused active piggy bank,
  /// triggering a Sad (`<= ฿500`) or Crying (`> ฿500`) piggy expression while
  /// preserving wardrobe unlock progress.
  bool withdrawFromCurrentJar({
    required int amount,
    required String reasonTag,
    String? note,
  }) {
    final record = _repository.addWithdrawal(
      amount: amount,
      reasonTag: reasonTag,
      note: note,
    );
    if (record == null) {
      return false;
    }

    if (amount <= 500) {
      _mood = PigMood.sad;
      _cheerMessage =
          _sadWithdrawCheers[_cheerIndex % _sadWithdrawCheers.length];
      _scheduleMoodReset(const Duration(milliseconds: 3200));
      _scheduleBubbleReset(const Duration(milliseconds: 3500));
    } else {
      _mood = PigMood.crying;
      _cheerMessage =
          _cryingWithdrawCheers[_cheerIndex % _cryingWithdrawCheers.length];
      _scheduleMoodReset(const Duration(milliseconds: 4200));
      _scheduleBubbleReset(const Duration(milliseconds: 4500));
    }
    _cheerIndex++;
    notifyListeners();
    return true;
  }

  String? _detectHighestNewUnlock({
    required int beforeTotal,
    required int afterTotal,
  }) {
    if (beforeTotal < PigSkin.gold.unlockAmount &&
        afterTotal >= PigSkin.gold.unlockAmount) {
      return 'ปลดล็อกกระปุกหมูสีทองแล้ว! ✨💛';
    }
    if (beforeTotal < PigSkin.silver.unlockAmount &&
        afterTotal >= PigSkin.silver.unlockAmount) {
      return 'ปลดล็อกกระปุกหมูสีเงินแล้ว! ✨🩶';
    }

    String? latestAccessory;
    var highestThreshold = 0;

    for (final head in PigHeadwear.values) {
      if (head.unlockAmount > highestThreshold &&
          beforeTotal < head.unlockAmount &&
          afterTotal >= head.unlockAmount) {
        highestThreshold = head.unlockAmount;
        latestAccessory = 'ปลดล็อก ${head.badgeEmoji} ${head.label} แล้ว! ✨';
      }
    }
    for (final eye in PigEyewear.values) {
      if (eye.unlockAmount > highestThreshold &&
          beforeTotal < eye.unlockAmount &&
          afterTotal >= eye.unlockAmount) {
        highestThreshold = eye.unlockAmount;
        latestAccessory = 'ปลดล็อก ${eye.badgeEmoji} ${eye.label} แล้ว! ✨';
      }
    }
    return latestAccessory;
  }

  /// Equips an unlocked piggy bank skin on the currently active piggy bank.
  void selectSkin(PigSkin skin) {
    if (!isSkinUnlocked(skin) || customization.skin == skin) {
      return;
    }
    _repository.updateCustomization(customization.copyWith(skin: skin));
    _petVersion++;
    _mood = PigMood.happy;
    _cheerMessage = 'เปลี่ยนเป็น${skin.label}แล้ว! ✨';
    _scheduleMoodReset(const Duration(milliseconds: 1400));
    _scheduleBubbleReset(const Duration(milliseconds: 1800));
    notifyListeners();
  }

  /// Equips an unlocked headwear accessory on the currently active piggy bank.
  void selectHeadwear(PigHeadwear headwear) {
    if (!isHeadwearUnlocked(headwear) || customization.headwear == headwear) {
      return;
    }
    _repository.updateCustomization(customization.copyWith(headwear: headwear));
    _petVersion++;
    _mood = PigMood.happy;
    _cheerMessage = headwear == PigHeadwear.none
        ? 'ถอดเครื่องประดับหัวแล้ว~'
        : 'ใส่${headwear.label}แล้ว น่ารักไหม? ${headwear.badgeEmoji}';
    _scheduleMoodReset(const Duration(milliseconds: 1400));
    _scheduleBubbleReset(const Duration(milliseconds: 1800));
    notifyListeners();
  }

  /// Equips an unlocked eyewear accessory on the currently active piggy bank.
  void selectEyewear(PigEyewear eyewear) {
    if (!isEyewearUnlocked(eyewear) || customization.eyewear == eyewear) {
      return;
    }
    _repository.updateCustomization(customization.copyWith(eyewear: eyewear));
    _petVersion++;
    _mood = PigMood.happy;
    _cheerMessage = eyewear == PigEyewear.none
        ? 'ถอดแว่นแล้ว~'
        : 'ใส่${eyewear.label}แล้ว เท่สุดๆ! ${eyewear.badgeEmoji}';
    _scheduleMoodReset(const Duration(milliseconds: 1400));
    _scheduleBubbleReset(const Duration(milliseconds: 1800));
    notifyListeners();
  }

  void startBackgroundMusic() {
    if (_isMusicEnabled) {
      unawaited(_musicService?.ensurePlaying());
    }
  }

  /// Toggles looping background music on or off.
  void toggleMusic() {
    _isMusicEnabled = !_isMusicEnabled;
    if (_isMusicEnabled) {
      unawaited(_musicService?.ensurePlaying());
    } else {
      unawaited(_musicService?.pause());
    }
    notifyListeners();
  }

  /// Pauses background music when the app leaves the foreground and resumes it
  /// on return when music is enabled.
  void handleAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (_isMusicEnabled) {
          unawaited(_musicService?.ensurePlaying());
        }
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        unawaited(_musicService?.pause());
    }
  }

  void markUnlocksSeen() {
    if (!_hasNewUnlock) {
      return;
    }
    _hasNewUnlock = false;
    notifyListeners();
  }

  /// Called when the user taps directly on the 3D piggy bank.
  void petPig() {
    _petVersion++;
    _mood = PigMood.happy;
    _cheerMessage = _petCheers[_cheerIndex % _petCheers.length];
    _cheerIndex++;

    _scheduleMoodReset(const Duration(milliseconds: 1300));
    _scheduleBubbleReset(const Duration(milliseconds: 1700));
    notifyListeners();
  }

  /// Called when the user releases a long-press rubber stretch on the piggy.
  void onPigStretchReleased(double pullRatio) {
    if (pullRatio < 0.14) {
      return;
    }
    if (_mood != PigMood.heartEyes &&
        _mood != PigMood.fireBlaze &&
        _mood != PigMood.shockedRich &&
        _mood != PigMood.sad &&
        _mood != PigMood.crying) {
      _mood = PigMood.happy;
      _cheerMessage = _stretchCheers[_cheerIndex % _stretchCheers.length];
      _cheerIndex++;
      _scheduleMoodReset(const Duration(milliseconds: 1400));
      _scheduleBubbleReset(const Duration(milliseconds: 1850));
      notifyListeners();
    }
  }

  void undoLastDeposit() {
    final removed = _repository.undoLastDeposit();
    if (removed == null) {
      return;
    }
    _lastDepositedItem = _repository.records.isNotEmpty
        ? _repository.records.first.item
        : null;
    notifyListeners();
  }

  void selectJar(String jarId) {
    if (_selectedJarId == jarId) {
      return;
    }
    _selectedJarId = jarId;
    notifyListeners();
  }

  void renameCurrentJar(String name) {
    _repository.renameCurrentJar(name);
    notifyListeners();
  }

  /// Edits metadata (name, custom goal, category, deadline, skin, notification
  /// toggles) on either an active jar or an archived previous jar.
  void updateJar({
    required String jarId,
    String? name,
    int? goalAmount,
    String? category,
    DateTime? targetDate,
    bool clearTargetDate = false,
    PigSkin? skin,
    bool? notificationsEnabled,
    bool? deadlineReminderEnabled,
  }) {
    if (_repository.updateJar(
      jarId: jarId,
      name: name,
      goalAmount: goalAmount,
      category: category,
      targetDate: targetDate,
      clearTargetDate: clearTargetDate,
      skin: skin,
      notificationsEnabled: notificationsEnabled,
      deadlineReminderEnabled: deadlineReminderEnabled,
    )) {
      final edited = _repository.allJars.where((PiggyBankJar j) => j.id == jarId);
      if (edited.isNotEmpty) {
        unawaited(
          notificationService?.scheduleJarDeadlineReminder(edited.first),
        );
      }
      notifyListeners();
    }
  }

  /// Toggles notifications on/off for a specific piggy bank jar.
  void setJarNotificationsEnabled(String jarId, bool enabled) {
    updateJar(jarId: jarId, notificationsEnabled: enabled);
  }

  /// Toggles the target-date deadline reminder on/off for a specific jar.
  void setJarDeadlineReminderEnabled(String jarId, bool enabled) {
    updateJar(jarId: jarId, deadlineReminderEnabled: enabled);
  }

  /// Deletes an archived jar or an extra active jar.
  bool deleteJar(String jarId) {
    final deleted = _repository.deleteJar(jarId);
    if (!deleted) {
      return false;
    }
    if (_selectedJarId == jarId) {
      _selectedJarId = _repository.currentJar.id;
    }
    notifyListeners();
    return true;
  }

  /// Archives the current piggy bank into [previousJars] and starts a fresh
  /// active piggy bank in its slot.
  void archiveCurrentAndStartNew({
    String? nextName,
    int? nextGoal,
    String? nextCategory,
    DateTime? nextTargetDate,
  }) {
    _moodResetTimer?.cancel();
    _bubbleResetTimer?.cancel();
    _repository.archiveCurrentAndStartNew(
      nextName: nextName,
      nextGoal: nextGoal,
      nextCategory: nextCategory,
      nextTargetDate: nextTargetDate,
    );
    _lastDepositedItem = null;
    _selectedJarId = _repository.currentJar.id;
    _petVersion++;
    _mood = PigMood.happy;
    _cheerMessage = 'เริ่มออม${_repository.currentJar.name}แล้ว! 🐷✨';
    _scheduleMoodReset(const Duration(milliseconds: 1800));
    _scheduleBubbleReset(const Duration(milliseconds: 2400));
    notifyListeners();
  }

  void setGoal(int newGoal) {
    _repository.setGoal(newGoal);
    notifyListeners();
  }

  void resetPiggyBank() {
    _moodResetTimer?.cancel();
    _bubbleResetTimer?.cancel();
    _repository.clearAll();
    _selectedJarId = null;
    _lastDepositedItem = null;
    _cheerMessage = null;
    _hasNewUnlock = false;
    _mood = _hoveredItem != null ? PigMood.curious : PigMood.idle;
    notifyListeners();
  }

  void _scheduleMoodReset(Duration duration) {
    _moodResetTimer?.cancel();
    _moodResetTimer = Timer(duration, () {
      _mood = _hoveredItem != null ? PigMood.curious : PigMood.idle;
      notifyListeners();
    });
  }

  void _scheduleBubbleReset(Duration duration) {
    _bubbleResetTimer?.cancel();
    _bubbleResetTimer = Timer(duration, () {
      _cheerMessage = null;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _moodResetTimer?.cancel();
    _bubbleResetTimer?.cancel();
    unawaited(_musicService?.dispose());
    super.dispose();
  }
}
