import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/money_item.dart';
import '../../../../domain/models/pig_mood.dart';
import '../../../../domain/models/piggy_bank_jar.dart';
import '../../../core/theme/pocket_pig_theme.dart';
import '../view_models/pocket_pig_view_model.dart';
import 'widgets/cash_check_dialog.dart';
import 'widgets/fire_edge_overlay.dart';
import 'widgets/floating_money_item.dart';
import 'widgets/flying_money_overlay.dart';
import 'widgets/jar_editor_dialog.dart';
import 'widgets/liquid_glass_nav_bar.dart';
import 'widgets/money_rain_backdrop.dart';
import 'widgets/piggy_bank_3d.dart';
import 'widgets/rainbow_stage_overlay.dart';
import 'widgets/savings_details_page.dart';
import 'widgets/savings_header.dart';
import 'widgets/wardrobe_page.dart';
import 'widgets/withdraw_dialog.dart';

/// Primary interactive Pocket Pig shell with a floating Liquid Glass 3-tab
/// bottom bar:
/// 0. หน้าหลัก (multi-piggy peeking carousel + withdraw button + floating money)
/// 1. รายละเอียดการออม (active & archived jars, custom goal, deadlines, +/- history)
/// 2. แต่งตัว (dedicated 3D wardrobe showcase with free pastel & unlockable skins)
class PocketPigScreen extends StatefulWidget {
  const PocketPigScreen({super.key, required this.viewModel});

  final PocketPigViewModel viewModel;

  @override
  State<PocketPigScreen> createState() => _PocketPigScreenState();
}

