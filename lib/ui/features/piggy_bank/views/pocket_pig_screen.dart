import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/models/money_item.dart';
import '../../../core/theme/pocket_pig_theme.dart';
import '../view_models/pocket_pig_view_model.dart';
import 'widgets/cash_check_dialog.dart';
import 'widgets/fire_edge_overlay.dart';
import 'widgets/floating_money_item.dart';
import 'widgets/flying_money_overlay.dart';
import 'widgets/liquid_glass_nav_bar.dart';
import 'widgets/money_rain_backdrop.dart';
import 'widgets/piggy_bank_3d.dart';
import 'widgets/rainbow_stage_overlay.dart';
import 'widgets/savings_details_page.dart';
import 'widgets/savings_header.dart';
import 'widgets/wardrobe_page.dart';

/// Primary interactive Pocket Pig shell with a floating Liquid Glass 3-tab
/// bottom bar:
/// 0. หน้าหลัก (interactive 3D piggy bank + floating coins/banknotes/check)
/// 1. รายละเอียดการออม (current & previous piggy banks + per-jar analytics)
/// 2. แต่งตัว (dedicated 3D wardrobe showcase & unlockable skins/accessories)
class PocketPigScreen extends StatefulWidget {
  const PocketPigScreen({super.key, required this.viewModel});

  final PocketPigViewModel viewModel;

  @override
  State<PocketPigScreen> createState() => _PocketPigScreenState();
}

