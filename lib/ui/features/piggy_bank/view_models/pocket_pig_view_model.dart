import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../data/repositories/piggy_bank_repository.dart';
import '../../../../data/services/background_music_service.dart';
import '../../../../domain/models/money_item.dart';
import '../../../../domain/models/pig_customization.dart';
import '../../../../domain/models/pig_mood.dart';
import '../../../../domain/models/piggy_bank_jar.dart';

/// ViewModel managing Pocket Pig savings state, interactive hover gaze,
/// happy piggy celebration triggers, unlockable skins/accessories, and
/// looping background music state.
class PocketPigViewModel extends ChangeNotifier {
  PocketPigViewModel({
    required this._repository,
    this._musicService,
  });

  final PiggyBankRepository _repository;
  final BackgroundMusicService? _musicService;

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
  bool _hasNewUnlock = false;
  bool _isMusicEnabled = true;
  String? _selectedJarId;

  List<MoneyItem> get coins => MoneyItem.defaultCoins;
  List<MoneyItem> get banknotes => MoneyItem.defaultBanknotes;
  MoneyItem get cashCheckLauncher => MoneyItem.cashCheckLauncher;

  int get totalAmount => _repository.totalAmount;
  int get lifetimeTotalAmount => _repository.lifetimeTotalAmount;
  int get goalAmount => _repository.goalAmount;
  List<DepositRecord> get records => _repository.records;
  int get depositCount => _repository.records.length;
  PigCustomization get customization => _repository.customization;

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

  bool isSkinUnlocked(PigSkin skin) => lifetimeTotalAmount >= skin.unlockAmount;

  bool isHeadwearUnlocked(PigHeadwear headwear) =>
      lifetimeTotalAmount >= headwear.unlockAmount;

  bool isEyewearUnlocked(PigEyewear eyewear) =>
      lifetimeTotalAmount >= eyewear.unlockAmount;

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

  double get goalProgress {
    if (goalAmount <= 0) {
      return 0;
    }
    return (totalAmount / goalAmount).clamp(0.0, 1.0);
  }

  bool get isGoalReached => totalAmount >= goalAmount && goalAmount > 0;

  PigMood get mood => _mood;
  MoneyItem? get hoveredItem => _hoveredItem;
  double get hoverNormalizedX => _hoverNormalizedX;
  MoneyItem? get lastDepositedItem => _lastDepositedItem;
  String? get cheerMessage => _cheerMessage;
  int get celebrationVersion => _celebrationVersion;
  int get petVersion => _petVersion;
  int get fireEdgeVersion => _fireEdgeVersion;
  int get moneyRainVersion => _moneyRainVersion;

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

  /// Finalizes a deposit once the animated money drops into the piggy slot,
  /// triggering joy animations and checking for new skin/accessory unlocks.
  void completeDeposit(MoneyItem item) {
    final beforeLifetime = lifetimeTotalAmount;
    final wasGoalReached = isGoalReached;
    _repository.addDeposit(item);
    final afterLifetime = lifetimeTotalAmount;

    _lastDepositedItem = item;
    _celebrationVersion++;

    final unlockAnnouncement = _detectHighestNewUnlock(
      beforeTotal: beforeLifetime,
      afterTotal: afterLifetime,
    );
    final justReachedGoal = !wasGoalReached && isGoalReached;

    if (unlockAnnouncement != null) {
      _hasNewUnlock = true;
    }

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

  /// Equips an unlocked piggy bank skin.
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

  /// Equips an unlocked headwear accessory.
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

  /// Equips an unlocked eyewear accessory.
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
        _mood != PigMood.shockedRich) {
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

  /// Archives the current piggy bank into [previousJars] and starts a fresh
  /// active piggy bank, selecting the newly created jar (or keeping history accessible).
  void archiveCurrentAndStartNew({
    String? nextName,
    int? nextGoal,
  }) {
    _moodResetTimer?.cancel();
    _bubbleResetTimer?.cancel();
    _repository.archiveCurrentAndStartNew(
      nextName: nextName,
      nextGoal: nextGoal,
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