class _PocketPigScreenState extends State<PocketPigScreen>
    with TickerProviderStateMixin {
  late final AnimationController _floatController;
  PageController? _jarPageController;
  double _lastViewportFraction = 0.0;

  final GlobalKey _stageKey = GlobalKey();
  final GlobalKey _slotAnchorKey = GlobalKey();
  final List<FlyingMoneyDrop> _activeDrops = <FlyingMoneyDrop>[];

  int _selectedTabIndex = 0;
  int _nextDropId = 1;
  double _pointerYaw = 0.0;
  double _pointerPitch = 0.0;
  bool _isAnimatingPage = false;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
    widget.viewModel.addListener(_syncCarouselWithViewModel);
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_syncCarouselWithViewModel);
    _floatController.dispose();
    _jarPageController?.dispose();
    for (final drop in _activeDrops) {
      drop.controller.dispose();
    }
    _activeDrops.clear();
    super.dispose();
  }

  PageController _ensurePageController(double viewportFraction) {
    if (_jarPageController == null ||
        (_lastViewportFraction - viewportFraction).abs() > 0.02) {
      _jarPageController?.dispose();
      _lastViewportFraction = viewportFraction;
      _jarPageController = PageController(
        initialPage: widget.viewModel.activeJarIndex,
        viewportFraction: viewportFraction,
      );
    }
    return _jarPageController!;
  }

  void _syncCarouselWithViewModel() {
    final controller = _jarPageController;
    if (controller == null || !controller.hasClients || _isAnimatingPage) {
      return;
    }
    final targetIndex = widget.viewModel.activeJarIndex;
    final currentPage = controller.page?.round() ?? targetIndex;
    if (currentPage != targetIndex &&
        targetIndex < widget.viewModel.activeJars.length) {
      _isAnimatingPage = true;
      controller
          .animateToPage(
            targetIndex,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
          )
          .whenComplete(() {
            _isAnimatingPage = false;
          });
    }
  }

  void _selectTab(int index) {
    if (_selectedTabIndex == index) {
      return;
    }
    if (index != 0) {
      widget.viewModel.setHoveredMoney(null);
    }
    if (index == 2) {
      widget.viewModel.markUnlocksSeen();
    }
    setState(() {
      _selectedTabIndex = index;
    });
  }

  void _handlePointerMove(PointerHoverEvent event, BoxConstraints constraints) {
    if (_selectedTabIndex != 0 ||
        constraints.maxWidth <= 0 ||
        constraints.maxHeight <= 0) {
      return;
    }
    final normX = ((event.localPosition.dx / constraints.maxWidth) - 0.5) * 2;
    final normY = ((event.localPosition.dy / constraints.maxHeight) - 0.5) * 2;
    final nextYaw = (normX * 0.24).clamp(-0.28, 0.28);
    final nextPitch = (-normY * 0.16).clamp(-0.20, 0.20);
    if ((nextYaw - _pointerYaw).abs() > 0.008 ||
        (nextPitch - _pointerPitch).abs() > 0.008) {
      setState(() {
        _pointerYaw = nextYaw;
        _pointerPitch = nextPitch;
      });
    }
  }

  Future<void> _handleCashCheckTap(
    Offset globalCenter,
    double width,
    double height,
  ) async {
    final amount = await CashCheckDialog.show(context);
    if (!mounted || amount == null || amount <= 0) {
      return;
    }
    _launchMoneyDrop(MoneyItem.cashCheck(amount), globalCenter, width, height);
  }

  Future<void> _handleWithdrawTap() async {
    final vm = widget.viewModel;
    if (vm.totalAmount <= 0) {
      HapticFeedback.lightImpact();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: PocketPigColors.textPrimary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            content: const Text(
              'กระปุกนี้ยังไม่มีเงินให้แคะนะ ลองหยอดเหรียญหรือแบงค์ก่อน! 🐷',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        );
      return;
    }

    final result = await WithdrawDialog.show(context, viewModel: vm);
    if (!mounted || result == null) {
      return;
    }
    vm.withdrawFromCurrentJar(
      amount: result.amount,
      reasonTag: result.reasonTag,
      note: result.note,
    );
  }

  Future<void> _handleCreateNewActiveJar() async {
    final vm = widget.viewModel;
    final result = await JarEditorDialog.show(
      context,
      title: 'เพิ่มกระปุกใหม่ 🐷',
      submitLabel: 'สร้างกระปุก',
      initialName: vm.defaultNextJarName,
      initialGoal: 5000,
      initialCategory: 'ออมทั่วไป',
      showSkinPicker: true,
    );
    if (!mounted || result == null) {
      return;
    }
    HapticFeedback.mediumImpact();
    vm.createActiveJar(
      name: result.name,
      goalAmount: result.goalAmount,
      category: result.category,
      targetDate: result.targetDate,
      skin: result.skin,
    );
  }

  Future<void> _handleQuickEditCurrentJar() async {
    final vm = widget.viewModel;
    final jar = vm.currentJar;
    final result = await JarEditorDialog.show(
      context,
      title: 'ตั้งค่ากระปุกปัจจุบัน',
      submitLabel: 'บันทึกการเปลี่ยนแปลง',
      initialName: jar.name,
      initialGoal: jar.goalAmount,
      initialCategory: jar.category,
      initialTargetDate: jar.targetDate,
      initialSkin: jar.skin,
      currentBalanceForPreview: jar.totalAmount,
      showSkinPicker: true,
    );
    if (!mounted || result == null) {
      return;
    }
    vm.updateJar(
      jarId: jar.id,
      name: result.name,
      goalAmount: result.goalAmount,
      category: result.category,
      targetDate: result.targetDate,
      clearTargetDate: result.clearTargetDate,
      skin: result.skin,
    );
  }

  void _launchMoneyDrop(
    MoneyItem item,
    Offset globalCenter,
    double width,
    double height,
  ) {
    final stageBox =
        _stageKey.currentContext?.findRenderObject() as RenderBox?;
    final slotBox =
        _slotAnchorKey.currentContext?.findRenderObject() as RenderBox?;

    if (stageBox == null || slotBox == null) {
      widget.viewModel.completeDeposit(item);
      return;
    }

    final startLocal = stageBox.globalToLocal(globalCenter);
    final slotGlobal = slotBox.localToGlobal(slotBox.size.center(Offset.zero));
    final slotLocal = stageBox.globalToLocal(slotGlobal);
    final isCinematic = item.value >= 1000;

    if (isCinematic) {
      HapticFeedback.mediumImpact();
    }

    final controller = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: isCinematic ? 1600 : (item.isCoin ? 470 : 540),
      ),
    );

    final drop = FlyingMoneyDrop(
      id: _nextDropId++,
      item: item,
      start: startLocal,
      slotTarget: slotLocal,
      width: width,
      height: height,
      stageSize: stageBox.size,
      controller: controller,
    );

    controller.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        if (isCinematic) {
          HapticFeedback.heavyImpact();
        } else {
          HapticFeedback.mediumImpact();
        }
        widget.viewModel.completeDeposit(item);
        if (mounted) {
          setState(() {
            _activeDrops.removeWhere((FlyingMoneyDrop d) => d.id == drop.id);
          });
        }
        controller.dispose();
      }
    });

    setState(() {
      _activeDrops.add(drop);
    });
    controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final navClearance = LiquidGlassNavBar.barHeight + bottomInset + 22.0;

    return Scaffold(
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final isCompact = constraints.maxWidth < 560;
          final isShort = constraints.maxHeight < 700;
          final availableWidth =
              math.min(constraints.maxWidth, 900.0) - (isCompact ? 28.0 : 56.0);
          final maxContentWidth = math.min(constraints.maxWidth - 36, 800.0);

          final upperGap = isCompact ? 2.0 : 8.0;
          final noteW = isCompact
              ? ((availableWidth - 52.0) / 5.0).clamp(48.0, 82.0)
              : ((availableWidth - 104.0) / 6.18).clamp(58.0, 96.0);
          final noteH = noteW * (isCompact ? 0.64 : 0.58);
          final checkW = isCompact ? 132.0 : (noteW * 1.12).clamp(66.0, 112.0);
          final checkH = isCompact ? 48.0 : noteH;
          final coinSize = ((maxContentWidth - 64) / 4).clamp(46.0, 62.0);

          final pigSize = math
              .min(
                constraints.maxWidth * (isCompact ? 0.50 : 0.33),
                constraints.maxHeight * (isShort ? 0.25 : 0.30),
              )
              .clamp(146.0, 260.0);

          final viewportFraction = isCompact ? 0.64 : 0.44;
          final pageController = _ensurePageController(viewportFraction);

          return MouseRegion(
            onHover: (PointerHoverEvent e) =>
                _handlePointerMove(e, constraints),
            onExit: (_) => setState(() {
              _pointerYaw = 0.0;
              _pointerPitch = 0.0;
            }),
            child: Stack(
              key: _stageKey,
              fit: StackFit.expand,
              children: <Widget>[
                const _PinkDreamBackdrop(),

                // Atmospheric 3D money rain behind the piggy when depositing >= ฿1,000
                Positioned.fill(
                  child: IgnorePointer(
                    child: ListenableBuilder(
                      listenable: widget.viewModel,
                      builder: (BuildContext context, Widget? child) {
                        return MoneyRainBackdrop(
                          triggerVersion: widget.viewModel.moneyRainVersion,
                        );
                      },
                    ),
                  ),
                ),

                SafeArea(
                  bottom: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 900),
                      child: ListenableBuilder(
                        listenable: widget.viewModel,
                        builder: (BuildContext context, Widget? child) {
                          final vm = widget.viewModel;

                          return Column(
                            children: <Widget>[
                              // Minimal rounded top header (brand + live savings + music)
                              Padding(
                                padding: EdgeInsets.fromLTRB(
                                  isCompact ? 14 : 28,
                                  isShort ? 8 : 14,
                                  isCompact ? 14 : 28,
                                  isShort ? 4 : 8,
                                ),
                                child: SavingsHeader(
                                  totalAmount: vm.totalAmount,
                                  isMusicEnabled: vm.isMusicEnabled,
                                  isCompact: isCompact,
                                  onToggleMusic: vm.toggleMusic,
                                ),
                              ),

                              // Active tab body (content extends underneath the floating glass bar)
                              Expanded(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeIn,
                                  transitionBuilder: (
                                    Widget child,
                                    Animation<double> animation,
                                  ) {
                                    return FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    );
                                  },
                                  child: switch (_selectedTabIndex) {
                                    0 => _buildHomeTab(
                                      key: const ValueKey<int>(0),
                                      vm: vm,
                                      isCompact: isCompact,
                                      isShort: isShort,
                                      noteW: noteW,
                                      noteH: noteH,
                                      checkW: checkW,
                                      checkH: checkH,
                                      coinSize: coinSize,
                                      upperGap: upperGap,
                                      pigSize: pigSize,
                                      pageController: pageController,
                                      bottomClearance: navClearance,
                                    ),
                                    1 => Padding(
                                      key: const ValueKey<int>(1),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: isCompact ? 14 : 28,
                                      ),
                                      child: SavingsDetailsPage(
                                        viewModel: vm,
                                        bottomClearance: navClearance,
                                        onRequestAddJar:
                                            _handleCreateNewActiveJar,
                                      ),
                                    ),
                                    _ => Padding(
                                      key: const ValueKey<int>(2),
                                      padding: EdgeInsets.symmetric(
                                        horizontal: isCompact ? 14 : 28,
                                      ),
                                      child: WardrobePage(
                                        viewModel: vm,
                                        bottomClearance: navClearance,
                                      ),
                                    ),
                                  },
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // Hand-drawn low-FPS blazing border flames framing screen edges on ฿500
                Positioned.fill(
                  child: IgnorePointer(
                    child: ListenableBuilder(
                      listenable: widget.viewModel,
                      builder: (BuildContext context, Widget? child) {
                        return FireEdgeOverlay(
                          triggerVersion: widget.viewModel.fireEdgeVersion,
                        );
                      },
                    ),
                  ),
                ),

                // Alternating rainbow stage-spotlight beams framing screen edges on >= ฿1,000
                Positioned.fill(
                  child: IgnorePointer(
                    child: ListenableBuilder(
                      listenable: widget.viewModel,
                      builder: (BuildContext context, Widget? child) {
                        return RainbowStageOverlay(
                          triggerVersion: widget.viewModel.moneyRainVersion,
                        );
                      },
                    ),
                  ),
                ),

                // Floating Apple Liquid Glass 3-tab bottom bar
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: SafeArea(
                    top: false,
                    child: ListenableBuilder(
                      listenable: widget.viewModel,
                      builder: (BuildContext context, Widget? child) {
                        final vm = widget.viewModel;
                        return LiquidGlassNavBar(
                          key: const Key('liquid_glass_nav_bar'),
                          selectedIndex: _selectedTabIndex,
                          onSelect: _selectTab,
                          items: <LiquidGlassNavItem>[
                            const LiquidGlassNavItem(
                              key: Key('nav_tab_home'),
                              label: 'หน้าหลัก',
                              icon: Icons.home_outlined,
                              activeIcon: Icons.home_rounded,
                            ),
                            const LiquidGlassNavItem(
                              key: Key('nav_tab_savings'),
                              label: 'รายละเอียดการออม',
                              icon: Icons.savings_outlined,
                              activeIcon: Icons.savings_rounded,
                            ),
                            LiquidGlassNavItem(
                              key: const Key('nav_tab_wardrobe'),
                              label: 'แต่งตัว',
                              icon: Icons.auto_awesome_outlined,
                              activeIcon: Icons.auto_awesome_rounded,
                              showBadge: vm.hasNewUnlock,
                              badgeColor: PocketPigColors.coinYellow,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),

                // Parabolic & cinematic >= ฿1,000 flyby drops into the piggy slot
                if (_activeDrops.isNotEmpty)
                  Positioned.fill(
                    child: FlyingMoneyOverlay(drops: _activeDrops),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHomeTab({
    required Key key,
    required PocketPigViewModel vm,
    required bool isCompact,
    required bool isShort,
    required double noteW,
    required double noteH,
    required double checkW,
    required double checkH,
    required double coinSize,
    required double upperGap,
    required double pigSize,
    required PageController pageController,
    required double bottomClearance,
  }) {
    final hovered = vm.hoveredItem;
    final pigYaw = hovered != null ? vm.hoverNormalizedX * 0.30 : _pointerYaw;
    final pigPitch = hovered != null ? -0.18 : _pointerPitch;
    final activeJars = vm.activeJars;
    final currentJar = vm.currentJar;
    final horizPad = isCompact ? 14.0 : 28.0;

    final upperPaperItems = isCompact
        ? vm.banknotes
        : <MoneyItem>[...vm.banknotes, vm.cashCheckLauncher];

    return Padding(
      key: key,
      padding: EdgeInsets.only(bottom: bottomClearance - 8),
      child: Column(
        children: <Widget>[
          const Spacer(flex: 1),

          // On compact screens, float the Cash Check cleanly above the banknotes
          if (isCompact) ...<Widget>[
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizPad),
              child: FloatingMoneyItem(
                key: Key('money_${vm.cashCheckLauncher.id}'),
                item: vm.cashCheckLauncher,
                floatAnimation: _floatController,
                width: checkW,
                height: checkH,
                onHoverChanged: (bool hovered) {
                  vm.setHoveredMoney(
                    hovered ? vm.cashCheckLauncher : null,
                    normalizedX: 0.0,
                  );
                },
                onTap: (MoneyItem _, Offset center) =>
                    _handleCashCheckTap(center, checkW, checkH),
              ),
            ),
            SizedBox(height: isShort ? 2 : 5),
          ],

          // Floating green banknotes (+ Cash Check on wide screens) arc
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizPad),
            child: _FloatingMoneyArc(
              items: upperPaperItems,
              floatAnimation: _floatController,
              widthForItem: (MoneyItem item) =>
                  item.isCashCheck ? checkW : noteW,
              heightForItem: (MoneyItem item) =>
                  item.isCashCheck ? checkH : noteH,
              arcDrop: isShort ? 4 : 9,
              gap: upperGap,
              onHoverChanged: (
                MoneyItem item,
                bool isHovering,
                double normX,
              ) {
                vm.setHoveredMoney(
                  isHovering ? item : null,
                  normalizedX: isHovering ? normX : 0.0,
                );
              },
              onTap: (MoneyItem item, Offset center) {
                if (item.isCashCheck) {
                  _handleCashCheckTap(center, checkW, checkH);
                } else {
                  _launchMoneyDrop(item, center, noteW, noteH);
                }
              },
            ),
          ),

          SizedBox(height: isShort ? 3 : 8),

          // Floating honey-yellow coins arc right above the 3D piggy slot
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizPad),
            child: _FloatingMoneyArc(
              items: vm.coins,
              floatAnimation: _floatController,
              widthForItem: (_) => coinSize,
              heightForItem: (_) => coinSize,
              arcDrop: isShort ? 5 : 11,
              gap: isCompact ? 10 : 22,
              onHoverChanged: (
                MoneyItem item,
                bool isHovering,
                double normX,
              ) {
                vm.setHoveredMoney(
                  isHovering ? item : null,
                  normalizedX: isHovering ? normX : 0.0,
                );
              },
              onTap: (MoneyItem item, Offset center) =>
                  _launchMoneyDrop(item, center, coinSize, coinSize),
            ),
          ),

          SizedBox(height: isShort ? 2 : 6),

          // Multi-Piggy Peeking Carousel (edge-to-edge so neighboring jars peek
          // from the left & right sides of the main piggy!)
          SizedBox(
            height: pigSize * 1.02,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                PageView.builder(
                  key: const Key('piggy_carousel_pageview'),
                  controller: pageController,
                  physics: const BouncingScrollPhysics(),
                  clipBehavior: Clip.none,
                  itemCount: activeJars.length + 1,
                  onPageChanged: (int page) {
                    if (page < activeJars.length) {
                      HapticFeedback.selectionClick();
                      vm.setActiveJarIndex(page);
                    }
                  },
                  itemBuilder: (BuildContext context, int index) {
                    final isAddSlot = index == activeJars.length;

                    return AnimatedBuilder(
                      animation: pageController,
                      builder: (BuildContext context, Widget? child) {
                        double page = vm.activeJarIndex.toDouble();
                        if (pageController.hasClients &&
                            pageController.position.haveDimensions) {
                          page = pageController.page ?? page;
                        }
                        final dist = (page - index).abs().clamp(0.0, 1.0);
                        final scale = 1.0 - dist * 0.28;
                        final opacity = (1.0 - dist * 0.28).clamp(0.55, 1.0);

                        return Center(
                          child: Opacity(
                            opacity: opacity,
                            child: Transform.scale(
                              scale: scale,
                              child: child,
                            ),
                          ),
                        );
                      },
                      child: isAddSlot
                          ? _AddJarPeekingCard(
                              size: pigSize * 0.72,
                              onTap: _handleCreateNewActiveJar,
                            )
                          : _buildCarouselPiggyItem(
                              jar: activeJars[index],
                              index: index,
                              isFocused: index == vm.activeJarIndex,
                              vm: vm,
                              pigSize: pigSize,
                              pigYaw: pigYaw,
                              pigPitch: pigPitch,
                              pageController: pageController,
                            ),
                    );
                  },
                ),
              ],
            ),
          ),

          SizedBox(height: isShort ? 4 : 8),

          // Active jar identity + Withdraw ("แคะกระปุก") action bar right below the piggy
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizPad),
            child: _BelowPiggyActionRow(
              jar: currentJar,
              activeJarsCount: activeJars.length,
              activeIndex: vm.activeJarIndex,
              onSelectJarIndex: (int idx) {
                vm.setActiveJarIndex(idx);
              },
              onEditJar: _handleQuickEditCurrentJar,
              onWithdraw: _handleWithdrawTap,
              onAddJar: _handleCreateNewActiveJar,
            ),
          ),

          const Spacer(flex: 2),

          // Compact minimal rounded goal progress pill (taps straight to Savings Details tab)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: horizPad),
            child: _BottomGoalPill(
              jar: currentJar,
              hoveredItem: vm.hoveredItem,
              onTap: () => _selectTab(1),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCarouselPiggyItem({
    required PiggyBankJar jar,
    required int index,
    required bool isFocused,
    required PocketPigViewModel vm,
    required double pigSize,
    required double pigYaw,
    required double pigPitch,
    required PageController pageController,
  }) {
    if (isFocused) {
      return PiggyBank3D(
        key: const Key('active_piggy_3d'),
        size: pigSize,
        mood: vm.mood,
        customization: jar.customization,
        targetYaw: pigYaw,
        targetPitch: pigPitch,
        celebrationVersion: vm.celebrationVersion,
        petVersion: vm.petVersion,
        slotAnchorKey: _slotAnchorKey,
        lastDepositedItem: vm.lastDepositedItem,
        cheerMessage: vm.cheerMessage,
        fullnessRatio: jar.progress,
        enableDragRotate: false,
        enableStretch: true,
        onTapPig: vm.petPig,
        onStretchReleased: vm.onPigStretchReleased,
      );
    }

    // Side peeking piggy: tapping glides it smoothly into center!
    return GestureDetector(
      key: Key('peeking_piggy_${jar.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        vm.setActiveJarIndex(index);
        if (pageController.hasClients) {
          pageController.animateToPage(
            index,
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
          );
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IgnorePointer(
            child: PiggyBank3D(
              key: Key('peeking_piggy_3d_${jar.id}'),
              size: pigSize * 0.84,
              mood: PigMood.idle,
              customization: jar.customization,
              targetYaw: index < vm.activeJarIndex ? 0.24 : -0.24,
              targetPitch: 0.0,
              celebrationVersion: 0,
              petVersion: 0,
              fullnessRatio: jar.progress,
              enableDragRotate: false,
              enableStretch: false,
              onTapPig: () {},
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: PocketPigColors.surfaceGlass,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: PocketPigColors.borderSoftPink),
            ),
            child: Text(
              '${jar.categoryEmoji} ${jar.name}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: PocketPigColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddJarPeekingCard extends StatelessWidget {
  const _AddJarPeekingCard({required this.size, required this.onTap});

  final double size;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('add_active_jar_carousel_card'),
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: PocketPigColors.surfaceGlass.withValues(alpha: 0.82),
            border: Border.all(
              color: PocketPigColors.pinkPrimary.withValues(alpha: 0.45),
              width: 2.0,
            ),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: PocketPigColors.pinkShadow,
                blurRadius: 16,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: const <Widget>[
                  Icon(
                    Icons.add_circle_rounded,
                    size: 34,
                    color: PocketPigColors.pinkPrimary,
                  ),
                  SizedBox(height: 4),
                  Text(
                    'เพิ่มกระปุก',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: PocketPigColors.textPrimary,
                    ),
                  ),
                  Text(
                    'แยกเป้าหมายใหม่',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: PocketPigColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BelowPiggyActionRow extends StatelessWidget {
  const _BelowPiggyActionRow({
    required this.jar,
    required this.activeJarsCount,
    required this.activeIndex,
    required this.onSelectJarIndex,
    required this.onEditJar,
    required this.onWithdraw,
    required this.onAddJar,
  });

  final PiggyBankJar jar;
  final int activeJarsCount;
  final int activeIndex;
  final ValueChanged<int> onSelectJarIndex;
  final VoidCallback onEditJar;
  final VoidCallback onWithdraw;
  final VoidCallback onAddJar;

  @override
  Widget build(BuildContext context) {
    final hasBalance = jar.totalAmount > 0;
    final daysLeft = jar.daysRemaining();
    final perDay = jar.requiredSavingsPerDay();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // Carousel indicator dots + quick add button when multiple jars exist
        if (activeJarsCount > 1) ...<Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              for (var i = 0; i < activeJarsCount; i++)
                GestureDetector(
                  onTap: () => onSelectJarIndex(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: i == activeIndex ? 18 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: i == activeIndex
                          ? PocketPigColors.pinkPrimary
                          : PocketPigColors.borderSoftPink,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
        ],

        // Active jar tag + Withdraw ("แคะกระปุก") pill right below the piggy
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: <Widget>[
            // Current jar name + category + daily deadline pill
            Material(
              color: PocketPigColors.surfaceGlass,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                key: const Key('home_active_jar_badge'),
                borderRadius: BorderRadius.circular(999),
                onTap: onEditJar,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: PocketPigColors.borderSoftPink,
                      width: 1.3,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        jar.categoryEmoji,
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(width: 5),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 132),
                        child: Text(
                          jar.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: PocketPigColors.textPrimary,
                          ),
                        ),
                      ),
                      if (daysLeft != null &&
                          perDay != null &&
                          perDay > 0) ...<Widget>[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: PocketPigColors.moneyGreenSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'วันละ ${formatBaht(perDay)}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: PocketPigColors.moneyGreenDark,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Dedicated "แคะกระปุก" (Withdraw) button right below the piggy!
            Material(
              color: hasBalance
                  ? const Color(0xFFFFEFEA)
                  : PocketPigColors.surfaceGlass.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                key: const Key('withdraw_pig_button'),
                borderRadius: BorderRadius.circular(999),
                onTap: onWithdraw,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: hasBalance
                          ? const Color(0xFFFFB5A6)
                          : PocketPigColors.borderSoftPink,
                      width: 1.3,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.outbox_rounded,
                        size: 15,
                        color: hasBalance
                            ? const Color(0xFFD94A3D)
                            : PocketPigColors.textMuted,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'แคะกระปุก',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: hasBalance
                              ? const Color(0xFFC83F33)
                              : PocketPigColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Quick "+ กระปุก" pill for effortless multi-jar creation
            Material(
              color: PocketPigColors.surfaceTint,
              borderRadius: BorderRadius.circular(999),
              child: InkWell(
                key: const Key('home_add_jar_button'),
                borderRadius: BorderRadius.circular(999),
                onTap: onAddJar,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: PocketPigColors.borderSoftPink,
                      width: 1.3,
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(
                        Icons.add_rounded,
                        size: 15,
                        color: PocketPigColors.pinkDeep,
                      ),
                      SizedBox(width: 2),
                      Text(
                        'กระปุกใหม่',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: PocketPigColors.pinkDeep,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FloatingMoneyArc extends StatelessWidget {
  const _FloatingMoneyArc({
    required this.items,
    required this.floatAnimation,
    required this.widthForItem,
    required this.heightForItem,
    required this.arcDrop,
    required this.gap,
    required this.onHoverChanged,
    required this.onTap,
  });

  final List<MoneyItem> items;
  final Animation<double> floatAnimation;
  final double Function(MoneyItem item) widthForItem;
  final double Function(MoneyItem item) heightForItem;
  final double arcDrop;
  final double gap;
  final void Function(MoneyItem item, bool isHovering, double normalizedX)
  onHoverChanged;
  final void Function(MoneyItem item, Offset globalCenter) onTap;

  @override
  Widget build(BuildContext context) {
    final count = items.length;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: List<Widget>.generate(count, (int index) {
        final item = items[index];
        final normX = count > 1 ? ((index / (count - 1)) * 2.0 - 1.0) : 0.0;
        final curveY = normX * normX * arcDrop;

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: gap / 2),
          child: Transform.translate(
            offset: Offset(0, curveY),
            child: FloatingMoneyItem(
              key: Key('money_${item.id}'),
              item: item,
              floatAnimation: floatAnimation,
              width: widthForItem(item),
              height: heightForItem(item),
              onHoverChanged: (bool hovered) =>
                  onHoverChanged(item, hovered, normX),
              onTap: onTap,
            ),
          ),
        );
      }),
    );
  }
}

class _BottomGoalPill extends StatelessWidget {
  const _BottomGoalPill({
    required this.jar,
    required this.hoveredItem,
    required this.onTap,
  });

  final PiggyBankJar jar;
  final MoneyItem? hoveredItem;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final daysLeft = jar.daysRemaining();
    final perDay = jar.requiredSavingsPerDay();

    final String caption;
    if (hoveredItem != null) {
      caption = switch (hoveredItem!.kind) {
        MoneyKind.coin => 'กดเพื่อหยอดเหรียญ ${hoveredItem!.label} ลงกระปุก',
        MoneyKind.banknote =>
          'กดเพื่อหยอดแบงค์ ${hoveredItem!.label} ลงกระปุก',
        MoneyKind.cashCheck => 'กดเพื่อเขียนเช็คเงินสด (กำหนดจำนวนเงินเอง)',
      };
    } else if (jar.isGoalReached) {
      caption = 'สำเร็จเป้าหมาย ${formatBaht(jar.goalAmount)} แล้ว! 🎉';
    } else if (daysLeft != null && perDay != null && perDay > 0) {
      caption =
          'เหลือ $daysLeft วัน • ออมวันละ ${formatBaht(perDay)} (เป้า ${formatBaht(jar.goalAmount)})';
    } else if (jar.depositCount == 0) {
      caption = 'ชี้หรือกดเหรียญ แบงค์ หรือเช็คเงินสดเพื่อหยอดกระปุก';
    } else {
      caption =
          'หยอดแล้ว ${jar.depositCount} ครั้ง • เป้าหมาย ${formatBaht(jar.goalAmount)}';
    }

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Material(
        color: PocketPigColors.surfaceGlass,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: PocketPigColors.borderSoftPink,
                width: 1.4,
              ),
              boxShadow: const <BoxShadow>[
                BoxShadow(
                  color: PocketPigColors.pinkShadow,
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Flexible(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 180),
                        transitionBuilder: (
                          Widget child,
                          Animation<double> animation,
                        ) {
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        },
                        child: Text(
                          caption,
                          key: ValueKey<String>(caption),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: PocketPigColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: jar.isGoalReached
                            ? PocketPigColors.moneyGreenSoft
                            : PocketPigColors.surfaceTint,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${(jar.progress * 100).round()}%',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: jar.isGoalReached
                              ? PocketPigColors.moneyGreenDark
                              : PocketPigColors.pinkDeep,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 6.5,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        const ColoredBox(color: Color(0xFFFCE2ED)),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: jar.progress),
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutCubic,
                          builder: (
                            BuildContext context,
                            double value,
                            Widget? child,
                          ) {
                            return FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: value.clamp(0.0, 1.0),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(999),
                                  gradient: const LinearGradient(
                                    colors: <Color>[
                                      PocketPigColors.pinkPrimary,
                                      PocketPigColors.moneyGreen,
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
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

class _PinkDreamBackdrop extends StatelessWidget {
  const _PinkDreamBackdrop();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            PocketPigColors.canvasTop,
            PocketPigColors.canvasMid,
            PocketPigColors.canvasBottom,
          ],
          stops: <double>[0.0, 0.56, 1.0],
        ),
      ),
      child: Stack(
        children: <Widget>[
          Positioned(
            top: -90,
            left: -70,
            child: _SoftOrb(
              size: 280,
              color: Colors.white.withValues(alpha: 0.65),
            ),
          ),
          Positioned(
            top: 90,
            right: -85,
            child: _SoftOrb(
              size: 240,
              color: const Color(0xFFFFC5DE).withValues(alpha: 0.36),
            ),
          ),
          Positioned(
            bottom: -110,
            left: -50,
            child: _SoftOrb(
              size: 270,
              color: const Color(0xFFFFB5D5).withValues(alpha: 0.28),
            ),
          ),
        ],
      ),
    );
  }
}

class _SoftOrb extends StatelessWidget {
  const _SoftOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[color, color.withValues(alpha: 0.0)],
          ),
        ),
      ),
    );
  }
}
