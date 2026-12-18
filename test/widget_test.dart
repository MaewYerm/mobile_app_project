import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pig/data/services/background_music_service.dart';
import 'package:pocket_pig/domain/models/pig_customization.dart';
import 'package:pocket_pig/domain/models/pig_mood.dart';
import 'package:pocket_pig/main.dart';
import 'package:pocket_pig/ui/features/piggy_bank/views/widgets/piggy_bank_3d.dart';

class _FakeBackgroundMusicService implements BackgroundMusicService {
  int ensurePlayingCalls = 0;
  int pauseCalls = 0;
  int disposeCalls = 0;
  bool isPlaying = false;

  @override
  Future<void> ensurePlaying() async {
    ensurePlayingCalls++;
    isPlaying = true;
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
    isPlaying = false;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
    isPlaying = false;
  }
}

void main() {
  testWidgets(
      'Pocket Pig renders floating coins, banknotes, cash check, and 3D piggy',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const PocketPigApp());
    await tester.pump();

    expect(find.byKey(const Key('pocket_pig_brand_logo')), findsOneWidget);
    expect(find.byKey(const Key('total_savings_text')), findsOneWidget);
    expect(find.byKey(const Key('liquid_glass_nav_bar')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_home')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_savings')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_wardrobe')), findsOneWidget);
    // Wardrobe & history buttons were moved from the top header into the Liquid Glass bottom bar
    expect(find.byKey(const Key('wardrobe_button')), findsNothing);
    expect(find.byKey(const Key('history_button')), findsNothing);
    expect(find.text('฿0'), findsOneWidget);
    expect(find.byType(PiggyBank3D), findsOneWidget);

    for (final id in const <String>[
      'money_coin_1',
      'money_coin_2',
      'money_coin_5',
      'money_coin_10',
      'money_note_20',
      'money_note_50',
      'money_note_100',
      'money_note_500',
      'money_note_1000',
      'money_cash_check',
    ]) {
      expect(find.byKey(Key(id)), findsOneWidget);
    }
  });

  testWidgets('Hovering over coin, banknote, and cash check enlarges them',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const PocketPigApp());
    await tester.pump();

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);

    // Hover over ฿100 banknote
    final noteFinder = find.byKey(const Key('money_note_100'));
    await mouse.moveTo(tester.getCenter(noteFinder));
    await tester.pump(const Duration(milliseconds: 250));

    final hoveredNoteScale = tester.widget<AnimatedScale>(
      find.descendant(of: noteFinder, matching: find.byType(AnimatedScale)),
    );
    expect(hoveredNoteScale.scale, greaterThan(1.15));
    expect(find.text('กดเพื่อหยอดแบงค์ ฿100 ลงกระปุก'), findsOneWidget);

    // Hover over floating Cash Check
    final checkFinder = find.byKey(const Key('money_cash_check'));
    await mouse.moveTo(tester.getCenter(checkFinder));
    await tester.pump(const Duration(milliseconds: 250));

    final hoveredCheckScale = tester.widget<AnimatedScale>(
      find.descendant(of: checkFinder, matching: find.byType(AnimatedScale)),
    );
    expect(hoveredCheckScale.scale, greaterThan(1.15));
    expect(
      find.text('กดเพื่อเขียนเช็คเงินสด (กำหนดจำนวนเงินเอง)'),
      findsOneWidget,
    );

    // Hover over ฿10 coin
    final coinFinder = find.byKey(const Key('money_coin_10'));
    await mouse.moveTo(tester.getCenter(coinFinder));
    await tester.pump(const Duration(milliseconds: 250));

    final hoveredCoinScale = tester.widget<AnimatedScale>(
      find.descendant(of: coinFinder, matching: find.byType(AnimatedScale)),
    );
    expect(hoveredCoinScale.scale, greaterThan(1.15));
    expect(find.text('กดเพื่อหยอดเหรียญ ฿10 ลงกระปุก'), findsOneWidget);
  });

  testWidgets('Tapping coin and banknote deposits into 3D piggy and cheers',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const PocketPigApp());
    await tester.pump();

    // Drop ฿10 coin
    await tester.tap(find.byKey(const Key('money_coin_10')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 520));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    expect(find.text('฿10'), findsOneWidget);

    // Drop ฿100 banknote
    await tester.tap(find.byKey(const Key('money_note_100')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    expect(find.text('฿110'), findsOneWidget);

    final pigWidget = tester.widget<PiggyBank3D>(find.byType(PiggyBank3D));
    expect(pigWidget.celebrationVersion, 2);
    expect(pigWidget.mood, PigMood.heartEyes);
    expect(pigWidget.cheerMessage, isNotNull);

    // Switch to Savings Details tab and verify deposit records appear
    await tester.tap(find.byKey(const Key('nav_tab_savings')));
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.text('หยอดแบงค์ ฿100'), findsOneWidget);
    expect(find.text('หยอดเหรียญ ฿10'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets(
      'Cash check custom deposit unlocks accessories, silver (10k), and gold (100k)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const PocketPigApp());
    await tester.pump();

    // 1. Tap floating cash check and deposit ฿10,000
    await tester.tap(find.byKey(const Key('money_cash_check')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.enterText(
      find.byKey(const Key('cash_check_amount_input')),
      '10000',
    );
    await tester.tap(find.byKey(const Key('cash_check_submit_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();
    // >= ฿1,000 uses the 1600ms cinematic swoop flyby animation
    await tester.pump(const Duration(milliseconds: 1650));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    expect(find.text('฿10,000'), findsOneWidget);

    // 2. Switch to Wardrobe tab: Silver + accessories unlocked, Gold still locked
    await tester.tap(find.byKey(const Key('nav_tab_wardrobe')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));

    // Attempt tapping locked gold skin — should stay pink
    await tester.ensureVisible(find.byKey(const Key('skin_gold')));
    await tester.tap(find.byKey(const Key('skin_gold')));
    await tester.pump();
    expect(
      tester.widget<PiggyBank3D>(find.byType(PiggyBank3D)).customization.skin,
      PigSkin.pink,
    );

    // Equip unlocked silver skin, flower headwear, and sunglasses eyewear
    await tester.ensureVisible(find.byKey(const Key('skin_silver')));
    await tester.tap(find.byKey(const Key('skin_silver')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('head_flower')));
    await tester.tap(find.byKey(const Key('head_flower')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('eye_sunglasses')));
    await tester.tap(find.byKey(const Key('eye_sunglasses')));
    await tester.pump();

    final equippedPig = tester.widget<PiggyBank3D>(find.byType(PiggyBank3D));
    expect(equippedPig.customization.skin, PigSkin.silver);
    expect(equippedPig.customization.headwear, PigHeadwear.flower);
    expect(equippedPig.customization.eyewear, PigEyewear.sunglasses);

    // Switch back to Home tab
    await tester.tap(find.byKey(const Key('nav_tab_home')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));

    // 3. Deposit another ฿90,000 via cash check -> total ฿100,000 unlocks Gold skin
    await tester.tap(find.byKey(const Key('money_cash_check')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(
      find.byKey(const Key('cash_check_amount_input')),
      '90000',
    );
    await tester.tap(find.byKey(const Key('cash_check_submit_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1650));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    expect(find.text('฿100,000'), findsOneWidget);

    // Open Wardrobe tab and equip Gold skin + cute glasses
    await tester.tap(find.byKey(const Key('nav_tab_wardrobe')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    await tester.ensureVisible(find.byKey(const Key('skin_gold')));
    await tester.tap(find.byKey(const Key('skin_gold')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('eye_cute_glasses')));
    await tester.tap(find.byKey(const Key('eye_cute_glasses')));
    await tester.pump();

    final goldPig = tester.widget<PiggyBank3D>(find.byType(PiggyBank3D));
    expect(goldPig.customization.skin, PigSkin.gold);
    expect(goldPig.customization.eyewear, PigEyewear.cuteGlasses);

    await tester.pump(const Duration(seconds: 8));
  });

  testWidgets('Responsive mobile layout renders cleanly with zero overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const PocketPigApp());
    await tester.pump(const Duration(milliseconds: 200));

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('money_note_20')), findsOneWidget);
    expect(find.byKey(const Key('money_note_50')), findsOneWidget);
    expect(find.byKey(const Key('money_note_100')), findsOneWidget);
    expect(find.byKey(const Key('money_note_500')), findsOneWidget);
    expect(find.byKey(const Key('money_note_1000')), findsOneWidget);
    expect(find.byKey(const Key('money_cash_check')), findsOneWidget);
    expect(find.byKey(const Key('music_toggle_button')), findsOneWidget);
    expect(find.byKey(const Key('liquid_glass_nav_bar')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_home')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_savings')), findsOneWidget);
    expect(find.byKey(const Key('nav_tab_wardrobe')), findsOneWidget);
    expect(find.byType(PiggyBank3D), findsOneWidget);

    // Simulate Android soft keyboard opening (bottom viewInset) -> must NOT overflow Home stage
    tester.view.viewInsets = const FakeViewPadding(bottom: 340);
    addTearDown(tester.view.resetViewInsets);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.takeException(), isNull);
    tester.view.resetViewInsets();
    await tester.pump();

    // Switch through Savings Details and Wardrobe tabs on compact mobile with zero overflow
    await tester.tap(find.byKey(const Key('nav_tab_savings')));
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.byKey(const Key('savings_details_scroll')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const Key('nav_tab_wardrobe')));
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.byKey(const Key('wardrobe_page_scroll')), findsOneWidget);
    expect(find.byType(PiggyBank3D), findsOneWidget);
  });

  testWidgets(
      'Background music auto-starts, toggles via header button, and respects lifecycle',
      (WidgetTester tester) async {
    final fakeMusic = _FakeBackgroundMusicService();

    await tester.pumpWidget(PocketPigApp(musicService: fakeMusic));
    await tester.pump();

    expect(fakeMusic.ensurePlayingCalls, 1);
    expect(fakeMusic.isPlaying, isTrue);
    expect(find.byKey(const Key('music_icon_on')), findsOneWidget);

    // Toggle music off
    await tester.tap(find.byKey(const Key('music_toggle_button')));
    await tester.pump();

    expect(fakeMusic.pauseCalls, 1);
    expect(fakeMusic.isPlaying, isFalse);
    expect(find.byKey(const Key('music_icon_off')), findsOneWidget);

    // Background then foreground while muted should keep music paused
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(fakeMusic.ensurePlayingCalls, 1);
    expect(fakeMusic.isPlaying, isFalse);

    // Toggle music back on
    await tester.tap(find.byKey(const Key('music_toggle_button')));
    await tester.pump();

    expect(fakeMusic.ensurePlayingCalls, 2);
    expect(fakeMusic.isPlaying, isTrue);
    expect(find.byKey(const Key('music_icon_on')), findsOneWidget);

    // Background pauses music, returning to foreground resumes it
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(fakeMusic.isPlaying, isFalse);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(fakeMusic.ensurePlayingCalls, 3);
    expect(fakeMusic.isPlaying, isTrue);

    // Verify disposal cleans up audio resources
    await tester.pumpWidget(const SizedBox.shrink());
    expect(fakeMusic.disposeCalls, 1);
  });

  testWidgets('Bundled background music asset loads cleanly from asset bundle',
      (WidgetTester tester) async {
    final data = await rootBundle.load('assets/audio/cat_friend.mp3');
    expect(data.lengthInBytes, greaterThan(1000000));
  });

  testWidgets('Depositing ฿100 triggers 3D heart-eyes emotion smoothly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('money_note_100')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    final pigWidget = tester.widget<PiggyBank3D>(find.byType(PiggyBank3D));
    expect(pigWidget.mood, PigMood.heartEyes);
    expect(find.byKey(const Key('fire_edge_overlay_active')), findsNothing);
    expect(find.byKey(const Key('rainbow_stage_overlay_active')), findsNothing);
    expect(find.byKey(const Key('money_rain_backdrop_active')), findsNothing);

    // Pump across heartbeat and floating mini-hearts animation frames
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(tester.takeException(), isNull);

    // Wait for heart-eyes emotion to smoothly settle back to idle
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.widget<PiggyBank3D>(find.byType(PiggyBank3D)).mood,
      PigMood.idle,
    );
  });

  testWidgets(
      'Depositing ฿500 triggers hand-drawn fire eyes, body flames, and screen-edge fire',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('money_note_500')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    final pigWidget = tester.widget<PiggyBank3D>(find.byType(PiggyBank3D));
    expect(pigWidget.mood, PigMood.fireBlaze);
    expect(find.byKey(const Key('fire_edge_overlay_active')), findsOneWidget);
    expect(find.byKey(const Key('rainbow_stage_overlay_active')), findsNothing);
    expect(find.byKey(const Key('money_rain_backdrop_active')), findsNothing);

    // Pump across low-FPS stepped hand-drawn flame keyframes
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 140));
    }
    expect(tester.takeException(), isNull);

    // Wait for fire mood & 3.5s screen-edge flames to settle cleanly
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      tester.widget<PiggyBank3D>(find.byType(PiggyBank3D)).mood,
      PigMood.idle,
    );
    expect(find.byKey(const Key('fire_edge_overlay_active')), findsNothing);
  });

  testWidgets(
      'Depositing ฿1,000 triggers cinematic blur flyby, rainbow aura, 3D dollar eyes, and floor-piling money rain',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    // Tap the ฿1,000 banknote directly to launch cinematic slow-mo flyby
    await tester.tap(find.byKey(const Key('money_note_1000')));
    await tester.pump();

    // Mid-flyby (~560ms): blurred depth-of-field backdrop is active while giant bill swoops past
    await tester.pump(const Duration(milliseconds: 560));
    expect(find.byKey(const Key('cinematic_drop_blur')), findsOneWidget);
    expect(find.text('฿0'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Late swoop (~1420ms total): blur clears cleanly right before coin-slot plunge
    await tester.pump(const Duration(milliseconds: 860));
    expect(find.byKey(const Key('cinematic_drop_blur')), findsNothing);

    // Finish plunge (~1700ms total): deposit lands -> shocked dollar eyes + rainbow aura + grand money rain
    await tester.pump(const Duration(milliseconds: 280));
    await tester.pump();
    // Let SavingsHeader rolling counter animate to ฿1,000
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('฿1,000'), findsOneWidget);
    final pigWidget = tester.widget<PiggyBank3D>(find.byType(PiggyBank3D));
    expect(pigWidget.mood, PigMood.shockedRich);
    expect(find.byKey(const Key('money_rain_backdrop_active')), findsOneWidget);
    expect(find.byKey(const Key('rainbow_stage_overlay_active')), findsOneWidget);
    expect(find.byKey(const Key('fire_edge_overlay_active')), findsNothing);

    // Pump across rainbow aura, stage spotlights, shock bulge, 3D "$" spin, falling bills, and floor pile landing
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(tester.takeException(), isNull);

    // At ~5.45s into the 7.8s rain, rainbow stage spotlights (4.6s) have dimmed smoothly
    // while the cash pile is still resting visibly on the floor!
    await tester.pump(const Duration(milliseconds: 2000));
    expect(find.byKey(const Key('rainbow_stage_overlay_active')), findsNothing);
    expect(find.byKey(const Key('money_rain_backdrop_active')), findsOneWidget);
    expect(tester.takeException(), isNull);

    // After 8s total, shock mood and floor cash pile finish dissolving cleanly
    await tester.pump(const Duration(seconds: 3));
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      tester.widget<PiggyBank3D>(find.byType(PiggyBank3D)).mood,
      PigMood.idle,
    );
    expect(find.byKey(const Key('rainbow_stage_overlay_active')), findsNothing);
    expect(find.byKey(const Key('money_rain_backdrop_active')), findsNothing);
  });

  testWidgets(
      'Cash check >= ฿1,000 also triggers cinematic blur flyby and shocked rich emotion',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('money_cash_check')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(
      find.byKey(const Key('cash_check_amount_input')),
      '2500',
    );
    await tester.tap(find.byKey(const Key('cash_check_submit_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();

    // Verify slow-mo blur appears on compact portrait mobile too
    await tester.pump(const Duration(milliseconds: 560));
    expect(find.byKey(const Key('cinematic_drop_blur')), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1150));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(find.text('฿2,500'), findsOneWidget);
    expect(
      tester.widget<PiggyBank3D>(find.byType(PiggyBank3D)).mood,
      PigMood.shockedRich,
    );
    expect(find.byKey(const Key('money_rain_backdrop_active')), findsOneWidget);
    expect(find.byKey(const Key('rainbow_stage_overlay_active')), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(seconds: 8));
  });

  testWidgets('Long-pressing and pulling piggy stretches and snaps back elastically',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    final pigCenter = tester.getCenter(find.byType(PiggyBank3D));
    final gesture = await tester.startGesture(pigCenter);
    // Hold past the 300ms long-press stretch activation threshold
    await tester.pump(const Duration(milliseconds: 360));

    // Pull the piggy outward in steps like rubber
    for (var i = 0; i < 6; i++) {
      await gesture.moveBy(const Offset(18, -10));
      await tester.pump(const Duration(milliseconds: 32));
    }

    // Release so the elastic damped spring snaps back with rebound oscillations
    await gesture.up();
    await tester.pump();

    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }

    final pigWidget = tester.widget<PiggyBank3D>(find.byType(PiggyBank3D));
    expect(pigWidget.cheerMessage, isNotNull);
    expect(tester.takeException(), isNull);

    // Allow stretch cheer timers to finish cleanly
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets(
      'Rapid mouse hover sweep across floating money items never throws duplicate keys',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);

    final note100 = tester.getCenter(find.byKey(const Key('money_note_100')));
    final note500 = tester.getCenter(find.byKey(const Key('money_note_500')));
    const emptySpot = Offset(10, 10);

    // Rapidly sweep mouse enter -> exit -> enter within < 180ms AnimatedSwitcher window
    await mouse.moveTo(note100);
    await tester.pump(const Duration(milliseconds: 40));
    await mouse.moveTo(emptySpot);
    await tester.pump(const Duration(milliseconds: 40));
    await mouse.moveTo(note500);
    await tester.pump(const Duration(milliseconds: 40));
    await mouse.moveTo(emptySpot);
    await tester.pump(const Duration(milliseconds: 40));
    await mouse.moveTo(note100);
    await tester.pump(const Duration(milliseconds: 40));
    await mouse.moveTo(emptySpot);
    await tester.pump(const Duration(milliseconds: 300));

    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Savings Details tab supports archiving current piggy bank and selecting per-jar details',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    // Deposit ฿100 into Jar #1
    await tester.tap(find.byKey(const Key('money_note_100')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    // Switch to Savings Details tab
    await tester.tap(find.byKey(const Key('nav_tab_savings')));
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.byKey(const Key('jar_selector_jar_1')), findsOneWidget);
    expect(find.byKey(const Key('previous_jars_empty_hint')), findsOneWidget);
    expect(find.text('หยอดแบงค์ ฿100'), findsOneWidget);

    // Archive Jar #1 and start Jar #2 named "ทริปญี่ปุ่น"
    await tester.ensureVisible(find.byKey(const Key('archive_jar_button')));
    await tester.tap(find.byKey(const Key('archive_jar_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.enterText(
      find.byKey(const Key('jar_editor_name_input')),
      'ทริปญี่ปุ่น',
    );
    await tester.tap(find.byKey(const Key('jar_editor_submit_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Both current Jar #2 ("ทริปญี่ปุ่น") and previous Jar #1 appear in selector
    expect(find.byKey(const Key('jar_selector_jar_2')), findsOneWidget);
    expect(find.byKey(const Key('jar_selector_jar_1')), findsOneWidget);
    expect(find.byKey(const Key('previous_jars_empty_hint')), findsNothing);
    expect(find.text('สะสมรวม ฿100'), findsOneWidget);

    // Custom goal amount on active Jar #2 -> ฿3,500
    await tester.ensureVisible(find.byKey(const Key('custom_goal_button')));
    await tester.tap(find.byKey(const Key('custom_goal_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.enterText(find.byKey(const Key('custom_goal_input')), '3500');
    await tester.tap(find.byKey(const Key('custom_goal_save_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('/ เป้าหมาย ฿3,500'), findsOneWidget);

    // Switch to Home tab and deposit ฿50 into Jar #2 ("ทริปญี่ปุ่น")
    await tester.tap(find.byKey(const Key('nav_tab_home')));
    await tester.pump(const Duration(milliseconds: 320));
    await tester.tap(find.byKey(const Key('money_note_50')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    // Return to Savings Details tab -> verify lifetime total ฿150 & current Jar #2 has ฿50
    await tester.tap(find.byKey(const Key('nav_tab_savings')));
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.text('สะสมรวม ฿150'), findsOneWidget);
    expect(find.text('หยอดแบงค์ ฿50'), findsOneWidget);
    expect(find.text('หยอดแบงค์ ฿100'), findsNothing);

    // Select previous Jar #1 -> verify detail card & deposit list switch to Jar #1 (฿100)
    await tester.tap(find.byKey(const Key('jar_selector_jar_1')));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(const Key('selected_jar_detail_jar_1')), findsOneWidget);
    expect(find.text('หยอดแบงค์ ฿100'), findsOneWidget);
    expect(find.text('หยอดแบงค์ ฿50'), findsNothing);

    // Edit archived Jar #1 name & goal
    await tester.tap(find.byKey(const Key('edit_jar_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.enterText(
      find.byKey(const Key('jar_editor_name_input')),
      'กระปุกเก่าที่แก้แล้ว',
    );
    await tester.tap(find.byKey(const Key('jar_editor_submit_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('กระปุกเก่าที่แก้แล้ว'), findsOneWidget);

    // Delete archived Jar #1 -> removed from selector, active Jar #2 remains
    await tester.tap(find.byKey(const Key('delete_jar_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.byKey(const Key('confirm_delete_jar_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byKey(const Key('jar_selector_jar_1')), findsNothing);
    expect(find.byKey(const Key('selected_jar_detail_jar_2')), findsOneWidget);

    // Verify lifetime unlock (flower at ฿100 from deleted Jar #1) is STILL preserved in Wardrobe tab
    await tester.tap(find.byKey(const Key('nav_tab_wardrobe')));
    await tester.pump(const Duration(milliseconds: 320));
    await tester.ensureVisible(find.byKey(const Key('head_flower')));
    await tester.tap(find.byKey(const Key('head_flower')));
    await tester.pump();
    expect(
      tester.widget<PiggyBank3D>(find.byType(PiggyBank3D)).customization.headwear,
      PigHeadwear.flower,
    );
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('Free pastel piggy bank skins can be equipped immediately at ฿0',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    await tester.tap(find.byKey(const Key('nav_tab_wardrobe')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));

    for (final skin in const <PigSkin>[
      PigSkin.mint,
      PigSkin.peach,
      PigSkin.lavender,
      PigSkin.aqua,
    ]) {
      await tester.ensureVisible(find.byKey(Key(skin.id)));
      await tester.tap(find.byKey(Key(skin.id)));
      await tester.pump();
      expect(
        tester
            .widget<PiggyBank3D>(
              find.byKey(const Key('wardrobe_preview_piggy_3d')),
            )
            .customization
            .skin,
        skin,
      );
    }
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets(
      'Withdraw (แคะกระปุก) triggers sad (<=500) & crying (>500), shows mindful reminder, filters +/- history, and preserves unlock progress',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    // Deposit ฿1,000 (unlocks sunglasses at ฿1,000)
    await tester.tap(find.byKey(const Key('money_note_1000')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('฿1,000'), findsOneWidget);

    // 1. Withdraw ฿300 (<= 500) with reason "ค่าอาหาร" & note -> Sad mood
    await tester.tap(find.byKey(const Key('withdraw_pig_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.enterText(
      find.byKey(const Key('withdraw_amount_input')),
      '300',
    );
    await tester.tap(find.byKey(const Key('withdraw_reason_ค่าอาหาร')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('withdraw_note_input')),
      'ก๋วยเตี๋ยว',
    );
    await tester.tap(find.byKey(const Key('withdraw_next_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Verify mindful reminder step appears before confirmation
    expect(
      find.byKey(const Key('withdraw_mindful_reminder_box')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('withdraw_confirm_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    expect(find.text('฿700'), findsOneWidget);
    expect(
      tester.widget<PiggyBank3D>(find.byKey(const Key('active_piggy_3d'))).mood,
      PigMood.sad,
    );

    // Pump across sad eyes & tear bead animation frames
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(tester.takeException(), isNull);

    // 2. Withdraw ฿600 (> 500) with reason "ฉุกเฉิน" -> Crying mood
    await tester.tap(find.byKey(const Key('withdraw_pig_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.enterText(
      find.byKey(const Key('withdraw_amount_input')),
      '600',
    );
    await tester.tap(find.byKey(const Key('withdraw_reason_ฉุกเฉิน')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('withdraw_next_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(
      find.byKey(const Key('withdraw_mindful_reminder_box')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('withdraw_confirm_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    expect(find.text('฿100'), findsOneWidget);
    expect(
      tester.widget<PiggyBank3D>(find.byKey(const Key('active_piggy_3d'))).mood,
      PigMood.crying,
    );

    // Pump across streaming 3D tears animation frames
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 120));
    }
    expect(tester.takeException(), isNull);

    // 3. Verify separated unlock progress: Sunglasses (฿1,000) STILL unlocked even at ฿100 balance!
    await tester.tap(find.byKey(const Key('nav_tab_wardrobe')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));
    await tester.ensureVisible(find.byKey(const Key('eye_sunglasses')));
    await tester.tap(find.byKey(const Key('eye_sunglasses')));
    await tester.pump();
    expect(
      tester
          .widget<PiggyBank3D>(
            find.byKey(const Key('wardrobe_preview_piggy_3d')),
          )
          .customization
          .eyewear,
      PigEyewear.sunglasses,
    );

    // 4. Verify Savings Details shows +/- history with reason, note, and working filters
    await tester.tap(find.byKey(const Key('nav_tab_savings')));
    await tester.pump(const Duration(milliseconds: 320));
    expect(find.text('-฿300'), findsOneWidget);
    expect(find.text('-฿600'), findsOneWidget);
    expect(find.text('โน้ต: ก๋วยเตี๋ยว'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('history_filter_deposits')));
    await tester.tap(find.byKey(const Key('history_filter_deposits')));
    await tester.pump();
    expect(find.text('+฿1,000'), findsOneWidget);
    expect(find.text('-฿300'), findsNothing);

    await tester.tap(find.byKey(const Key('history_filter_withdrawals')));
    await tester.pump();
    expect(find.text('-฿300'), findsOneWidget);
    expect(find.text('-฿600'), findsOneWidget);
    expect(find.text('+฿1,000'), findsNothing);

    await tester.pump(const Duration(seconds: 8));
  });

  testWidgets(
      'Multiple simultaneous active jars peek on Home carousel with custom category and daily target calculation',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    // Create 2nd simultaneous active jar via Home "+ กระปุกใหม่" button
    await tester.tap(find.byKey(const Key('home_add_jar_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    await tester.enterText(
      find.byKey(const Key('jar_editor_name_input')),
      'กันดั้มตัวโปรด',
    );
    await tester.enterText(
      find.byKey(const Key('jar_editor_goal_input')),
      '3000',
    );
    // Pick custom category and type our own
    await tester.ensureVisible(find.byKey(const Key('jar_cat_custom')));
    await tester.tap(find.byKey(const Key('jar_cat_custom')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('jar_editor_custom_category_input')),
      'โมเดลสะสม',
    );
    // Set +30 days target date -> 3000 / 30 = ฿100/day
    await tester.ensureVisible(find.byKey(const Key('jar_deadline_30d')));
    await tester.tap(find.byKey(const Key('jar_deadline_30d')));
    await tester.pump();
    expect(find.byKey(const Key('jar_editor_daily_preview')), findsOneWidget);
    expect(find.textContaining('฿100'), findsWidgets);

    await tester.tap(find.byKey(const Key('jar_editor_submit_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // Jar #2 is centered & active, while Jar #1 peeks beside it on the Home carousel!
    expect(find.byKey(const Key('active_piggy_3d')), findsOneWidget);
    expect(find.byKey(const Key('peeking_piggy_jar_1')), findsOneWidget);
    expect(find.text('วันละ ฿100'), findsOneWidget);

    // Deposit ฿100 into Jar #2
    await tester.tap(find.byKey(const Key('money_note_100')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));
    expect(find.text('฿100'), findsOneWidget);

    // Tap peeking Jar #1 on the left -> switches Home focus back to Jar #1 (still ฿0!)
    await tester.tap(find.byKey(const Key('peeking_piggy_jar_1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('฿0'), findsOneWidget);
    expect(find.byKey(const Key('peeking_piggy_jar_2')), findsOneWidget);

    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets(
      'Cozy JarEditorDialog and WithdrawDialog render cleanly on compact mobile with zero overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    // Open JarEditorDialog on compact 375x812 viewport
    await tester.tap(find.byKey(const Key('home_add_jar_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 280));
    expect(find.byKey(const Key('jar_editor_name_input')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('jar_cat_custom')));
    await tester.tap(find.byKey(const Key('jar_cat_custom')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('jar_deadline_30d')));
    await tester.tap(find.byKey(const Key('jar_deadline_30d')));
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('jar_editor_skin_mint')));
    await tester.tap(find.byKey(const Key('jar_editor_skin_mint')));
    await tester.pump();
    expect(tester.takeException(), isNull);

    // Close JarEditorDialog
    await tester.tap(find.byKey(const Key('jar_editor_submit_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));

    // Deposit ฿500 then open WithdrawDialog on compact 375x812 viewport
    await tester.tap(find.byKey(const Key('money_note_500')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    await tester.tap(find.byKey(const Key('withdraw_pig_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 280));
    await tester.enterText(
      find.byKey(const Key('withdraw_amount_input')),
      '200',
    );
    await tester.tap(find.byKey(const Key('withdraw_next_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(
      find.byKey(const Key('withdraw_mindful_reminder_box')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets(
      'Wardrobe provides 10 headwear & 10 eyewear across cute/cool/fantasy styles and renders every item cleanly on 3D piggy',
      (WidgetTester tester) async {
    // Verify exact counts (10 wearable items + none each) & all 3 themes covered
    final wearableHeadwear = PigHeadwear.values
        .where((PigHeadwear h) => h != PigHeadwear.none)
        .toList();
    final wearableEyewear = PigEyewear.values
        .where((PigEyewear e) => e != PigEyewear.none)
        .toList();
    expect(wearableHeadwear.length, 10);
    expect(wearableEyewear.length, 10);
    for (final style in AccessoryStyle.values) {
      expect(
        wearableHeadwear.where((PigHeadwear h) => h.style == style).length,
        greaterThanOrEqualTo(3),
      );
      expect(
        wearableEyewear.where((PigEyewear e) => e.style == style).length,
        greaterThanOrEqualTo(3),
      );
    }

    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    // Deposit ฿30,000 via cash check to unlock all 10 headwear & 10 eyewear
    await tester.tap(find.byKey(const Key('money_cash_check')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.enterText(
      find.byKey(const Key('cash_check_amount_input')),
      '30000',
    );
    await tester.tap(find.byKey(const Key('cash_check_submit_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    // Open Wardrobe tab
    await tester.tap(find.byKey(const Key('nav_tab_wardrobe')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 320));

    // Exercise style filter pills (Fantasy -> Cool -> Cute -> All)
    await tester.ensureVisible(
      find.byKey(const Key('wardrobe_filter_style_fantasy')),
    );
    await tester.tap(find.byKey(const Key('wardrobe_filter_style_fantasy')));
    await tester.pump();
    expect(find.byKey(const Key('head_wizard_hat')), findsOneWidget);
    expect(find.byKey(const Key('head_flower')), findsNothing);
    expect(find.byKey(const Key('eye_cyber_visor')), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('wardrobe_filter_all')),
    );
    await tester.tap(find.byKey(const Key('wardrobe_filter_all')));
    await tester.pump();

    // Equip and render ALL 10 headwear items on the 3D piggy preview
    for (final head in wearableHeadwear) {
      await tester.ensureVisible(find.byKey(Key(head.id)));
      await tester.tap(find.byKey(Key(head.id)));
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        tester
            .widget<PiggyBank3D>(
              find.byKey(const Key('wardrobe_preview_piggy_3d')),
            )
            .customization
            .headwear,
        head,
      );
    }

    // Equip and render ALL 10 eyewear items on the 3D piggy preview
    for (final eye in wearableEyewear) {
      await tester.ensureVisible(find.byKey(Key(eye.id)));
      await tester.tap(find.byKey(Key(eye.id)));
      await tester.pump(const Duration(milliseconds: 60));
      expect(
        tester
            .widget<PiggyBank3D>(
              find.byKey(const Key('wardrobe_preview_piggy_3d')),
            )
            .customization
            .eyewear,
        eye,
      );
    }

    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 6));
  });
}
