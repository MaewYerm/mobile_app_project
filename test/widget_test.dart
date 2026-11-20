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

    expect(find.text('Pocket Pig'), findsOneWidget);
    expect(find.byKey(const Key('total_savings_text')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe_button')), findsOneWidget);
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
    expect(pigWidget.cheerMessage, isNotNull);

    // Open history sheet and verify records appear
    await tester.tap(find.byKey(const Key('history_button')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('หยอดแบงค์ ฿100'), findsOneWidget);
    expect(find.text('หยอดเหรียญ ฿10'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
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
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    expect(find.text('฿10,000'), findsOneWidget);

    // 2. Open wardrobe: Silver + accessories should be unlocked, Gold still locked
    await tester.tap(find.byKey(const Key('wardrobe_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Attempt tapping locked gold skin — should stay pink
    await tester.tap(find.byKey(const Key('skin_gold')));
    await tester.pump();
    expect(
      tester.widget<PiggyBank3D>(find.byType(PiggyBank3D)).customization.skin,
      PigSkin.pink,
    );

    // Equip unlocked silver skin, flower headwear, and sunglasses eyewear
    await tester.tap(find.byKey(const Key('skin_silver')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('head_flower')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('eye_sunglasses')));
    await tester.pump();

    final equippedPig = tester.widget<PiggyBank3D>(find.byType(PiggyBank3D));
    expect(equippedPig.customization.skin, PigSkin.silver);
    expect(equippedPig.customization.headwear, PigHeadwear.flower);
    expect(equippedPig.customization.eyewear, PigEyewear.sunglasses);

    // Close wardrobe sheet
    Navigator.of(tester.element(find.byKey(const Key('skin_silver')))).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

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
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 420));

    expect(find.text('฿100,000'), findsOneWidget);

    // Open wardrobe and equip Gold skin + cute glasses
    await tester.tap(find.byKey(const Key('wardrobe_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.byKey(const Key('skin_gold')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('eye_cute_glasses')));
    await tester.pump();

    final goldPig = tester.widget<PiggyBank3D>(find.byType(PiggyBank3D));
    expect(goldPig.customization.skin, PigSkin.gold);
    expect(goldPig.customization.eyewear, PigEyewear.cuteGlasses);

    await tester.pump(const Duration(seconds: 3));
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
    expect(find.byKey(const Key('money_cash_check')), findsOneWidget);
    expect(find.byKey(const Key('music_toggle_button')), findsOneWidget);
    expect(find.byKey(const Key('wardrobe_button')), findsOneWidget);
    expect(find.byKey(const Key('history_button')), findsOneWidget);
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
    expect(find.byIcon(Icons.music_note_rounded), findsOneWidget);

    // Toggle music off
    await tester.tap(find.byKey(const Key('music_toggle_button')));
    await tester.pump();

    expect(fakeMusic.pauseCalls, 1);
    expect(fakeMusic.isPlaying, isFalse);
    expect(find.byIcon(Icons.music_off_rounded), findsOneWidget);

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
    expect(find.byIcon(Icons.music_note_rounded), findsOneWidget);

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

  testWidgets('Depositing ฿500 triggers 3D heart-eyes emotion smoothly',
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
    expect(pigWidget.mood, PigMood.heartEyes);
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
      'Depositing ฿1,000 triggers shocked 3D dollar eyes and fading money rain',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      PocketPigApp(musicService: _FakeBackgroundMusicService()),
    );
    await tester.pump();

    // Open Cash Check dialog and deposit ฿1,000
    await tester.tap(find.byKey(const Key('money_cash_check')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.enterText(
      find.byKey(const Key('cash_check_amount_input')),
      '1000',
    );
    await tester.tap(find.byKey(const Key('cash_check_submit_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    final pigWidget = tester.widget<PiggyBank3D>(find.byType(PiggyBank3D));
    expect(pigWidget.mood, PigMood.shockedRich);
    expect(find.byKey(const Key('money_rain_backdrop_active')), findsOneWidget);

    // Pump through shock bulge, 3D "$" spin, and background money rain frames
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(tester.takeException(), isNull);

    // Wait for shock mood and 5.4s money rain fade-out to complete cleanly
    await tester.pump(const Duration(seconds: 4));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      tester.widget<PiggyBank3D>(find.byType(PiggyBank3D)).mood,
      PigMood.idle,
    );
    expect(find.byKey(const Key('money_rain_backdrop_active')), findsNothing);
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
}