class _PocketPigScreenState extends State<PocketPigScreen>
    with TickerProviderStateMixin {
  late final AnimationController _floatController;

  final GlobalKey _stageKey = GlobalKey();
  final GlobalKey _slotAnchorKey = GlobalKey();
  final List<FlyingMoneyDrop> _activeDrops = <FlyingMoneyDrop>[];

  int _selectedTabIndex = 0;
  int _nextDropId = 1;
  double _pointerYaw = 0.0;
  double _pointerPitch = 0.0;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();
  }

  @override
  void dispose() {
    _floatController.dispose();
    for (final drop in _activeDrops) {
      drop.controller.dispose();
    }
    _activeDrops.clear();
    super.dispose();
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
    final navClearance = LiquidGlassNavBar.barHeight + bottomInset + 24.0;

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
          final coinSize = ((maxContentWidth - 64) / 4).clamp(48.0, 64.0);

          final pigSize = math
              .min(
                constraints.maxWidth * (isCompact ? 0.56 : 0.37),
                constraints.maxHeight * (isShort ? 0.28 : 0.34),
              )
              .clamp(156.0, 290.0);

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
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          isCompact ? 14 : 28,
                          isShort ? 8 : 14,
                          isCompact ? 14 : 28,
                          0,
                        ),
                        child: ListenableBuilder(
                          listenable: widget.viewModel,
                          builder: (BuildContext context, Widget? child) {
                            final vm = widget.viewModel;

                            return Column(
                              children: <Widget>[
                                // Minimal rounded top header (brand + live savings + music)
                                SavingsHeader(
                                  totalAmount: vm.totalAmount,
                                  isMusicEnabled: vm.isMusicEnabled,
                                  isCompact: isCompact,
                                  onToggleMusic: vm.toggleMusic,
                                ),
                                SizedBox(height: isShort ? 4 : 8),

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
                                        bottomClearance: navClearance,
                                      ),
                                      1 => SavingsDetailsPage(
                                        key: const ValueKey<int>(1),
                                        viewModel: vm,
                                        bottomClearance: navClearance,
                                      ),
                                      _ => WardrobePage(
                                        key: const ValueKey<int>(2),
                                        viewModel: vm,
                                        bottomClearance: navClearance,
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
    required double bottomClearance,
  }) {
    final hovered = vm.hoveredItem;
    final pigYaw = hovered != null ? vm.hoverNormalizedX * 0.30 : _pointerYaw;
    final pigPitch = hovered != null ? -0.18 : _pointerPitch;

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
            FloatingMoneyItem(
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
            SizedBox(height: isShort ? 3 : 6),
          ],

          // Floating green banknotes (+ Cash Check on wide screens) arc
          _FloatingMoneyArc(
            items: upperPaperItems,
            floatAnimation: _floatController,
            widthForItem: (MoneyItem item) =>
                item.isCashCheck ? checkW : noteW,
            heightForItem: (MoneyItem item) =>
                item.isCashCheck ? checkH : noteH,
            arcDrop: isShort ? 5 : 11,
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

          SizedBox(height: isShort ? 4 : 10),

          // Floating honey-yellow coins arc right above the 3D piggy slot
          _FloatingMoneyArc(
            items: vm.coins,
            floatAnimation: _floatController,
            widthForItem: (_) => coinSize,
            heightForItem: (_) => coinSize,
            arcDrop: isShort ? 6 : 13,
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

          SizedBox(height: isShort ? 2 : 8),

          // Hero Customizable 3D Piggy Bank Centerpiece
          PiggyBank3D(
            size: pigSize,
            mood: vm.mood,
            customization: vm.customization,
            targetYaw: pigYaw,
            targetPitch: pigPitch,
            celebrationVersion: vm.celebrationVersion,
            petVersion: vm.petVersion,
            slotAnchorKey: _slotAnchorKey,
            lastDepositedItem: vm.lastDepositedItem,
            cheerMessage: vm.cheerMessage,
            fullnessRatio: vm.goalProgress,
            onTapPig: vm.petPig,
            onStretchReleased: vm.onPigStretchReleased,
          ),

          const Spacer(flex: 2),

          // Compact minimal rounded goal progress pill (taps straight to Savings Details tab)
          _BottomGoalPill(
            totalAmount: vm.totalAmount,
            goalAmount: vm.goalAmount,
            depositCount: vm.depositCount,
            progress: vm.goalProgress,
            isGoalReached: vm.isGoalReached,
            hoveredItem: vm.hoveredItem,
            onTap: () => _selectTab(1),
          ),
        ],
      ),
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
    required this.totalAmount,
    required this.goalAmount,
    required this.depositCount,
    required this.progress,
    required this.isGoalReached,
    required this.hoveredItem,
    required this.onTap,
  });

  final int totalAmount;
  final int goalAmount;
  final int depositCount;
  final double progress;
  final bool isGoalReached;
  final MoneyItem? hoveredItem;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final String caption;
    if (hoveredItem != null) {
      caption = switch (hoveredItem!.kind) {
        MoneyKind.coin => 'กดเพื่อหยอดเหรียญ ${hoveredItem!.label} ลงกระปุก',
        MoneyKind.banknote =>
          'กดเพื่อหยอดแบงค์ ${hoveredItem!.label} ลงกระปุก',
        MoneyKind.cashCheck => 'กดเพื่อเขียนเช็คเงินสด (กำหนดจำนวนเงินเอง)',
      };
    } else if (isGoalReached) {
      caption = 'สำเร็จเป้าหมาย ${formatBaht(goalAmount)} แล้ว! 🎉';
    } else if (depositCount == 0) {
      caption = 'ชี้หรือกดเหรียญ แบงค์ หรือเช็คเงินสดเพื่อหยอดกระปุก';
    } else {
      caption = 'หยอดแล้ว $depositCount ครั้ง • เป้าหมาย ${formatBaht(goalAmount)}';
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
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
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
                            fontSize: 13,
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
                        color: isGoalReached
                            ? PocketPigColors.moneyGreenSoft
                            : PocketPigColors.surfaceTint,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${(progress * 100).round()}%',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: isGoalReached
                              ? PocketPigColors.moneyGreenDark
                              : PocketPigColors.pinkDeep,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 7,
                    child: Stack(
                      fit: StackFit.expand,
                      children: <Widget>[
                        const ColoredBox(color: Color(0xFFFCE2ED)),
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: progress),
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
